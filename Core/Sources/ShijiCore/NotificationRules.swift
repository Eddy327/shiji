import Foundation

/// 免打扰时段（PRD §5.5：默认 22:00–08:00）。
public struct QuietHours: Equatable, Sendable {
    public var enabled: Bool
    public var startHour: Int
    public var endHour: Int

    public init(enabled: Bool, startHour: Int, endHour: Int) {
        self.enabled = enabled
        self.startHour = startHour
        self.endHour = endHour
    }

    public static let `default` = QuietHours(
        enabled: SettingsDefaults.quietHoursEnabled,
        startHour: SettingsDefaults.quietStartHour,
        endHour: SettingsDefaults.quietEndHour
    )
}

/// 影响提醒排期的设置项。
public struct NotificationSettings: Equatable, Sendable {
    public var defaultReminderIntervalDays: Int
    public var remindOnOverdueDaily: Bool
    public var quietHours: QuietHours

    public init(
        defaultReminderIntervalDays: Int = SettingsDefaults.defaultReminderIntervalDays,
        remindOnOverdueDaily: Bool = SettingsDefaults.remindOnOverdueDaily,
        quietHours: QuietHours = .default
    ) {
        self.defaultReminderIntervalDays = defaultReminderIntervalDays
        self.remindOnOverdueDaily = remindOnOverdueDaily
        self.quietHours = quietHours
    }

    public static let `default` = NotificationSettings()
}

/// 排期后的一条本地通知。
public struct PlannedNotification: Equatable, Sendable {
    public let identifier: String
    public let fireDate: Date
    public let title: String
    public let body: String
}

/// 参与排期的计划快照（避免 Core 依赖 SwiftData）。
public struct PlanNotificationInput: Equatable, Sendable {
    public let id: UUID
    public let title: String
    public let dueDate: Date?
    public let hasDueTime: Bool
    public let createdAt: Date
    public let isCompleted: Bool

    public init(
        id: UUID,
        title: String,
        dueDate: Date?,
        hasDueTime: Bool,
        createdAt: Date,
        isCompleted: Bool
    ) {
        self.id = id
        self.title = title
        self.dueDate = dueDate
        self.hasDueTime = hasDueTime
        self.createdAt = createdAt
        self.isCompleted = isCompleted
    }
}

/// 提醒排期规则（PRD §8.3）。
///
/// 纯函数：给定计划、设置、当前时间与日历，算出应该注册哪些本地通知。
/// 真正的注册由 App 层交给 UNUserNotificationCenter。
public enum NotificationRules {

    /// 逾期后最多提前排多少天的每日提醒。
    public static let overdueHorizonDays = 7

    /// 单个计划最多排多少条，远低于 iOS 对未处理通知数量的上限。
    public static let maxPerPlan = 10

    public static func plan(
        _ input: PlanNotificationInput,
        settings: NotificationSettings,
        now: Date,
        calendar: Calendar
    ) -> [PlannedNotification] {
        guard !input.isCompleted, !input.title.isEmpty else { return [] }

        var items: [PlannedNotification] = []

        func add(_ suffix: String, _ fireDate: Date, _ body: String) {
            guard fireDate > now else { return }
            let adjusted = adjustedForQuietHours(fireDate, quiet: settings.quietHours, calendar: calendar)
            guard adjusted > now else { return }
            items.append(
                PlannedNotification(
                    identifier: "plan-\(input.id.uuidString)-\(suffix)",
                    fireDate: adjusted,
                    title: input.title,
                    body: body
                )
            )
        }

        if let due = input.dueDate {
            let dueDay = calendar.startOfDay(for: due)

            if let dayBefore = calendar.date(byAdding: .day, value: -1, to: dueDay),
               let fire = atHour(9, on: dayBefore, calendar: calendar) {
                add("due1d", fire, "明天到期")
            }

            if let fire = atHour(9, on: dueDay, calendar: calendar) {
                add("dueDay", fire, "今天到期")
            }

            if input.hasDueTime {
                add("dueSoon", due.addingTimeInterval(-30 * 60), "还有 30 分钟到期")
            }

            if settings.remindOnOverdueDaily {
                // 无具体时刻时，期限算作当天结束，次日才算逾期
                let dueMoment: Date
                if input.hasDueTime {
                    dueMoment = due
                } else if let nextDay = calendar.date(byAdding: .day, value: 1, to: dueDay) {
                    dueMoment = nextDay.addingTimeInterval(-1)
                } else {
                    dueMoment = due
                }

                let today = calendar.startOfDay(for: now)
                for offset in 0..<overdueHorizonDays {
                    guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                          let fire = atHour(9, on: day, calendar: calendar),
                          fire > dueMoment else { continue }
                    let daysLate = calendar.dateComponents([.day], from: dueDay, to: day).day ?? 0
                    add("overdue-\(offset)", fire, "已逾期 \(daysLate) 天")
                }
            }
        } else {
            let base = calendar.startOfDay(for: input.createdAt)
            if let target = calendar.date(byAdding: .day, value: settings.defaultReminderIntervalDays, to: base),
               let fire = atHour(9, on: target, calendar: calendar) {
                add("undated", fire, "还没有定期限，要不要定一个？")
            }
        }

        var seen = Set<String>()
        let deduped = items
            .sorted { $0.fireDate < $1.fireDate }
            .filter { seen.insert($0.identifier).inserted }

        return Array(deduped.prefix(maxPerPlan))
    }

    /// 把落在免打扰时段内的提醒顺延到该时段结束的时刻（PRD §8.3）。
    public static func adjustedForQuietHours(_ date: Date, quiet: QuietHours, calendar: Calendar) -> Date {
        guard quiet.enabled else { return date }

        let hour = calendar.component(.hour, from: date)
        let wrapsMidnight = quiet.startHour > quiet.endHour
        let inQuiet: Bool
        if wrapsMidnight {
            inQuiet = hour >= quiet.startHour || hour < quiet.endHour
        } else {
            inQuiet = hour >= quiet.startHour && hour < quiet.endHour
        }
        guard inQuiet else { return date }

        var day = calendar.startOfDay(for: date)
        if wrapsMidnight && hour >= quiet.startHour {
            day = calendar.date(byAdding: .day, value: 1, to: day) ?? day
        }
        return calendar.date(bySettingHour: quiet.endHour, minute: 0, second: 0, of: day) ?? date
    }

    private static func atHour(_ hour: Int, on day: Date, calendar: Calendar) -> Date? {
        calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)
    }
}
