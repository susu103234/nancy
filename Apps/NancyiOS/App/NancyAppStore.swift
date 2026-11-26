import Foundation
import NancyCore
import Observation

enum MainTab: String, CaseIterable, Identifiable {
    case today
    case plan

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: "今天"
        case .plan: "节奏"
        }
    }

    var systemImage: String {
        switch self {
        case .today: "sun.max"
        case .plan: "calendar.day.timeline.left"
        }
    }
}

@MainActor
@Observable
final class NancyAppStore {
    // Persistent domain state
    private(set) var profile: UserProfile
    private(set) var memories: [MemoryEntry]
    private(set) var receipts: [ActionReceipt]
    private(set) var chatTurns: [ChatTurn]
    private(set) var dailyBrief: DailyBrief?
    private(set) var lastEveningWrappedDayKey: String?

    // Live sensory snapshots
    private(set) var calendarEvents: [CalendarEventSnapshot] = []
    private(set) var healthSnapshot: HealthSnapshot?
    private(set) var weatherSnapshot: WeatherSnapshot?

    // Permission states
    private(set) var calendarPermission: PermissionState = .notDetermined
    private(set) var healthPermission: PermissionState = .notDetermined
    private(set) var weatherPermission: PermissionState = .notDetermined

    // UI state
    var selectedTab: MainTab = .today
    var isSettingsPresented = false
    private(set) var isRefreshingBrief = false
    private(set) var isSendingMessage = false
    private(set) var isWrappingEvening = false
    private(set) var executingProposalID: String?
    private(set) var statusBanner: String?
    private(set) var lastBriefAnimatedID: String?

    // AI config state
    var llmConfig: SiliconFlowConfiguration
    private(set) var connectionTestResult: String?
    private(set) var isTestingConnection = false

    // Dependencies
    private let persistence: NancyLocalPersistence
    private let secretStore: KeychainSecretStore
    private let calendarService: EventKitCalendarService
    private let healthService: HealthKitService
    private let weatherService: OpenMeteoWeatherService
    private let notificationService: LocalNotificationService
    private let llmProvider: SiliconFlowClient
    private let ledger = ActionExecutionLedger()
    private let dayClock = BiologicalDayClock(rolloverHour: 4)
    private var lastActiveAt: Date?

    init(
        persistence: NancyLocalPersistence = NancyLocalPersistence(),
        secretStore: KeychainSecretStore = KeychainSecretStore(),
        calendarService: EventKitCalendarService = EventKitCalendarService(),
        healthService: HealthKitService = HealthKitService(),
        weatherService: OpenMeteoWeatherService? = nil,
        notificationService: LocalNotificationService = LocalNotificationService()
    ) {
        self.persistence = persistence
        self.secretStore = secretStore
        self.calendarService = calendarService
        self.healthService = healthService
        self.weatherService = weatherService ?? OpenMeteoWeatherService()
        self.notificationService = notificationService

        let saved = persistence.load()
        self.profile = saved.profile
        self.memories = saved.memories
        self.receipts = saved.receipts
        self.chatTurns = saved.chatTurns
        self.dailyBrief = saved.cachedBrief
        self.lastActiveAt = saved.lastActiveAt
        self.lastEveningWrappedDayKey = saved.lastEveningWrappedDayKey

        let initialConfig = secretStore.loadConfiguration()
        self.llmConfig = initialConfig
        self.llmProvider = SiliconFlowClient(
            configurationProvider: { [secretStore] in
                secretStore.loadConfiguration()
            }
        )

        refreshPermissionStates()
    }

    // MARK: - Derived Properties

    var presenceState: PresenceState {
        if isRefreshingBrief || isSendingMessage || isWrappingEvening {
            return .thinking
        }
        return .present
    }

    var ambientProfile: NancyAmbientProfile {
        if !profile.isOnboarded {
            return .intro
        }
        if selectedTab == .plan {
            return .plan
        }
        if dayClock.isEveningWindow(at: Date()) {
            return .evening
        }
        if let sleep = healthSnapshot?.sleepDurationMinutes, sleep < 390 {
            return .recovery
        }
        return .morning
    }

    var shouldShowEveningWrap: Bool {
        let now = Date()
        let todayKey = dayClock.dayKey(for: now)
        return dayClock.isEveningWindow(at: now) && lastEveningWrappedDayKey != todayKey
    }

    var hasAPIKey: Bool {
        !llmConfig.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var todayDisplayDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter.string(from: Date())
    }

    // MARK: - Lifecycle

    func onAppAppear() async {
        refreshPermissionStates()
        guard profile.isOnboarded else { return }

        await refreshSensors()
        let todayKey = dayClock.dayKey(for: Date())
        if dailyBrief?.dayKey != todayKey {
            await generateDailyBrief(force: false)
        }
        lastActiveAt = Date()
        persist()
    }

    func refreshPermissionStates() {
        calendarPermission = calendarService.authorizationState()
        healthPermission = healthService.authorizationState()
        weatherPermission = weatherService.authorizationState()
    }

    // MARK: - Onboarding

    func completeOnboarding(
        name: String,
        goals: [GoalItem],
        commitments: [CommitmentItem]
    ) async {
        profile = UserProfile(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            goals: goals,
            commitments: commitments,
            onboardingCompletedAt: Date()
        )
        lastActiveAt = Date()
        persist()

        await refreshSensors()
        await generateDailyBrief(force: true)
    }

    func replayOnboarding() {
        profile.onboardingCompletedAt = nil
        isSettingsPresented = false
        persist()
    }

    // MARK: - Permissions & Sensors

    func connectCalendar() async {
        do {
            calendarPermission = try await calendarService.requestAccess()
            if calendarPermission == .authorized {
                await refreshCalendar()
                statusBanner = "已连接系统日历"
            }
        } catch {
            statusBanner = error.localizedDescription
        }
    }

    func connectHealth() async {
        do {
            healthPermission = try await healthService.requestAccess()
            if healthPermission == .authorized {
                await refreshHealth()
                statusBanner = "已连接 Apple 健康"
            }
        } catch {
            statusBanner = error.localizedDescription
        }
    }

    func connectWeather() async {
        weatherService.requestLocationAccess()
        try? await Task.sleep(for: .milliseconds(500))
        refreshPermissionStates()
        await refreshWeather()
    }

    func refreshSensors() async {
        refreshPermissionStates()
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.refreshCalendar() }
            group.addTask { await self.refreshHealth() }
            group.addTask { await self.refreshWeather() }
        }
    }

    private func refreshCalendar() async {
        guard calendarService.authorizationState() == .authorized else {
            calendarEvents = []
            return
        }
        if let events = try? await calendarService.fetchEvents(for: Date()) {
            calendarEvents = events
        }
    }

    private func refreshHealth() async {
        guard healthService.authorizationState() == .authorized else { return }
        if let snapshot = try? await healthService.fetchSnapshot(referenceDate: Date()) {
            healthSnapshot = snapshot
            syncFitnessCreditsFromHealthKit(workouts: snapshot.workoutsThisWeek)
        }
    }

    private func refreshWeather() async {
        if let weather = try? await weatherService.fetchCurrentWeather() {
            weatherSnapshot = weather
        }
    }

    /// Automatically credits weekly fitness goals from real HealthKit workouts
    /// so the user never has to manually check in after hitting the gym or tennis court.
    private func syncFitnessCreditsFromHealthKit(workouts: [WorkoutSnapshot]) {
        guard !workouts.isEmpty else { return }
        var changed = false
        for idx in profile.goals.indices where profile.goals[idx].kind == .fitness {
            if workouts.count > profile.goals[idx].completedCountThisWeek {
                profile.goals[idx].completedCountThisWeek = workouts.count
                profile.goals[idx].lastProgressedAt = workouts.first?.startDate
                changed = true
            }
        }
        if changed {
            persist()
        }
    }

    // MARK: - Daily Brief

    func buildContext(now: Date = Date()) -> DailyContext {
        DailyContext(
            now: now,
            biologicalDayKey: dayClock.dayKey(for: now),
            isLateNight: dayClock.isLateNight(at: now),
            profile: profile,
            calendarEvents: calendarEvents,
            health: healthSnapshot,
            weather: weatherSnapshot,
            activeMemories: memories.filter(\.isActive),
            daysSinceLastActive: dayClock.daysBetween(lastActive: lastActiveAt, now: now)
        )
    }

    func generateDailyBrief(force: Bool) async {
        let now = Date()
        let todayKey = dayClock.dayKey(for: now)
        if !force, let cached = dailyBrief, cached.dayKey == todayKey, !cached.isFallback {
            return
        }

        isRefreshingBrief = true
        statusBanner = nil
        defer { isRefreshingBrief = false }

        let context = buildContext(now: now)
        guard hasAPIKey else {
            dailyBrief = FallbackDayPolicy.makeBrief(from: context)
            persist()
            return
        }

        do {
            let brief = try await llmProvider.generateDailyBrief(context: context)
            dailyBrief = brief
            persist()
        } catch {
            // Graceful fallback: never show an empty broken screen.
            dailyBrief = FallbackDayPolicy.makeBrief(from: context)
            statusBanner = "已切换离线温柔兜底：\(error.localizedDescription)"
            persist()
        }
    }

    func shouldAnimateBrief(_ brief: DailyBrief) -> Bool {
        lastBriefAnimatedID != brief.id
    }

    func markBriefAnimated(_ brief: DailyBrief) {
        lastBriefAnimatedID = brief.id
    }

    // MARK: - Live Chat

    func sendMessage(_ rawText: String) async {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSendingMessage else { return }

        let userTurn = ChatTurn(role: .user, text: text)
        chatTurns.append(userTurn)
        isSendingMessage = true
        statusBanner = nil
        persist()

        defer { isSendingMessage = false }

        let context = buildContext()
        do {
            let reply = try await llmProvider.respondToMessage(
                text,
                history: Array(chatTurns.dropLast()),
                context: context
            )
            let nancyTurn = ChatTurn(
                role: .nancy,
                text: reply.text,
                proposedAction: reply.proposedAction,
                capturedCommitment: reply.capturedCommitment,
                capturedMemory: reply.capturedMemory
            )
            chatTurns.append(nancyTurn)

            if let commitment = reply.capturedCommitment {
                profile.commitments.insert(commitment, at: 0)
            }
            if let memoryText = reply.capturedMemory {
                memories.insert(
                    MemoryEntry(content: memoryText, category: .preference),
                    at: 0
                )
            }
            persist()
        } catch {
            let fallbackText = hasAPIKey
                ? "我这边刚断了一下线（\(error.localizedDescription)），等网络稳一点再发我一次，或者直接去「节奏」里记一下也行。"
                : "还没有填入硅基流动 API Key，点右上角设置配好后，我就能直接听懂并帮你调整安排了。"
            chatTurns.append(ChatTurn(role: .nancy, text: fallbackText))
            persist()
        }
    }

    // MARK: - Evening Wrap

    func submitEveningWrap(_ note: String) async {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isWrappingEvening else { return }

        isWrappingEvening = true
        defer { isWrappingEvening = false }

        let todayKey = dayClock.dayKey(for: Date())
        let context = buildContext()

        if hasAPIKey,
           let result = try? await llmProvider.wrapEvening(userNote: trimmed, context: context)
        {
            chatTurns.append(ChatTurn(role: .user, text: trimmed))
            chatTurns.append(
                ChatTurn(
                    role: .nancy,
                    text: result.replyText,
                    capturedMemory: result.memoryForTomorrow
                )
            )
            if let mem = result.memoryForTomorrow {
                memories.insert(MemoryEntry(content: mem, category: .recentOutcome), at: 0)
            }
        } else {
            memories.insert(MemoryEntry(content: trimmed, category: .recentOutcome), at: 0)
            chatTurns.append(ChatTurn(role: .user, text: trimmed))
            chatTurns.append(ChatTurn(role: .nancy, text: "收到，今晚先安心收尾，这条我替你记到明早。"))
        }

        lastEveningWrappedDayKey = todayKey
        persist()
    }

    // MARK: - Calendar Execution & Undo

    func receipt(for proposalID: String) -> ActionReceipt? {
        receipts.first(where: { $0.proposalID == proposalID })
    }

    func executeProposal(_ proposal: ProposedCalendarAction) async {
        if calendarService.authorizationState() != .authorized {
            await connectCalendar()
            guard calendarService.authorizationState() == .authorized else {
                statusBanner = "尚未获得系统日历权限，因此没有写入任何日程。"
                return
            }
        }

        let started = await ledger.begin(proposalID: proposal.id)
        guard started else {
            statusBanner = NancyCoreError.duplicateExecution.errorDescription
            return
        }

        executingProposalID = proposal.id
        statusBanner = nil
        defer { executingProposalID = nil }

        do {
            let receipt = try await calendarService.execute(proposal)
            await ledger.complete(receipt)
            receipts.removeAll { $0.proposalID == receipt.proposalID }
            receipts.insert(receipt, at: 0)
            await notificationService.scheduleReminder(for: receipt)
            await refreshCalendar()
            persist()
        } catch {
            await ledger.fail(proposalID: proposal.id, reason: error.localizedDescription)
            _ = await ledger.prepareRetry(proposalID: proposal.id)
            statusBanner = error.localizedDescription
        }
    }

    func undoReceipt(_ receipt: ActionReceipt) async {
        guard receipt.status == .executed else { return }
        statusBanner = nil
        do {
            try await calendarService.undo(receipt)
            notificationService.cancelReminder(for: receipt.proposalID)
            await ledger.resetAfterUndo(proposalID: receipt.proposalID)
            if let idx = receipts.firstIndex(where: { $0.id == receipt.id }) {
                receipts[idx].status = .undone
                receipts[idx].undoneAt = Date()
            }
            await refreshCalendar()
            persist()
        } catch {
            statusBanner = error.localizedDescription
        }
    }

    // MARK: - Plan & Memory Mutations

    func logGoalProgress(goalID: String) {
        guard let idx = profile.goals.firstIndex(where: { $0.id == goalID }) else { return }
        profile.goals[idx].completedCountThisWeek += 1
        profile.goals[idx].lastProgressedAt = Date()
        persist()
    }

    func addGoal(title: String, kind: GoalKind, weeklyTarget: Int?) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        profile.goals.append(
            GoalItem(title: trimmed, kind: kind, weeklyTargetCount: weeklyTarget)
        )
        persist()
    }

    func removeGoal(id: String) {
        profile.goals.removeAll { $0.id == id }
        persist()
    }

    func addCommitment(title: String, whenHint: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        profile.commitments.insert(
            CommitmentItem(
                title: trimmed,
                whenHint: whenHint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "近期" : whenHint
            ),
            at: 0
        )
        persist()
    }

    func toggleCommitmentResolved(id: String) {
        guard let idx = profile.commitments.firstIndex(where: { $0.id == id }) else { return }
        profile.commitments[idx].isResolved.toggle()
        persist()
    }

    func removeCommitment(id: String) {
        profile.commitments.removeAll { $0.id == id }
        persist()
    }

    func removeMemory(id: String) {
        memories.removeAll { $0.id == id }
        persist()
    }

    func updateUserName(_ name: String) {
        profile.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        persist()
    }

    // MARK: - AI Settings

    func saveLLMConfiguration() {
        secretStore.saveConfiguration(llmConfig)
        connectionTestResult = nil
    }

    func testAPIConnection() async {
        saveLLMConfiguration()
        isTestingConnection = true
        connectionTestResult = nil
        defer { isTestingConnection = false }

        do {
            let reply = try await llmProvider.ping()
            connectionTestResult = "连接成功 · \(reply)"
        } catch {
            connectionTestResult = "连接失败 · \(error.localizedDescription)"
        }
    }

    func wipeAllLocalData() {
        persistence.wipeAll()
        profile = UserProfile()
        memories = []
        receipts = []
        chatTurns = []
        dailyBrief = nil
        lastEveningWrappedDayKey = nil
        isSettingsPresented = false
    }

    func dismissStatusBanner() {
        statusBanner = nil
    }

    private func persist() {
        let snapshot = NancyPersistedState(
            profile: profile,
            memories: memories,
            receipts: receipts,
            chatTurns: chatTurns,
            cachedBrief: dailyBrief,
            lastActiveAt: lastActiveAt,
            lastEveningWrappedDayKey: lastEveningWrappedDayKey
        )
        persistence.save(snapshot)
    }
}
