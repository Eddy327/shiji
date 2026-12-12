import Foundation

/// 保存后告诉用户「东西存到哪去了」。
///
/// 首页的快捷入口保存后没有反馈，用户不知道去哪个标签找，
/// 这里统一生成位置提示，避免各处手写文案不一致。
public enum SaveLocationHint {

    /// 标签在底部导航里的序号（从 1 开始）。
    public static func position(of tab: AppTab) -> Int {
        guard let index = AppTab.displayOrder.firstIndex(of: tab) else { return 1 }
        return index + 1
    }

    /// 保存成功的主文案。
    public static func savedMessage(for tab: AppTab) -> String {
        "已保存到「\(tab.title)」"
    }

    /// 引导文案，明确告诉用户在底部第几个标签。
    public static func guidance(for tab: AppTab) -> String {
        "在底部第 \(position(of: tab)) 个标签「\(tab.title)」里可以找到。"
    }

    /// 「去看看」按钮上的文字。
    public static func jumpActionTitle(for tab: AppTab) -> String {
        "去「\(tab.title)」"
    }

    /// 浮层提示用的一行文案：既说存在哪，也说在第几个标签。
    public static func bannerText(for tab: AppTab) -> String {
        "\(savedMessage(for: tab))（底部第 \(position(of: tab)) 个）"
    }
}
