import Foundation

/// 参与相关性判断的记录快照（避免 Core 依赖 SwiftData）。
public struct EntrySummary: Equatable, Sendable {
    public let id: UUID
    public let title: String
    public let content: String
    public let tagNames: [String]
    public let createdAt: Date

    public init(id: UUID, title: String, content: String, tagNames: [String], createdAt: Date) {
        self.id = id
        self.title = title
        self.content = content
        self.tagNames = tagNames
        self.createdAt = createdAt
    }
}

/// 建议成组的原因。
public enum SuggestionReason: Equatable, Sendable {
    case sharedTag(String)
    case sharedKeyword(String)

    public var displayText: String {
        switch self {
        case .sharedTag(let tag): return "都打了「\(tag)」标签"
        case .sharedKeyword(let keyword): return "都提到了「\(keyword)」"
        }
    }
}

/// 一条「可能相关」的建议，必须由用户确认后才生效（PRD §5、D-02）。
public struct EntryGroupSuggestion: Equatable, Sendable {
    public let entryIDs: [UUID]
    public let reason: SuggestionReason

    public init(entryIDs: [UUID], reason: SuggestionReason) {
        self.entryIDs = entryIDs
        self.reason = reason
    }
}

/// 本地相关性判断：共用标签优先，其次是关键词重合。
///
/// 纯本地规则，不联网、不调用 AI（PRD §4）。每条记录最多出现在一个建议里。
public enum SuggestionEngine {
    public static let maxGroups = 5
    public static let maxGroupSize = 5

    public static func suggestions(for entries: [EntrySummary], limit: Int = maxGroups) -> [EntryGroupSuggestion] {
        guard entries.count >= 2 else { return [] }

        var used = Set<UUID>()
        var results: [EntryGroupSuggestion] = []

        // 规则一：共用标签
        var byTag: [String: [EntrySummary]] = [:]
        for entry in entries {
            for tag in Set(entry.tagNames) {
                byTag[tag, default: []].append(entry)
            }
        }
        for (tag, group) in byTag.sorted(by: { $0.key < $1.key }) {
            let candidates = group.filter { !used.contains($0.id) }
            guard candidates.count >= 2 else { continue }
            let chosen = Array(candidates.sorted { $0.createdAt < $1.createdAt }.prefix(maxGroupSize))
            chosen.forEach { used.insert($0.id) }
            results.append(EntryGroupSuggestion(entryIDs: chosen.map(\.id), reason: .sharedTag(tag)))
            if results.count >= limit { return results }
        }

        // 规则二：关键词重合
        var keywordsByEntry: [UUID: Set<String>] = [:]
        for entry in entries where !used.contains(entry.id) {
            keywordsByEntry[entry.id] = extractKeywords(entry)
        }

        var byKeyword: [String: [EntrySummary]] = [:]
        for entry in entries where !used.contains(entry.id) {
            for keyword in keywordsByEntry[entry.id] ?? [] {
                byKeyword[keyword, default: []].append(entry)
            }
        }
        for (keyword, group) in byKeyword.sorted(by: { $0.key < $1.key }) {
            let candidates = group.filter { !used.contains($0.id) }
            guard candidates.count >= 2 else { continue }
            let chosen = Array(candidates.sorted { $0.createdAt < $1.createdAt }.prefix(maxGroupSize))
            chosen.forEach { used.insert($0.id) }
            results.append(EntryGroupSuggestion(entryIDs: chosen.map(\.id), reason: .sharedKeyword(keyword)))
            if results.count >= limit { break }
        }

        return Array(results.prefix(limit))
    }

    /// 抽取中文二元词，过滤常见无意义组合。
    public static func extractKeywords(_ entry: EntrySummary) -> Set<String> {
        var keywords = Set<String>()
        let text = entry.title + " " + entry.content

        var run: [Character] = []
        func flush() {
            defer { run.removeAll() }
            guard run.count >= 2 else { return }
            for index in 0..<(run.count - 1) {
                let pair = String(run[index...index + 1])
                if !stopwords.contains(pair) {
                    keywords.insert(pair)
                }
            }
        }

        for character in text {
            if character.isCJKLetter {
                run.append(character)
            } else {
                flush()
            }
        }
        flush()
        return keywords
    }

    private static let stopwords: Set<String> = [
        "今天", "明天", "后天", "记得", "这个", "那个", "一个", "什么", "可以",
        "我们", "就是", "还是", "已经", "因为", "所以", "但是", "然后", "如果",
        "没有", "不要", "自己", "时候", "一起", "一下", "这些", "那些"
    ]
}

private extension Character {
    var isCJKLetter: Bool {
        unicodeScalars.allSatisfy { (0x4E00...0x9FFF).contains($0.value) }
    }
}
