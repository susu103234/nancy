import Foundation

/// Resolves Nancy's biological day boundary (default 04:00 AM).
///
/// Between 00:00 and 03:59, the user is still closing out "tonight" rather than
/// starting a new morning. Treating 04:00 as the rollover prevents awkward
/// "早呀" greetings at 00:15 AM.
public struct BiologicalDayClock: Sendable {
    public let rolloverHour: Int
    public let calendar: Calendar

    public init(rolloverHour: Int = 4, calendar: Calendar = .current) {
        self.rolloverHour = max(0, min(6, rolloverHour))
        self.calendar = calendar
    }

    public func isLateNight(at date: Date) -> Bool {
        let hour = calendar.component(.hour, from: date)
        return hour < rolloverHour
    }

    public func isEveningWindow(at date: Date) -> Bool {
        let hour = calendar.component(.hour, from: date)
        return hour >= 20 || hour < rolloverHour
    }

    public func biologicalStartOfDay(for date: Date) -> Date {
        let baseDay = calendar.startOfDay(for: date)
        if isLateNight(at: date),
           let previousDay = calendar.date(byAdding: .day, value: -1, to: baseDay)
        {
            return previousDay
        }
        return baseDay
    }

    public func dayKey(for date: Date) -> String {
        let day = biologicalStartOfDay(for: date)
        let components = calendar.dateComponents([.year, .month, .day], from: day)
        let y = components.year ?? 2026
        let m = components.month ?? 1
        let d = components.day ?? 1
        return String(format: "%04d-%02d-%02d", y, m, d)
    }

    public func daysBetween(lastActive: Date?, now: Date) -> Int {
        guard let lastActive else { return 0 }
        let start = biologicalStartOfDay(for: lastActive)
        let end = biologicalStartOfDay(for: now)
        let diff = calendar.dateComponents([.day], from: start, to: end).day ?? 0
        return max(0, diff)
    }
}
