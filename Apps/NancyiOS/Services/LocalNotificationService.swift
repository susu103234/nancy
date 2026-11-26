import Foundation
import NancyCore
import UserNotifications

final class LocalNotificationService: @unchecked Sendable {
    private let center = UNUserNotificationCenter.current()

    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func scheduleReminder(for receipt: ActionReceipt) async {
        let fireDate = receipt.startDate.addingTimeInterval(-15 * 60)
        guard fireDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = "Nancy · 准备一下"
        content.body = "15 分钟后是「\(receipt.eventTitle)」，慢慢收尾准备开始吧。"
        content.sound = .default

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: "nancy.reminder.\(receipt.proposalID)",
            content: content,
            trigger: trigger
        )
        try? await center.add(request)
    }

    func cancelReminder(for proposalID: String) {
        center.removePendingNotificationRequests(withIdentifiers: ["nancy.reminder.\(proposalID)"])
    }
}
