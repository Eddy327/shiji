import Foundation

/// 记录搜索的匹配规则（PRD §5.1：标题 + 正文 + 标签名）。
///
/// 做成纯函数而不是 SwiftData 谓词，一是便于测试，二是个人规模数据量下
/// 内存过滤完全够用，且行为可预测。
public enum SearchMatcher {

    /// 关键词为空视为全部匹配。
    public static func matches(query: String, title: String, content: String, tagNames: [String]) -> Bool {
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return true }

        if title.localizedCaseInsensitiveContains(keyword) { return true }
        if content.localizedCaseInsensitiveContains(keyword) { return true }
        return tagNames.contains { $0.localizedCaseInsensitiveContains(keyword) }
    }
}
