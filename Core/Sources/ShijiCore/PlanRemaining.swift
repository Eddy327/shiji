import Foundation

/// 计划的剩余时间文案（PRD §8.3：说人话）。
///
/// 纯函数，按「天」粒度计算，便于测试与复用。
public enum PlanRemaining {

    /// 生成人话描述：「已逾期 2 天」「今天」「明天」「还有 5 天」「12月20日」「无期限」「已完成」。
    public static func describe(
        dueDate: Date?,
        isCompleted: Bool,
        now: Date,
        calendar: Calendar
    ) -> String {
        if isCompleted { return "已完成" }
        guard let dueDate else { return "无期限" }

        let today = calendar.startOfDay(for: now)
        let dueDay = calendar.startOfDay(for: dueDate)
        let days = calendar.dateComponents([.day], from: today, to: dueDay).day ?? 0

        if days < 0 {
            return "已逾期 \(-days) 天"
        }

        switch days {
        case 0: return "今天"
        case 1: return "明天"
        case 2...7: return "还有 \(days) 天"
        default:
            let parts = calendar.dateComponents([.month, .day], from: dueDate)
            return "\(parts.month ?? 0)月\(parts.day ?? 0)日"
        }
    }

    /// 是否逾期（按天粒度，当天不算逾期）。
    public static func isOverdue(
        dueDate: Date?,
        isCompleted: Bool,
        now: Date,
        calendar: Calendar
    ) -> Bool {
        guard !isCompleted, let dueDate else { return false }
        return calendar.startOfDay(for: dueDate) < calendar.startOfDay(for: now)
    }

    /// 是否今天到期（含逾期，用于首页「今日计划」归集）。
    public static func isToday(
        dueDate: Date?,
        now: Date,
        calendar: Calendar
    ) -> Bool {
        guard let dueDate else { return false }
        return calendar.isDate(dueDate, inSameDayAs: now)
    }
}
