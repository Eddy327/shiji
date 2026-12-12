import Foundation

/// 备份文件的说明文案与风险提示。
///
/// 恢复是唯一会**破坏现有数据**的操作，所以在点下去之前必须让用户看清：
/// 这份备份里有什么、会替换掉什么、以及不可撤销。
public enum BackupDescription {

    /// 「这份备份包含……」。
    public static func contents(_ document: BackupDocument) -> String {
        "\(document.entries.count) 条记录、\(document.plans.count) 个计划、\(document.summaries.count) 条摘要、\(document.tags.count) 个标签"
    }

    /// 导出时间，精确到分钟。
    public static func exportTime(_ document: BackupDocument) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日 HH:mm"
        return formatter.string(from: document.exportedAt)
    }

    /// 覆盖恢复前的高风险警告，必须同时给出「现有多少」和「将变成多少」。
    public static func overwriteWarning(currentEntries: Int, incomingEntries: Int) -> String {
        "覆盖会用备份里的 \(incomingEntries) 条记录替换现有的 \(currentEntries) 条记录；"
            + "现有的计划、摘要、标签会一并清空，且无法撤销。"
            + "建议先导出一份当前数据再恢复。"
    }

    /// 合并恢复的说明（不会删除现有数据）。
    public static func mergeHint(incomingEntries: Int) -> String {
        "合并会保留现有数据，只补充备份里尚不存在的 \(incomingEntries) 条记录，不会删除任何东西。"
    }

    /// 快照回滚的警告。
    public static func snapshotWarning(currentEntries: Int) -> String {
        "回滚会把当前 \(currentEntries) 条记录整体替换成该快照的内容，且无法撤销。"
    }

    /// 导出成功后的存放位置提示。
    public static func exportLocationHint(fileName: String) -> String {
        "已保存到「文件」App 的 拾记/Exports/\(fileName)。请勿在「文件」里随意删除，它是重装后恢复数据的唯一凭据。"
    }
}
