import Foundation
import SwiftData
import ShijiCore

/// 计划（PRD §5.3）。
@Model
final class Plan {
    @Attribute(.unique) var id: UUID

    var title: String
    var note: String

    /// 期限；nil 表示「无期限计划」，走默认间隔提醒。
    var dueDate: Date?

    /// 期限是否包含具体时刻。仅日期时按当天 9:00 处理。
    var hasDueTime: Bool

    /// 自定义提醒时间；nil 表示按规则自动计算。
    var remindAt: Date?

    var statusRaw: String
    var isImportant: Bool

    /// 由哪条记录转来；手工新建为 nil。
    var sourceEntryID: UUID?

    var createdAt: Date
    var completedAt: Date?

    init(
        id: UUID = UUID(),
        title: String,
        note: String = "",
        dueDate: Date? = nil,
        hasDueTime: Bool = false,
        remindAt: Date? = nil,
        status: PlanStatus = .pending,
        isImportant: Bool = false,
        sourceEntryID: UUID? = nil,
        createdAt: Date = .now,
        completedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.note = note
        self.dueDate = dueDate
        self.hasDueTime = hasDueTime
        self.remindAt = remindAt
        self.statusRaw = status.rawValue
        self.isImportant = isImportant
        self.sourceEntryID = sourceEntryID
        self.createdAt = createdAt
        self.completedAt = completedAt
    }
}

extension Plan {
    var status: PlanStatus {
        get { PlanStatus(rawValue: statusRaw) ?? .pending }
        set { statusRaw = newValue.rawValue }
    }

    /// 是否无期限（PRD §5.3）。
    var isUndated: Bool { dueDate == nil }

    /// 是否逾期：有期限、未完成、且期限早于现在。
    func isOverdue(now: Date = .now) -> Bool {
        guard let dueDate, status == .pending else { return false }
        return dueDate < now
    }
}
