import Foundation

public enum PermissionState: String, Codable, Equatable, Sendable {
    case notDetermined
    case authorized
    case writeOnly
    case denied
    case unavailable
}

public protocol NancyLLMProvider: Sendable {
    func generateDailyBrief(context: DailyContext) async throws -> DailyBrief
    func respondToMessage(
        _ message: String,
        history: [ChatTurn],
        context: DailyContext
    ) async throws -> AssistantReply
    func wrapEvening(
        userNote: String,
        context: DailyContext
    ) async throws -> EveningWrapResult
    func ping() async throws -> String
}

public protocol NancyCalendarService: Sendable {
    func authorizationState() -> PermissionState
    func requestAccess() async throws -> PermissionState
    func fetchEvents(for day: Date) async throws -> [CalendarEventSnapshot]
    func execute(_ action: ProposedCalendarAction) async throws -> ActionReceipt
    func undo(_ receipt: ActionReceipt) async throws
}

public protocol NancyHealthService: Sendable {
    func authorizationState() -> PermissionState
    func requestAccess() async throws -> PermissionState
    func fetchSnapshot(referenceDate: Date) async throws -> HealthSnapshot
}

public protocol NancyWeatherService: Sendable {
    func fetchCurrentWeather() async throws -> WeatherSnapshot?
}
