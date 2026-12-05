import XCTest
@testable import ShijiCore

final class SearchMatcherTests: XCTestCase {

    private func match(_ query: String, title: String = "", content: String = "", tags: [String] = []) -> Bool {
        SearchMatcher.matches(query: query, title: title, content: content, tagNames: tags)
    }

    func testEmptyQueryMatchesEverything() {
        XCTAssertTrue(match(""))
        XCTAssertTrue(match("   "))
    }

    func testMatchesTitle() {
        XCTAssertTrue(match("物业", title: "物业电梯维修"))
    }

    func testMatchesContentOnly() {
        XCTAssertTrue(match("书架", title: "装修", content: "这个书架配色不错"))
    }

    func testMatchesTagName() {
        XCTAssertTrue(match("装修", title: "随手记", content: "无关内容", tags: ["装修", "想法"]))
    }

    func testNoMatch() {
        XCTAssertFalse(match("不存在的词", title: "装修", content: "书架", tags: ["生活"]))
    }

    func testCaseInsensitiveForLatin() {
        XCTAssertTrue(match("BOOK", content: "book shelf"))
        XCTAssertTrue(match("book", content: "BOOK SHELF"))
    }

    func testQueryIsTrimmed() {
        XCTAssertTrue(match("  书架  ", content: "这个书架配色不错"))
    }
}
