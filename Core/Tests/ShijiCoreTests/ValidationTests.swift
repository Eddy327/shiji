import XCTest
@testable import ShijiCore

/// 校验规则测试。规则数值全部来自 PRD §5，改动任何一个上限都必须同步改测试。
final class ValidationTests: XCTestCase {

    // MARK: - 记录正文

    func testEntryContentRejectsEmptyAndWhitespaceOnly() {
        XCTAssertThrowsError(try Validator.entryContent("")) { error in
            XCTAssertEqual(error as? ValidationError, .emptyText)
        }
        XCTAssertThrowsError(try Validator.entryContent("   \n\t  ")) { error in
            XCTAssertEqual(error as? ValidationError, .emptyText)
        }
    }

    func testEntryContentTrimsSurroundingWhitespace() throws {
        let result = try Validator.entryContent("\n  买菜  \n")
        XCTAssertEqual(result, "买菜")
    }

    func testEntryContentAcceptsExactLimit() throws {
        let text = String(repeating: "字", count: ContentLimits.entryContentMax)
        XCTAssertNoThrow(try Validator.entryContent(text))
    }

    func testEntryContentRejectsOverLimit() {
        let text = String(repeating: "字", count: ContentLimits.entryContentMax + 1)
        XCTAssertThrowsError(try Validator.entryContent(text)) { error in
            XCTAssertEqual(error as? ValidationError, .textTooLong(limit: ContentLimits.entryContentMax))
        }
    }

    // MARK: - 标题派生

    func testDeriveTitleUsesFirstNonEmptyLine() {
        XCTAssertEqual(Validator.deriveTitle(from: "\n\n  给妈妈打电话  \n后面还有内容"), "给妈妈打电话")
    }

    func testDeriveTitleTruncatesToThirtyCharacters() {
        let longLine = String(repeating: "长", count: 50)
        let title = Validator.deriveTitle(from: longLine)
        XCTAssertEqual(title.count, ContentLimits.entryTitleMax)
    }

    func testDeriveTitleReturnsEmptyWhenContentIsBlank() {
        XCTAssertEqual(Validator.deriveTitle(from: "   \n  \n"), "")
    }

    // MARK: - 图片数量

    func testImageCountAllowsNine() {
        XCTAssertNoThrow(try Validator.imageCount(0))
        XCTAssertNoThrow(try Validator.imageCount(9))
    }

    func testImageCountRejectsTen() {
        XCTAssertThrowsError(try Validator.imageCount(10)) { error in
            XCTAssertEqual(error as? ValidationError, .tooManyItems(limit: 9))
        }
    }

    // MARK: - 计划标题

    func testPlanTitleRejectsBlank() {
        XCTAssertThrowsError(try Validator.planTitle("   ")) { error in
            XCTAssertEqual(error as? ValidationError, .emptyText)
        }
    }

    func testPlanTitleAcceptsExactLimitAndRejectsOver() throws {
        let exact = String(repeating: "计", count: ContentLimits.planTitleMax)
        XCTAssertEqual(try Validator.planTitle(exact), exact)

        let over = String(repeating: "计", count: ContentLimits.planTitleMax + 1)
        XCTAssertThrowsError(try Validator.planTitle(over)) { error in
            XCTAssertEqual(error as? ValidationError, .textTooLong(limit: ContentLimits.planTitleMax))
        }
    }

    // MARK: - 标签名

    func testTagNameTrimsAndRejectsBlank() throws {
        XCTAssertEqual(try Validator.tagName("  工作  ", existing: []), "工作")
        XCTAssertThrowsError(try Validator.tagName("   ", existing: [])) { error in
            XCTAssertEqual(error as? ValidationError, .emptyText)
        }
    }

    func testTagNameRejectsDuplicateIgnoringCase() {
        XCTAssertThrowsError(try Validator.tagName("Work", existing: ["work"])) { error in
            XCTAssertEqual(error as? ValidationError, .duplicateName)
        }
    }

    func testTagNameAcceptsExactLimitAndRejectsOver() throws {
        let exact = String(repeating: "标", count: ContentLimits.tagNameMax)
        XCTAssertEqual(try Validator.tagName(exact, existing: []), exact)

        let over = String(repeating: "标", count: ContentLimits.tagNameMax + 1)
        XCTAssertThrowsError(try Validator.tagName(over, existing: [])) { error in
            XCTAssertEqual(error as? ValidationError, .textTooLong(limit: ContentLimits.tagNameMax))
        }
    }

    // MARK: - 标签总数

    func testTagCountRejectsAtLimit() {
        XCTAssertNoThrow(try Validator.tagCount(ContentLimits.tagCountMax - 1))
        XCTAssertThrowsError(try Validator.tagCount(ContentLimits.tagCountMax))
    }
}
