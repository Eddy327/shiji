import Foundation

/// 外观偏好（PRD §5.5）。
public enum AppAppearance: String, CaseIterable, Sendable {
    case system
    case light
    case dark

    public var title: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }
}

/// 计划状态（PRD §5.3）。
public enum PlanStatus: String, Codable, CaseIterable, Sendable {
    case pending
    case completed

    public var title: String {
        switch self {
        case .pending: return "未完成"
        case .completed: return "已完成"
        }
    }
}

/// 设置项的持久化键。App 用 @AppStorage 读写，测试校验键与默认值。
public enum SettingsKey {
    public static let defaultReminderIntervalDays = "settings.defaultReminderIntervalDays"
    public static let remindOnOverdueDaily = "settings.remindOnOverdueDaily"
    public static let quietHoursEnabled = "settings.quietHoursEnabled"
    public static let quietStartHour = "settings.quietStartHour"
    public static let quietEndHour = "settings.quietEndHour"
    public static let appearance = "settings.appearance"
    public static let autoSnapshotEnabled = "settings.autoSnapshotEnabled"
    public static let snapshotKeepCount = "settings.snapshotKeepCount"
}

/// 默认值，严格对应 PRD §5.5。
public enum SettingsDefaults {
    public static let defaultReminderIntervalDays = 3
    public static let remindOnOverdueDaily = true
    public static let quietHoursEnabled = true
    public static let quietStartHour = 22
    public static let quietEndHour = 8
    public static let appearance = AppAppearance.system
    public static let autoSnapshotEnabled = true
    public static let snapshotKeepCount = 7
}
