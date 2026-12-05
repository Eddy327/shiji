import Foundation

/// 由多条记录生成摘要的文本规则（PRD §5.4）。
public enum SummaryComposer {

    /// 标题取第一条非空记录标题，截到 100 字；都没有时用「新摘要」。
    public static func title(for entryTitles: [String]) -> String {
        let first = entryTitles
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
        guard let first else { return "新摘要" }
        return String(first.prefix(ContentLimits.summaryTitleMax))
    }

    /// 正文把各条记录按顺序拼接，空内容跳过，段间空一行。
    public static func body(for entryContents: [String]) -> String {
        let parts = entryContents
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let joined = parts.joined(separator: "\n\n")
        return String(joined.prefix(ContentLimits.summaryBodyMax))
    }
}
