import EventKit
import Foundation
import NancyCore

final class EventKitCalendarService: NancyCalendarService, @unchecked Sendable {
    private let eventStore: EKEventStore
    private let calendar: Calendar

    init(
        eventStore: EKEventStore = EKEventStore(),
        calendar: Calendar = .current
    ) {
        self.eventStore = eventStore
        self.calendar = calendar
    }

    func authorizationState() -> PermissionState {
        Self.mapStatus(EKEventStore.authorizationStatus(for: .event))
    }

    func requestAccess() async throws -> PermissionState {
        let current = authorizationState()
        guard current == .notDetermined else { return current }
        let granted = try await eventStore.requestFullAccessToEvents()
        return granted ? .authorized : authorizationState()
    }

    func fetchEvents(for day: Date) async throws -> [CalendarEventSnapshot] {
        let state = authorizationState()
        guard state == .authorized else {
            throw NancyCoreError.permissionRequired("需要开启系统日历访问权限才能读取今天日程。")
        }

        let start = calendar.startOfDay(for: day)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else {
            return []
        }

        let predicate = eventStore.predicateForEvents(
            withStart: start,
            end: end,
            calendars: nil
        )
        return eventStore.events(matching: predicate)
            .map { event in
                let rawTitle = event.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return CalendarEventSnapshot(
                    id: event.eventIdentifier
                        ?? "\(event.calendarItemIdentifier)-\(event.startDate.timeIntervalSince1970)",
                    title: rawTitle.isEmpty ? "未命名日程" : rawTitle,
                    startDate: event.startDate,
                    endDate: event.endDate,
                    isAllDay: event.isAllDay,
                    calendarTitle: event.calendar.title,
                    location: event.location
                )
            }
            .sorted { $0.startDate < $1.startDate }
    }

    func execute(_ action: ProposedCalendarAction) async throws -> ActionReceipt {
        try ProposalValidator.validate(action)
        guard authorizationState() == .authorized else {
            throw NancyCoreError.permissionRequired("请先允许 Nancy 访问系统日历后再写入。")
        }

        let marker = "[nancy:\(action.id)]"
        let predicate = eventStore.predicateForEvents(
            withStart: action.startDate,
            end: action.endDate,
            calendars: nil
        )
        if let existing = eventStore.events(matching: predicate).first(
            where: { $0.notes?.contains(marker) == true }
        ), let identifier = existing.eventIdentifier {
            return ActionReceipt(
                proposalID: action.id,
                externalEventID: identifier,
                eventTitle: existing.title,
                startDate: existing.startDate,
                endDate: existing.endDate
            )
        }

        guard let targetCalendar = eventStore.defaultCalendarForNewEvents else {
            throw NancyCoreError.calendarUnavailable
        }

        let event = EKEvent(eventStore: eventStore)
        event.calendar = targetCalendar
        event.title = action.eventTitle
        event.startDate = action.startDate
        event.endDate = action.endDate
        event.notes = "\(marker)\n\(action.rationale)"
        try eventStore.save(event, span: .thisEvent, commit: true)

        guard let identifier = event.eventIdentifier else {
            throw NancyCoreError.calendarUnavailable
        }

        return ActionReceipt(
            proposalID: action.id,
            externalEventID: identifier,
            eventTitle: action.eventTitle,
            startDate: action.startDate,
            endDate: action.endDate
        )
    }

    func undo(_ receipt: ActionReceipt) async throws {
        guard authorizationState() == .authorized else {
            throw NancyCoreError.permissionRequired("需要系统日历权限才能撤销这条日程。")
        }
        guard let event = eventStore.event(withIdentifier: receipt.externalEventID) else {
            return
        }
        let marker = "[nancy:\(receipt.proposalID)]"
        guard event.notes?.contains(marker) == true else {
            throw NancyCoreError.receiptMismatch
        }
        try eventStore.remove(event, span: .thisEvent, commit: true)
    }

    private static func mapStatus(_ status: EKAuthorizationStatus) -> PermissionState {
        switch status {
        case .notDetermined: .notDetermined
        case .fullAccess, .authorized: .authorized
        case .writeOnly: .writeOnly
        case .denied, .restricted: .denied
        @unknown default: .denied
        }
    }
}
