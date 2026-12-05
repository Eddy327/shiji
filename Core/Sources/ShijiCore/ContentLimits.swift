import Foundation

/// 各字段的长度与数量上限，集中定义。
///
/// 数值来自 PRD §5：任何界面与校验都必须引用这里，不允许在视图里写魔法数字。
public enum ContentLimits {
    /// 记录正文上限（PRD §5.1）
    public static let entryContentMax = 10_000
    /// 记录标题为自动派生，取正文首行前 30 字（PRD §5.1）
    public static let entryTitleMax = 30
    /// 单条记录的图片上限（PRD §5.1）
    public static let entryImagesMax = 9
    /// 计划标题上限（PRD §5.3）
    public static let planTitleMax = 100
    /// 计划备注上限
    public static let planNoteMax = 2_000
    /// 摘要标题上限（PRD §5.4）
    public static let summaryTitleMax = 100
    /// 摘要正文上限（PRD §5.4）
    public static let summaryBodyMax = 5_000
    /// 标签名长度上限（PRD §5.2）
    public static let tagNameMax = 20
    /// 标签总数上限（PRD §5.2）
    public static let tagCountMax = 50
}
