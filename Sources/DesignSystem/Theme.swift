import Foundation
import SwiftUI

/// 视觉常量。所有界面只从这里取值，避免各处散落魔法数字。
enum Theme {
    /// 主色：暖橙。跟随系统深色模式时 iOS 会自动调整可读性。
    static let accent = Color(red: 0.957, green: 0.545, blue: 0.216)

    static let cornerRadius: CGFloat = 16
    static let cardPadding: CGFloat = 16
    static let sectionSpacing: CGFloat = 24
    static let rowSpacing: CGFloat = 12
    static let smallSpacing: CGFloat = 8

    /// 把 "F2994A" 这样的十六进制字符串转成颜色。
    static func color(fromHex hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "# "))
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let red = Double((value >> 16) & 0xFF) / 255.0
        let green = Double((value >> 8) & 0xFF) / 255.0
        let blue = Double(value & 0xFF) / 255.0
        return Color(red: red, green: green, blue: blue)
    }
}
