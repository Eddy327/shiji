import Foundation

/// 底部导航的五个 Tab。
///
/// 顺序与标题由 PRD §2.1 规定，是产品结构的硬约束：
/// 首页 → 记录 → 整理 → 期限 → 设置。
public enum AppTab: String, CaseIterable, Identifiable, Sendable {
    case home
    case records
    case organize
    case deadlines
    case settings

    public var id: String { rawValue }

    /// Tab 标题（中文，见 PRD §2.1）。
    public var title: String {
        switch self {
        case .home: return "首页"
        case .records: return "记录"
        case .organize: return "整理"
        case .deadlines: return "期限"
        case .settings: return "设置"
        }
    }

    /// 使用的 SF Symbols 图标名。
    public var systemImage: String {
        switch self {
        case .home: return "house"
        case .records: return "square.and.pencil"
        case .organize: return "square.grid.2x2"
        case .deadlines: return "clock"
        case .settings: return "gearshape"
        }
    }

    /// 界面上实际的展示顺序。PRD §2.1 要求固定为此顺序。
    public static let displayOrder: [AppTab] = [
        .home,
        .records,
        .organize,
        .deadlines,
        .settings
    ]

    /// 默认选中的 Tab（打开 App 落在首页）。
    public static let defaultSelection: AppTab = .home
}
