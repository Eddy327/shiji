import Foundation
import SwiftData

/// 一条记录（PRD §5.1）。
///
/// 标签用 `tagIDs` 存 UUID 数组而不是 SwiftData 关系，避免多对多关系的级联与反查陷阱；
/// 删除标签时记录不受影响，符合 PRD §6.2 的删除规则。
@Model
final class Entry {
    @Attribute(.unique) var id: UUID

    /// 标题为自动派生值；空字符串表示「无标题」，界面上回退显示正文首行。
    var title: String

    var content: String

    /// 图片文件名（不含路径），真实文件在 Documents/Images 下。
    var imageFileNames: [String]

    var tagIDs: [UUID]

    var isImportant: Bool
    var isArchived: Bool

    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String = "",
        content: String,
        imageFileNames: [String] = [],
        tagIDs: [UUID] = [],
        isImportant: Bool = false,
        isArchived: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.imageFileNames = imageFileNames
        self.tagIDs = tagIDs
        self.isImportant = isImportant
        self.isArchived = isArchived
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

extension Entry {
    /// 界面上优先展示的标题：有标题用标题，否则回退正文首行。
    var displayTitle: String {
        if !title.isEmpty { return title }
        let firstLine = content
            .split(whereSeparator: { $0.isNewline })
            .map(String.init)
            .first { !$0.trimmingCharacters(in: .whitespaces).isEmpty } ?? ""
        let trimmed = firstLine.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? "无标题" : trimmed
    }
}
