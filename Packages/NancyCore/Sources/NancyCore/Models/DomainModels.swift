import Foundation

// MARK: - User Profile & Goals

public enum GoalKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case project
    case fitness
    case habit

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .project: "长期推进"
        case .fitness: "身体与运动"
        case .habit: "日常节奏"
        }
    }

    public var systemImage: String {
        switch self {
        case .project: "sparkles"
        case .fitness: "figure.run"
        case .habit: "leaf"
        }
    }
}

public struct GoalItem: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var kind: GoalKind
    public var weeklyTargetCount: Int?
    public var completedCountThisWeek: Int
    public var lastProgressedAt: Date?
    public var note: String

    public init(
        id: String = UUID().uuidString,
        title: String,
        kind: GoalKind,
        weeklyTargetCount: Int? = nil,
        completedCountThisWeek: Int = 0,
        lastProgressedAt: Date? = nil,
        note: String = ""
    ) {
        self.id = id
        self.title = title
        self.kind = kind
        self.weeklyTargetCount = weeklyTargetCount
        self.completedCountThisWeek = completedCountThisWeek
        self.lastProgressedAt = lastProgressedAt
        self.note = note
    }
}

public struct CommitmentItem: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var whenHint: String
    public var scheduledDate: Date?
    public var isResolved: Bool
    public var createdAt: Date

    public init(
        id: String = UUID().uuidString,
        title: String,
        whenHint: String,
        scheduledDate: Date? = nil,
        isResolved: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.whenHint = whenHint
        self.scheduledDate = scheduledDate
        self.isResolved = isResolved
        self.createdAt = createdAt
    }
}

public enum NancyPersonality: String, Codable, CaseIterable, Sendable, Identifiable {
    case calm
    case gentleWit
    case direct

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .calm: "沉稳克制"
        case .gentleWit: "温柔轻幽默"
        case .direct: "干脆利落"
        }
    }

    public var sampleQuote: String {
        switch self {
        case .calm:
            "昨晚睡得不太够，今天先把产品推进 45 分钟，健身放到明天更稳妥。"
        case .gentleWit:
            "累了就是累了，愧疚又不能替你举铁——今晚换成 20 分钟散步也算照顾身体。"
        case .direct:
            "睡眠 5h48，建议今天只保留 10:00 产品专注块，取消高强度训练。"
        }
    }

    public var promptInstruction: String {
        switch self {
        case .calm:
            "语气沉稳克制、温和有分寸，少开玩笑，给出清晰踏实的安排建议。"
        case .gentleWit:
            "语气像靠谱又机灵的老友，温柔中带一点恰到好处的轻幽默，帮用户卸下心理负担。"
        case .direct:
            "语气极简干脆、直给结论与可执行时间建议，不绕弯、不寒暄。"
        }
    }
}

public enum NancyAttentionLevel: String, Codable, CaseIterable, Sendable, Identifiable {
    case quiet
    case balanced
    case timely

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .quiet: "安静"
        case .balanced: "平衡"
        case .timely: "及时"
        }
    }

    public var description: String {
        switch self {
        case .quiet: "只在关键冲突或你主动开口时建议"
        case .balanced: "每天给出 1 个最顺手的节奏推进与必要提醒"
        case .timely: "主动帮你卡住空档、提前提醒出发与收尾"
        }
    }
}

public struct UserProfile: Codable, Equatable, Sendable {
    public var name: String
    public var goals: [GoalItem]
    public var commitments: [CommitmentItem]
    public var personality: NancyPersonality
    public var attentionLevel: NancyAttentionLevel
    public var onboardingCompletedAt: Date?

    public init(
        name: String = "",
        goals: [GoalItem] = [],
        commitments: [CommitmentItem] = [],
        personality: NancyPersonality = .gentleWit,
        attentionLevel: NancyAttentionLevel = .balanced,
        onboardingCompletedAt: Date? = nil
    ) {
        self.name = name
        self.goals = goals
        self.commitments = commitments
        self.personality = personality
        self.attentionLevel = attentionLevel
        self.onboardingCompletedAt = onboardingCompletedAt
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        goals = try c.decodeIfPresent([GoalItem].self, forKey: .goals) ?? []
        commitments = try c.decodeIfPresent([CommitmentItem].self, forKey: .commitments) ?? []
        personality = try c.decodeIfPresent(NancyPersonality.self, forKey: .personality) ?? .gentleWit
        attentionLevel = try c.decodeIfPresent(NancyAttentionLevel.self, forKey: .attentionLevel) ?? .balanced
        onboardingCompletedAt = try c.decodeIfPresent(Date.self, forKey: .onboardingCompletedAt)
    }

    public var isOnboarded: Bool {
        onboardingCompletedAt != nil
    }
}

// MARK: - Memory

public enum MemoryCategory: String, Codable, CaseIterable, Sendable {
    case preference
    case pattern
    case recentOutcome

    public var displayTitle: String {
        switch self {
        case .preference: "偏好"
        case .pattern: "节奏规律"
        case .recentOutcome: "近期延续"
        }
    }
}

public struct MemoryEntry: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var content: String
    public var category: MemoryCategory
    public var createdAt: Date
    public var isActive: Bool

    public init(
        id: String = UUID().uuidString,
        content: String,
        category: MemoryCategory = .recentOutcome,
        createdAt: Date = Date(),
        isActive: Bool = true
    ) {
        self.id = id
        self.content = content
        self.category = category
        self.createdAt = createdAt
        self.isActive = isActive
    }
}

// MARK: - External Snapshots

public struct CalendarEventSnapshot: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var startDate: Date
    public var endDate: Date
    public var isAllDay: Bool
    public var calendarTitle: String
    public var location: String?

    public init(
        id: String,
        title: String,
        startDate: Date,
        endDate: Date,
        isAllDay: Bool = false,
        calendarTitle: String = "",
        location: String? = nil
    ) {
        self.id = id
        self.title = title
        self.startDate = startDate
        self.endDate = endDate
        self.isAllDay = isAllDay
        self.calendarTitle = calendarTitle
        self.location = location
    }
}

public struct WorkoutSnapshot: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var activityName: String
    public var startDate: Date
    public var durationMinutes: Int

    public init(
        id: String = UUID().uuidString,
        activityName: String,
        startDate: Date,
        durationMinutes: Int
    ) {
        self.id = id
        self.activityName = activityName
        self.startDate = startDate
        self.durationMinutes = durationMinutes
    }
}

public struct HealthSnapshot: Codable, Equatable, Sendable {
    public var sleepDurationMinutes: Int?
    public var workoutsThisWeek: [WorkoutSnapshot]
    public var stepCountToday: Int?
    public var fetchedAt: Date

    public init(
        sleepDurationMinutes: Int? = nil,
        workoutsThisWeek: [WorkoutSnapshot] = [],
        stepCountToday: Int? = nil,
        fetchedAt: Date = Date()
    ) {
        self.sleepDurationMinutes = sleepDurationMinutes
        self.workoutsThisWeek = workoutsThisWeek
        self.stepCountToday = stepCountToday
        self.fetchedAt = fetchedAt
    }

    public var formattedSleep: String? {
        guard let minutes = sleepDurationMinutes, minutes > 0 else { return nil }
        let hours = minutes / 60
        let mins = minutes % 60
        if mins == 0 { return "\(hours)h" }
        return "\(hours)h\(String(format: "%02d", mins))"
    }
}

public struct WeatherSnapshot: Codable, Equatable, Sendable {
    public var temperatureCelsius: Double
    public var conditionSummary: String
    public var rainWindowSummary: String?
    public var fetchedAt: Date

    public init(
        temperatureCelsius: Double,
        conditionSummary: String,
        rainWindowSummary: String? = nil,
        fetchedAt: Date = Date()
    ) {
        self.temperatureCelsius = temperatureCelsius
        self.conditionSummary = conditionSummary
        self.rainWindowSummary = rainWindowSummary
        self.fetchedAt = fetchedAt
    }

    public var compactChip: String {
        let temp = "\(Int(temperatureCelsius.rounded()))°"
        if let rain = rainWindowSummary, !rain.isEmpty {
            return "\(temp) · \(rain)"
        }
        return "\(temp) · \(conditionSummary)"
    }
}

// MARK: - Daily Context, Proposals, Receipts

public struct DailyContext: Equatable, Sendable {
    public var now: Date
    public var biologicalDayKey: String
    public var isLateNight: Bool
    public var profile: UserProfile
    public var calendarEvents: [CalendarEventSnapshot]
    public var health: HealthSnapshot?
    public var weather: WeatherSnapshot?
    public var activeMemories: [MemoryEntry]
    public var daysSinceLastActive: Int

    public init(
        now: Date = Date(),
        biologicalDayKey: String,
        isLateNight: Bool = false,
        profile: UserProfile,
        calendarEvents: [CalendarEventSnapshot] = [],
        health: HealthSnapshot? = nil,
        weather: WeatherSnapshot? = nil,
        activeMemories: [MemoryEntry] = [],
        daysSinceLastActive: Int = 0
    ) {
        self.now = now
        self.biologicalDayKey = biologicalDayKey
        self.isLateNight = isLateNight
        self.profile = profile
        self.calendarEvents = calendarEvents
        self.health = health
        self.weather = weather
        self.activeMemories = activeMemories
        self.daysSinceLastActive = daysSinceLastActive
    }
}

public enum ProposedCalendarActionKind: String, Codable, Equatable, Sendable {
    case create
    case update
    case delete
}

public struct ProposedCalendarAction: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var kind: ProposedCalendarActionKind
    public var actionTitle: String
    public var eventTitle: String
    public var startDate: Date
    public var endDate: Date
    public var targetEventID: String?
    public var rationale: String
    public var requiresConfirmation: Bool

    public init(
        id: String = UUID().uuidString,
        kind: ProposedCalendarActionKind = .create,
        actionTitle: String,
        eventTitle: String,
        startDate: Date,
        endDate: Date,
        targetEventID: String? = nil,
        rationale: String,
        requiresConfirmation: Bool = true
    ) {
        self.id = id
        self.kind = kind
        self.actionTitle = actionTitle
        self.eventTitle = eventTitle
        self.startDate = startDate
        self.endDate = endDate
        self.targetEventID = targetEventID
        self.rationale = rationale
        self.requiresConfirmation = requiresConfirmation
    }
}

public struct DailyBrief: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var dayKey: String
    public var generatedAt: Date
    public var greeting: String
    public var headline: String
    public var body: String
    public var evidenceChips: [String]
    public var proposedAction: ProposedCalendarAction?
    public var isFallback: Bool

    public init(
        id: String = UUID().uuidString,
        dayKey: String,
        generatedAt: Date = Date(),
        greeting: String,
        headline: String,
        body: String,
        evidenceChips: [String] = [],
        proposedAction: ProposedCalendarAction? = nil,
        isFallback: Bool = false
    ) {
        self.id = id
        self.dayKey = dayKey
        self.generatedAt = generatedAt
        self.greeting = greeting
        self.headline = headline
        self.body = body
        self.evidenceChips = evidenceChips
        self.proposedAction = proposedAction
        self.isFallback = isFallback
    }
}

public enum ChatRole: String, Codable, Equatable, Sendable {
    case user
    case nancy
}

public struct ChatTurn: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var role: ChatRole
    public var text: String
    public var createdAt: Date
    public var proposedAction: ProposedCalendarAction?
    public var capturedCommitment: CommitmentItem?
    public var capturedMemory: String?

    public init(
        id: String = UUID().uuidString,
        role: ChatRole,
        text: String,
        createdAt: Date = Date(),
        proposedAction: ProposedCalendarAction? = nil,
        capturedCommitment: CommitmentItem? = nil,
        capturedMemory: String? = nil
    ) {
        self.id = id
        self.role = role
        self.text = text
        self.createdAt = createdAt
        self.proposedAction = proposedAction
        self.capturedCommitment = capturedCommitment
        self.capturedMemory = capturedMemory
    }
}

public enum ActionReceiptStatus: String, Codable, Equatable, Sendable {
    case executed
    case undone
}

public struct ActionReceipt: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var proposalID: String
    public var externalEventID: String
    public var eventTitle: String
    public var startDate: Date
    public var endDate: Date
    public var executedAt: Date
    public var status: ActionReceiptStatus
    public var undoneAt: Date?

    public init(
        id: String = UUID().uuidString,
        proposalID: String,
        externalEventID: String,
        eventTitle: String,
        startDate: Date,
        endDate: Date,
        executedAt: Date = Date(),
        status: ActionReceiptStatus = .executed,
        undoneAt: Date? = nil
    ) {
        self.id = id
        self.proposalID = proposalID
        self.externalEventID = externalEventID
        self.eventTitle = eventTitle
        self.startDate = startDate
        self.endDate = endDate
        self.executedAt = executedAt
        self.status = status
        self.undoneAt = undoneAt
    }
}

public struct AssistantReply: Equatable, Sendable {
    public var text: String
    public var proposedAction: ProposedCalendarAction?
    public var capturedCommitment: CommitmentItem?
    public var capturedMemory: String?

    public init(
        text: String,
        proposedAction: ProposedCalendarAction? = nil,
        capturedCommitment: CommitmentItem? = nil,
        capturedMemory: String? = nil
    ) {
        self.text = text
        self.proposedAction = proposedAction
        self.capturedCommitment = capturedCommitment
        self.capturedMemory = capturedMemory
    }
}

public struct EveningWrapResult: Equatable, Sendable {
    public var replyText: String
    public var memoryForTomorrow: String?

    public init(replyText: String, memoryForTomorrow: String? = nil) {
        self.replyText = replyText
        self.memoryForTomorrow = memoryForTomorrow
    }
}
