import SwiftUI

extension View {
    /// 液态玻璃面板。
    ///
    /// iOS 26 起使用系统的 `glassEffect`，与系统底栏、控制中心同一套材质；
    /// 更低版本回退到超薄毛玻璃，保证视觉不塌陷。
    @ViewBuilder
    func glassPanel(cornerRadius: CGFloat) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(
                .regular,
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
        } else {
            self.background(
                .ultraThinMaterial,
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
        }
    }
}
