import Foundation
import ShijiCore

/// 从记录生成计划的统一入口。
///
/// 编辑器与列表都调用这里，保证「转成计划」的行为一致：
/// 标题取记录标题、期限取正文中识别到的日期（没有则不设期限），
/// 并保留 sourceEntryID 指回原记录（PRD §6.2）。
enum PlanFactory {
    static func makePlan(from entry: Entry, now: Date = .now, calendar: Calendar = .current) -> Plan {
        let parsed = ChineseDateParser.parseFirst(in: entry.content, reference: now, calendar: calendar)
        let title = String(entry.displayTitle.prefix(ContentLimits.planTitleMax))
        return Plan(
            title: title,
            dueDate: parsed?.date,
            hasDueTime: parsed?.hasTime ?? false,
            sourceEntryID: entry.id
        )
    }
}
