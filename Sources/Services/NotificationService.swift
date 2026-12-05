import Foundation
import UserNotifications
import ShijiCore

/// 本地通知的注册与清理（PRD §8.3）。
///
/// 策略：**全量取消 + 全量重排**。任何计划变更后都清空所有 `plan-` 开头的待处理通知，
/// 再按当前数据重新排期，避免出现「改了时间还响旧提醒」。
@MainActor
final class NotificationService {
    static let shared = NotificationService()

    private let center = UNUserNotificationCenter.current()
    private let identifierPrefix = "plan-"

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    func pendingCount() async -> Int {
        await center.pendingNotificationRequests().count
    }

    /// 清空某个计划名下的所有待处理通知。
    func cancelAll(for planID: UUID) async {
        let prefix = "\(identifierPrefix)\(planID.uuidString)-"
        let pending = await center.pendingNotificationRequests()
        let identifiers = pending.map(\.identifier).filter { $0.hasPrefix(prefix) }
        guard !identifiers.isEmpty else { return }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    /// 全量重排所有计划的通知。
    func rescheduleAll(_ plans: [Plan], settings: NotificationSettings) async {
        let pending = await center.pendingNotificationRequests()
        let existing = pending.map(\.identifier).filter { $0.hasPrefix(identifierPrefix) }
        if !existing.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: existing)
        }

        let status = await authorizationStatus()
        guard status == .authorized || status == .provisional else { return }

        let now = Date()
        let calendar = Calendar.current

        for plan in plans {
            let input = PlanNotificationInput(
                id: plan.id,
                title: plan.title,
                dueDate: plan.dueDate,
                hasDueTime: plan.hasDueTime,
                createdAt: plan.createdAt,
                isCompleted: plan.status == .completed
            )

            let items = NotificationRules.plan(
                input,
                settings: settings,
                now: now,
                calendar: calendar
            )

            for item in items {
                let content = UNMutableNotificationContent()
                content.title = item.title
                content.body = item.body
                content.sound = .default

                let components = calendar.dateComponents(
                    [.year, .month, .day, .hour, .minute],
                    from: item.fireDate
                )
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                let request = UNNotificationRequest(
                    identifier: item.identifier,
                    content: content,
                    trigger: trigger
                )
                try? await center.add(request)
            }
        }
    }
}
