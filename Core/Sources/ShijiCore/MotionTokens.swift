import Foundation

/// 动效参数集中管理。
///
/// 动画本身无法在单元测试里断言，但参数范围可以：
/// 时长必须为正、弹簧阻尼必须落在 (0,1)，避免有人随手改成负数或过冲严重的值。
public enum MotionTokens {

    /// 切换底部标签：弹簧响应时长（秒）。
    public static let tabSwitchResponse: Double = 0.34

    /// 切换底部标签：阻尼比。1 为临界阻尼，越小越有回弹。
    public static let tabSwitchDamping: Double = 0.86

    /// 浮层出现与消失的时长（秒）。
    public static let bannerDuration: Double = 0.26

    /// 浮层自动消失前的停留时间（秒）。
    public static let bannerVisibleSeconds: Double = 4.5

    /// 选中态图标缩放比例。
    public static let selectedIconScale: Double = 1.0

    /// 未选中态图标缩放比例（略缩小，切换时产生轻微的呼吸感）。
    public static let unselectedIconScale: Double = 0.92

    /// 选中态图标相对未选中的放大倍率。
    public static var iconScaleDelta: Double {
        selectedIconScale / unselectedIconScale
    }
}
