import Foundation
import NancyCore
import Observation

enum MainTab: String, CaseIterable, Identifiable {
    case today
    case plan
    case me

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: "今日"
        case .plan: "安排"
        case .me: "我的"
        }
    }
}

/// Four-phase continuous morph state for Nancy's centered bottom presence ring,
/// inspired by macOS Nancy's single-surface transformation (`idle -> horizontal command -> upward answer -> upward drawer`).
enum NancyCapsuleStage: String, Equatable, Sendable {
    case idle
    case command
    case quickAnswer
    case drawer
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

    // UI & Interaction state
    var selectedTab: MainTab = .today
    var capsuleStage: NancyCapsuleStage = .idle
    var isStewardPresented: Bool {
        get { capsuleStage != .idle }
        set { capsuleStage = newValue ? .command : .idle }
    }
    var weatherSceneOverride: NancyWeatherScene?
    private(set) var isDemoMode = false
    private var realStateBackup: NancyPersistedState?
    private(set) var activeWorkingProposalID: String?
    private(set) var deferredProposalIDs: Set<String> = []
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

        #if DEBUG
        applyDebugLaunchPreviewIfNeeded()
        #endif
    }

    #if DEBUG
    private func applyDebugLaunchPreviewIfNeeded() {
        let args = ProcessInfo.processInfo.arguments
        var requestedScene: NancyWeatherScene?
        if let idx = args.firstIndex(of: "-nancyPreviewScene"),
           idx + 1 < args.count,
           let parsed = NancyWeatherScene(rawValue: args[idx + 1])
        {
            requestedScene = parsed
            weatherSceneOverride = parsed
        }
        if args.contains("-nancyDemoOnboarded") {
            enterDemoMode(scene: requestedScene)
        }
        if let cIdx = args.firstIndex(of: "-nancyPreviewCapsule"),
           cIdx + 1 < args.count,
           let stage = NancyCapsuleStage(rawValue: args[cIdx + 1])
        {
            capsuleStage = stage
        } else if args.contains("-nancyPreviewSteward") {
            capsuleStage = .drawer
        }
    }
    #endif

    // MARK: - Experience Demo Showcase Mode (Non-Destructive)

    func enterDemoMode(scene: NancyWeatherScene? = nil) {
        if !isDemoMode {
            realStateBackup = NancyPersistedState(
                profile: profile,
                memories: memories,
                receipts: receipts,
                chatTurns: chatTurns,
                cachedBrief: dailyBrief,
                lastActiveAt: lastActiveAt,
                lastEveningWrappedDayKey: lastEveningWrappedDayKey
            )
        }

        let sample = NancyDemoDataset.makeSample(referenceDate: Date())
        isDemoMode = true
        profile = sample.profile
        memories = sample.memories
        calendarEvents = sample.calendarEvents
        healthSnapshot = sample.healthSnapshot
        weatherSnapshot = sample.weatherSnapshot
        dailyBrief = sample.dailyBrief
        chatTurns = sample.chatTurns
        receipts = []
        activeWorkingProposalID = nil
        deferredProposalIDs = []
        statusBanner = nil
        weatherSceneOverride = scene ?? weatherSceneOverride ?? sample.defaultScene
        calendarPermission = .authorized
        healthPermission = .authorized
        weatherPermission = .authorized
    }

    func exitDemoMode() {
        guard isDemoMode else { return }
        isDemoMode = false
        weatherSceneOverride = nil
        activeWorkingProposalID = nil
        deferredProposalIDs = []
        statusBanner = nil

        let restored = realStateBackup ?? persistence.load()
        realStateBackup = nil
        profile = restored.profile
        memories = restored.memories
        receipts = restored.receipts
        chatTurns = restored.chatTurns
        dailyBrief = restored.cachedBrief
        lastActiveAt = restored.lastActiveAt
        lastEveningWrappedDayKey = restored.lastEveningWrappedDayKey
        calendarEvents = []
        healthSnapshot = nil
        weatherSnapshot = nil
        refreshPermissionStates()
    }

    // MARK: - Derived Editorial Metrics

    var activeWeatherScene: NancyWeatherScene {
        weatherSceneOverride ?? NancyWeatherScene.resolve(weather: weatherSnapshot, now: Date(), rolloverHour: 4)
    }

    var weatherPillLabel: String {
        if let override = weatherSceneOverride {
            return override.compactChipLabel
        }
        if let weather = weatherSnapshot {
            return weather.compactChip
        }
        return activeWeatherScene.compactChipLabel
    }

    var presenceState: PresenceState {
        if isRefreshingBrief || isSendingMessage || isWrappingEvening {
            return .thinking
        }
        if isStewardPresented {
            return .listening
        }
        return .present
    }

    var shouldShowEveningWrap: Bool {
        if isDemoMode {
            return false
        }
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
        formatter.dateFormat = "EEEE · M 月 d 日"
        return formatter.string(from: Date())
    }

    var dayMoodLabel: String {
        if isDemoMode {
            return activeWorkingProposalID != nil ? "静谧推进中" : "状态饱满"
        }
        let now = Date()
        if dayClock.isLateNight(at: now) {
            return "深夜 · 轻声收尾"
        }
        if dayClock.isEveningWindow(at: now) {
            return "晚间轻收尾"
        }
        if let sleep = healthSnapshot?.sleepDurationMinutes, sleep < 390 {
            return "精力偏轻 · 调轻节奏"
        }
        if activeWorkingProposalID != nil {
            return "静谧推进中"
        }
        return "节奏平稳"
    }

    var sleepMetricValue: String {
        healthSnapshot?.formattedSleep ?? "—"
    }

    var sleepMetricSub: String {
        if let mins = healthSnapshot?.sleepDurationMinutes {
            if mins < 390 { return "略短 · 已调轻" }
            if mins >= 450 { return "恢复饱满" }
            return "状态平稳"
        }
        return healthPermission == .authorized ? "暂无昨晚记录" : "轻点我的连接"
    }

    var timedEventsToday: [CalendarEventSnapshot] {
        calendarEvents.filter { !$0.isAllDay }.sorted { $0.startDate < $1.startDate }
    }

    var openCommitments: [CommitmentItem] {
        profile.commitments.filter { !$0.isResolved }
    }

    var eventsMetricValue: String {
        let count = timedEventsToday.count
        return "\(count) 项"
    }

    var eventsMetricSub: String {
        if calendarPermission != .authorized {
            return "尚未连日历"
        }
        if timedEventsToday.isEmpty {
            return "全天留白"
        }
        if timedEventsToday.count >= 4 {
            return "边界偏密"
        }
        return "有整块空档"
    }

    var primaryFitnessGoal: GoalItem? {
        profile.goals.first(where: { $0.kind == .fitness })
    }

    var workoutMetricValue: String {
        if let goal = primaryFitnessGoal {
            if let target = goal.weeklyTargetCount {
                return "\(goal.completedCountThisWeek) / \(target)"
            }
            return "\(goal.completedCountThisWeek) 次"
        }
        let synced = healthSnapshot?.workoutsThisWeek.count ?? 0
        return "\(synced) 次"
    }

    var workoutMetricSub: String {
        if let synced = healthSnapshot?.workoutsThisWeek.count, synced > 0 {
            return "健康自动同步"
        }
        return primaryFitnessGoal != nil ? "本周进度" : "Apple 健康"
    }

    var quietSummaryLine: String {
        var parts: [String] = []
        if dailyBrief?.proposedAction != nil {
            parts.append("替你留了 1 段推进")
        }
        if !openCommitments.isEmpty {
            parts.append("记着 \(openCommitments.count) 项约定")
        }
        parts.append("其余保持安静")
        return parts.joined(separator: " · ")
    }

    // MARK: - Lifecycle

    func onAppAppear() async {
        guard !isDemoMode else { return }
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
            personality: profile.personality,
            attentionLevel: profile.attentionLevel,
            onboardingCompletedAt: Date()
        )
        lastActiveAt = Date()
        persist()

        await refreshSensors()
        await generateDailyBrief(force: true)
    }

    func replayOnboarding() {
        profile.onboardingCompletedAt = nil
        selectedTab = .today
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
            deferredProposalIDs.removeAll()
            persist()
        } catch {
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

    // MARK: - Proposal Working & Deferral States

    func deferProposal(_ proposalID: String) {
        deferredProposalIDs.insert(proposalID)
    }

    func restoreDeferredProposal(_ proposalID: String) {
        deferredProposalIDs.remove(proposalID)
    }

    func isProposalDeferred(_ proposalID: String) -> Bool {
        deferredProposalIDs.contains(proposalID)
    }

    func startWorking(on proposalID: String) {
        activeWorkingProposalID = proposalID
    }

    func stopWorking() {
        activeWorkingProposalID = nil
    }

    // MARK: - Steward Live Chat

    func sendMessage(_ rawText: String) async {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSendingMessage else { return }

        let userTurn = ChatTurn(role: .user, text: text)
        chatTurns.append(userTurn)
        isSendingMessage = true
        statusBanner = nil
        persist()

        defer { isSendingMessage = false }

        // In Demo Mode without a live API key, respond naturally so the full
        // command -> upward answer -> upward drawer morph is genuinely interactive!
        if isDemoMode && !hasAPIKey {
            try? await Task.sleep(for: .milliseconds(380))
            let nancyTurn = makeDemoReply(for: text)
            chatTurns.append(nancyTurn)
            if let commitment = nancyTurn.capturedCommitment {
                profile.commitments.insert(commitment, at: 0)
            }
            if let memoryText = nancyTurn.capturedMemory {
                memories.insert(MemoryEntry(content: memoryText, category: .preference), at: 0)
            }
            return
        }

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
            // If Nancy proposed a fresh calendar block in chat, also elevate it to Today's focal card!
            if let action = reply.proposedAction, var currentBrief = dailyBrief {
                currentBrief.proposedAction = action
                deferredProposalIDs.remove(action.id)
                dailyBrief = currentBrief
            }
            persist()
        } catch {
            let fallbackText = hasAPIKey
                ? "我这边刚断了一下线（\(error.localizedDescription)），网络稳一点再跟我说一次就好。"
                : "还没有填入硅基流动 API Key，在「我的」里配好后，我就能直接听懂并帮你理进今天了。"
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
        if isDemoMode {
            let demoEventID = "demo-written-\(proposal.id)"
            let receipt = ActionReceipt(
                proposalID: proposal.id,
                externalEventID: demoEventID,
                eventTitle: proposal.eventTitle,
                startDate: proposal.startDate,
                endDate: proposal.endDate
            )
            receipts.removeAll { $0.proposalID == proposal.id }
            receipts.insert(receipt, at: 0)
            calendarEvents.removeAll { $0.id == demoEventID }
            calendarEvents.append(
                CalendarEventSnapshot(
                    id: demoEventID,
                    title: proposal.eventTitle,
                    startDate: proposal.startDate,
                    endDate: proposal.endDate,
                    calendarTitle: "Nancy 已护住"
                )
            )
            return
        }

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

        if isDemoMode {
            if activeWorkingProposalID == receipt.proposalID {
                activeWorkingProposalID = nil
            }
            if let idx = receipts.firstIndex(where: { $0.id == receipt.id }) {
                receipts[idx].status = .undone
                receipts[idx].undoneAt = Date()
            }
            calendarEvents.removeAll { $0.id == receipt.externalEventID }
            return
        }

        do {
            try await calendarService.undo(receipt)
            notificationService.cancelReminder(for: receipt.proposalID)
            await ledger.resetAfterUndo(proposalID: receipt.proposalID)
            if activeWorkingProposalID == receipt.proposalID {
                activeWorkingProposalID = nil
            }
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

    // MARK: - Profile, Goals, Commitments & Memory Mutations

    func updatePersonality(_ personality: NancyPersonality) {
        profile.personality = personality
        persist()
    }

    func updateAttentionLevel(_ level: NancyAttentionLevel) {
        profile.attentionLevel = level
        persist()
    }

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
        activeWorkingProposalID = nil
        deferredProposalIDs = []
        selectedTab = .today
        isStewardPresented = false
    }

    func dismissStatusBanner() {
        statusBanner = nil
    }

    private func makeDemoReply(for text: String) -> ChatTurn {
        if text.contains("火锅") || text.contains("约") || text.contains("吃饭") {
            let item = CommitmentItem(title: text, whenHint: "周三晚")
            return ChatTurn(
                role: .nancy,
                text: "收到，已经替你放进约定里。周三白天我会提前帮你留出赴约前的空档，临近出发时轻声提醒你。",
                capturedCommitment: item
            )
        }
        if text.contains("累") || text.contains("不想练") || text.contains("休息") {
            return ChatTurn(
                role: .nancy,
                text: "明白，今晚就安心歇着不硬撑训练了。你本周运动已经自动记上 3 次，节奏本来就很稳。",
                capturedMemory: "疲惫的晚上优先留白休息，不勉强训练"
            )
        }
        if text.contains("4 点") || text.contains("挪") {
            return ChatTurn(
                role: .nancy,
                text: "好，我把下午的核心推进顺到 16:00–17:15，正好在 17:30 阵雨前收尾，不耽误傍晚出门。",
                capturedMemory: "倾向把专注推进往下午稍晚微调"
            )
        }
        return ChatTurn(
            role: .nancy,
            text: "收到，这件事我已经记下来放进今天的节奏里。有需要调整时间或提醒，随时再跟我说一句就好。"
        )
    }

    private func persist() {
        guard !isDemoMode else { return }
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
