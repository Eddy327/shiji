import Foundation
import SwiftData

/// 标签（PRD §5.2）。
@Model
final class Tag {
    @Attribute(.unique) var id: UUID
    var name: String

    /// 十六进制颜色字符串，如 "F2994A"。存字符串而不是 Color，便于持久化与跨平台。
    var colorHex: String

    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        colorHex: String = "F2994A",
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.createdAt = createdAt
    }
}
