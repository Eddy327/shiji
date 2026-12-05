import Foundation

/// 首页用到的计划快照。
public struct HomePlanInput: Equatable, Sendable {
    public let id: UUID
    public let title: String
    public let dueDate: Date?
    public let isCompleted: Bool

    public init(id: UUID, title: String, dueDate: Date?, isCompleted: Bool) {
        self.id = id
        self.title = title
        self.dueDate = dueDate
        self.isCompleted = isCompleted
    }
}

/// 首页展示的一条计划。
public struct HomePlanItem: Equatable, Sendable, Identifiable {
    public let id: UUID
    public let title: String
    public let dueDate: Date?
    public let remainingText: String
    public let isOverdue: Bool
}

/// 首页两个计划区块的归集规则（PRD §3.1）。
public enum HomeAggregator {
    /// 「即将到期」看未来几天。
    public static let upcomingWindowDays = 3
    /// 每个区块最多展示几条。
    public static let maxItems = 10

    /// 今日计划：今天到期且未完成。
    public static func today(_ plans: [HomePlanInput], now: Date, calendar: Calendar) -> [HomePlanItem] {
        plans
            .filter { !$0.isCompleted }
            .filter { plan in
                guard let due = plan.dueDate else { return false }
                return calendar.isDate(due, inSameDayAs: now)
            }
            .sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
            .prefix(maxItems)
            .map { item(from: $0, now: now, calendar: calendar) }
    }

    /// 即将到期：已逾期优先，其次是未来 N 天内到期，且未完成。
    public static func upcoming(_ plans: [HomePlanInput], now: Date, calendar: Calendar) -> [HomePlanItem] {
        let windowEnd = calendar.date(byAdding: .day, value: upcomingWindowDays, to: now) ?? now

        return plans
            .filter { !$0.isCompleted }
            .filter { plan in
                guard let due = plan.dueDate else { return false }
                if PlanRemaining.isOverdue(dueDate: due, isCompleted: false, now: now, calendar: calendar) {
                    return true
                }
                return due > now && due <= windowEnd
            }
            .sorted { first, second in
                let firstOverdue = PlanRemaining.isOverdue(
                    dueDate: first.dueDate, isCompleted: false, now: now, calendar: calendar
                )
                let secondOverdue = PlanRemaining.isOverdue(
                    dueDate: second.dueDate, isCompleted: false, now: now, calendar: calendar
                )
                if firstOverdue != secondOverdue { return firstOverdue }
                return (first.dueDate ?? .distantFuture) < (second.dueDate ?? .distantFuture)
            }
            .prefix(maxItems)
            .map { item(from: $0, now: now, calendar: calendar) }
    }

    private static func item(from plan: HomePlanInput, now: Date, calendar: Calendar) -> HomePlanItem {
        HomePlanItem(
            id: plan.id,
            title: plan.title,
            dueDate: plan.dueDate,
            remainingText: PlanRemaining.describe(
                dueDate: plan.dueDate,
                isCompleted: plan.isCompleted,
                now: now,
                calendar: calendar
            ),
            isOverdue: PlanRemaining.isOverdue(
                dueDate: plan.dueDate,
                isCompleted: plan.isCompleted,
                now: now,
                calendar: calendar
            )
        )
    }
}
