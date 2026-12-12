import Foundation

/// 归档相关的提示文案。
///
/// 归档后记录会从默认列表消失，如果没有任何提示，用户会以为数据丢了。
public enum ArchiveHint {

    /// 归档成功后告诉用户去哪看。
    public static func archivedMessage() -> String {
        "已归档。它不会出现在默认列表里，可以在「记录」页顶部的归档入口查看或取消归档。"
    }

    /// 列表顶部的归档入口标题。
    public static func bannerTitle(count: Int) -> String {
        count <= 0 ? "没有已归档的记录" : "已归档 \(count) 条 · 点此查看"
    }

    /// 取消归档后的提示。
    public static func unarchivedMessage() -> String {
        "已取消归档，这条记录回到了默认列表。"
    }

    /// 筛选菜单里的开关文案。
    public static func toggleTitle(showingArchived: Bool) -> String {
        showingArchived ? "只看未归档" : "显示已归档"
    }

    /// 归档状态下的行内标记。
    public static func rowBadge() -> String {
        "已归档"
    }
}
