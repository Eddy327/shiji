import Foundation
import SwiftData
import ShijiCore

/// 从 UserDefaults 读出设置并转成 Core 需要的结构。
enum AppSettingsStore {
    static func notificationSettings(defaults: UserDefaults = .standard) -> NotificationSettings {
        let days = defaults.object(forKey: SettingsKey.defaultReminderIntervalDays) as? Int
            ?? SettingsDefaults.defaultReminderIntervalDays
        let overdueDaily = defaults.object(forKey: SettingsKey.remindOnOverdueDaily) as? Bool
            ?? SettingsDefaults.remindOnOverdueDaily
        let quietEnabled = defaults.object(forKey: SettingsKey.quietHoursEnabled) as? Bool
            ?? SettingsDefaults.quietHoursEnabled
        let quietStart = defaults.object(forKey: SettingsKey.quietStartHour) as? Int
            ?? SettingsDefaults.quietStartHour
        let quietEnd = defaults.object(forKey: SettingsKey.quietEndHour) as? Int
            ?? SettingsDefaults.quietEndHour

        return NotificationSettings(
            defaultReminderIntervalDays: days,
            remindOnOverdueDaily: overdueDaily,
            quietHours: QuietHours(enabled: quietEnabled, startHour: quietStart, endHour: quietEnd)
        )
    }
}

/// 统一的通知重排入口，避免各处散落调用顺序问题。
@MainActor
enum NotificationCoordinator {
    static func rescheduleAll(context: ModelContext) async {
        let settings = AppSettingsStore.notificationSettings()
        let plans = (try? context.fetch(FetchDescriptor<Plan>())) ?? []
        await NotificationService.shared.rescheduleAll(plans, settings: settings)
    }
}
