import Foundation

/// 校验失败的原因。带明确的用户可读文案，界面可直接展示。
public enum ValidationError: Error, Equatable {
    case emptyText
    case textTooLong(limit: Int)
    case tooManyItems(limit: Int)
    case duplicateName
}

extension ValidationError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .emptyText:
            return "内容不能为空"
        case .textTooLong(let limit):
            return "最多 \(limit) 个字"
        case .tooManyItems(let limit):
            return "最多 \(limit) 项"
        case .duplicateName:
            return "已经有同名的了"
        }
    }
}

/// 纯逻辑校验。不依赖 SwiftUI / SwiftData，可直接单元测试。
public enum Validator {

    // MARK: - 记录

    /// 校验记录正文，返回去除首尾空白后的内容。
    public static func entryContent(_ raw: String) throws -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ValidationError.emptyText }
        guard trimmed.count <= ContentLimits.entryContentMax else {
            throw ValidationError.textTooLong(limit: ContentLimits.entryContentMax)
        }
        return trimmed
    }

    /// 从正文派生标题：取第一行非空内容，去首尾空白，截到 30 字（PRD §5.1）。
    /// 正文为空时返回空字符串。
    public static func deriveTitle(from content: String) -> String {
        let lines = content.split(whereSeparator: { $0.isNewline }).map(String.init)
        let firstNonEmpty = lines.first { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let trimmed = (firstNonEmpty ?? "").trimmingCharacters(in: .whitespaces)
        return String(trimmed.prefix(ContentLimits.entryTitleMax))
    }

    /// 校验图片数量（PRD §5.1：最多 9 张）。
    public static func imageCount(_ count: Int) throws {
        guard count <= ContentLimits.entryImagesMax else {
            throw ValidationError.tooManyItems(limit: ContentLimits.entryImagesMax)
        }
    }

    // MARK: - 计划

    /// 校验计划标题，返回去空白后的标题（PRD §5.3：必填，上限 100 字）。
    public static func planTitle(_ raw: String) throws -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ValidationError.emptyText }
        guard trimmed.count <= ContentLimits.planTitleMax else {
            throw ValidationError.textTooLong(limit: ContentLimits.planTitleMax)
        }
        return trimmed
    }

    // MARK: - 标签

    /// 校验标签名：去空白、非空、不超过 20 字、与已有标签不重名（忽略大小写）。
    public static func tagName(_ raw: String, existing: [String]) throws -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ValidationError.emptyText }
        guard trimmed.count <= ContentLimits.tagNameMax else {
            throw ValidationError.textTooLong(limit: ContentLimits.tagNameMax)
        }
        let lowered = trimmed.lowercased()
        if existing.contains(where: { $0.lowercased() == lowered }) {
            throw ValidationError.duplicateName
        }
        return trimmed
    }

    /// 校验标签总数（PRD §5.2：上限 50 个）。
    public static func tagCount(_ count: Int) throws {
        guard count < ContentLimits.tagCountMax else {
            throw ValidationError.tooManyItems(limit: ContentLimits.tagCountMax)
        }
    }
}
