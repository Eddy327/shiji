import Foundation
import SwiftData

/// 摘要（PRD §5.4）。
@Model
final class Summary {
    @Attribute(.unique) var id: UUID
    var title: String
    var body: String

    /// 关联的记录 id；可以为空（纯手写摘要）。
    var entryIDs: [UUID]

    var isPinned: Bool

    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        body: String = "",
        entryIDs: [UUID] = [],
        isPinned: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.entryIDs = entryIDs
        self.isPinned = isPinned
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
