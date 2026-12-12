import Foundation

/// 左右滑动的方向。
public enum SwipeDirection: Sendable {
    case left
    case right
}

/// 左右滑动切换底部 Tab 的判定规则。
///
/// 抽成纯函数，是因为手势本身无法在单元测试里可靠模拟，
/// 但「往哪滑、到头了怎么办」这些判断可以被完整覆盖。
public enum TabSwipeResolver {

    /// 触发切换所需的最小水平位移（点）。
    public static let minimumDistance: Double = 80

    /// 水平位移至少要是垂直位移的多少倍，才认为是「横滑」而不是「竖滚」。
    public static let horizontalRatio: Double = 1.8

    /// 按方向取相邻 Tab：向左 → 下一个，向右 → 上一个；到头返回 nil。
    public static func target(from current: AppTab, moving direction: SwipeDirection) -> AppTab? {
        let order = AppTab.displayOrder
        guard let index = order.firstIndex(of: current) else { return nil }

        let nextIndex = direction == .left ? index + 1 : index - 1
        guard order.indices.contains(nextIndex) else { return nil }

        return order[nextIndex]
    }

    /// 按位移判断目标 Tab。
    ///
    /// - 向左滑（deltaX < 0）→ 下一个 Tab
    /// - 向右滑（deltaX > 0）→ 上一个 Tab
    /// - 竖直方向占优或位移不够 → nil
    public static func target(from current: AppTab, deltaX: Double, deltaY: Double) -> AppTab? {
        let horizontal = abs(deltaX)
        let vertical = abs(deltaY)

        guard horizontal >= minimumDistance else { return nil }
        guard horizontal >= vertical * horizontalRatio else { return nil }

        return target(from: current, moving: deltaX < 0 ? .left : .right)
    }
}
