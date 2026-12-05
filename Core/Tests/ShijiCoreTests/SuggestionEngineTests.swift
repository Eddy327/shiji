import XCTest
@testable import ShijiCore

final class SuggestionEngineTests: XCTestCase {

    private var base: Date {
        Date(timeIntervalSince1970: 1_766_000_000)
    }

    private func entry(
        _ id: Int,
        title: String = "",
        content: String,
        tags: [String] = [],
        minutesLater: Int = 0
    ) -> EntrySummary {
        EntrySummary(
            id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", id))!,
            title: title,
            content: content,
            tagNames: tags,
            createdAt: base.addingTimeInterval(TimeInterval(minutesLater * 60))
        )
    }

    func testFewerThanTwoEntriesProducesNothing() {
        XCTAssertTrue(SuggestionEngine.suggestions(for: [entry(1, content: "装修")]).isEmpty)
        XCTAssertTrue(SuggestionEngine.suggestions(for: []).isEmpty)
    }

    func testSharedTagGroups() {
        let items = [
            entry(1, content: "买瓷砖", tags: ["装修"]),
            entry(2, content: "量尺寸", tags: ["装修"])
        ]
        let result = SuggestionEngine.suggestions(for: items)
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result[0].reason, .sharedTag("装修"))
        XCTAssertEqual(result[0].entryIDs.count, 2)
    }

    func testSharedKeywordGroupsWithoutTags() {
        let items = [
            entry(1, content: "这个书架配色不错"),
            entry(2, content: "书架想照着做一个")
        ]
        let result = SuggestionEngine.suggestions(for: items)
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result[0].entryIDs.count, 2)
        if case .sharedKeyword(let keyword) = result[0].reason {
            XCTAssertEqual(keyword, "书架")
        } else {
            XCTFail("应命中关键词规则")
        }
    }

    func testUnrelatedEntriesProduceNothing() {
        let items = [
            entry(1, content: "买菜"),
            entry(2, content: "开会")
        ]
        XCTAssertTrue(SuggestionEngine.suggestions(for: items).isEmpty)
    }

    func testEntryAppearsInAtMostOneGroup() {
        let items = [
            entry(1, content: "书架配色", tags: ["装修"]),
            entry(2, content: "书架尺寸", tags: ["装修"]),
            entry(3, content: "书架安装")
        ]
        let result = SuggestionEngine.suggestions(for: items)
        let allIDs = result.flatMap(\.entryIDs)
        XCTAssertEqual(allIDs.count, Set(allIDs).count, "同一条记录不能出现在多个建议里")
    }

    func testGroupsAreCappedInSize() {
        let items = (1...6).map { entry($0, content: "装修第\($0)条", tags: ["装修"]) }
        let result = SuggestionEngine.suggestions(for: items)
        XCTAssertEqual(result.first?.entryIDs.count, SuggestionEngine.maxGroupSize)
    }

    func testRespectsLimit() {
        var items: [EntrySummary] = []
        for index in 0..<8 {
            items.append(entry(index * 2 + 1, content: "内容甲\(index)", tags: ["标签\(index)"]))
            items.append(entry(index * 2 + 2, content: "内容乙\(index)", tags: ["标签\(index)"]))
        }
        let result = SuggestionEngine.suggestions(for: items, limit: 3)
        XCTAssertEqual(result.count, 3)
    }

    func testStopwordsAreIgnored() {
        let keywords = SuggestionEngine.extractKeywords(entry(1, content: "今天可以这个"))
        XCTAssertFalse(keywords.contains("今天"))
        XCTAssertFalse(keywords.contains("可以"))
        XCTAssertFalse(keywords.contains("这个"))
    }

    func testReasonDisplayText() {
        XCTAssertEqual(SuggestionReason.sharedTag("装修").displayText, "都打了「装修」标签")
        XCTAssertEqual(SuggestionReason.sharedKeyword("书架").displayText, "都提到了「书架」")
    }
}

final class SummaryComposerTests: XCTestCase {

    func testTitleUsesFirstNonEmptyTitle() {
        XCTAssertEqual(SummaryComposer.title(for: ["", "  ", "装修要点"]), "装修要点")
    }

    func testTitleFallsBackWhenAllEmpty() {
        XCTAssertEqual(SummaryComposer.title(for: ["", "   "]), "新摘要")
        XCTAssertEqual(SummaryComposer.title(for: []), "新摘要")
    }

    func testTitleIsTruncated() {
        let long = String(repeating: "标", count: 120)
        XCTAssertEqual(SummaryComposer.title(for: [long]).count, ContentLimits.summaryTitleMax)
    }

    func testBodyJoinsWithBlankLineAndSkipsEmpty() {
        let body = SummaryComposer.body(for: ["第一段", "", "  ", "第二段"])
        XCTAssertEqual(body, "第一段\n\n第二段")
    }

    func testBodyIsTruncated() {
        let long = String(repeating: "文", count: ContentLimits.summaryBodyMax + 100)
        XCTAssertEqual(SummaryComposer.body(for: [long]).count, ContentLimits.summaryBodyMax)
    }
}
