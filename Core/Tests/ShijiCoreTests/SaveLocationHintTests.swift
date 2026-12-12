import XCTest
@testable import ShijiCore

final class SaveLocationHintTests: XCTestCase {

    func testPositionsFollowDisplayOrder() {
        XCTAssertEqual(SaveLocationHint.position(of: .home), 1)
        XCTAssertEqual(SaveLocationHint.position(of: .records), 2)
        XCTAssertEqual(SaveLocationHint.position(of: .organize), 3)
        XCTAssertEqual(SaveLocationHint.position(of: .deadlines), 4)
        XCTAssertEqual(SaveLocationHint.position(of: .settings), 5)
    }

    func testSavedMessageMentionsTabTitle() {
        XCTAssertEqual(SaveLocationHint.savedMessage(for: .records), "已保存到「记录」")
        XCTAssertEqual(SaveLocationHint.savedMessage(for: .deadlines), "已保存到「期限」")
    }

    func testGuidanceContainsOrdinalAndTitle() {
        let records = SaveLocationHint.guidance(for: .records)
        XCTAssertTrue(records.contains("第 2 个"))
        XCTAssertTrue(records.contains("记录"))

        let deadlines = SaveLocationHint.guidance(for: .deadlines)
        XCTAssertTrue(deadlines.contains("第 4 个"))
        XCTAssertTrue(deadlines.contains("期限"))
    }

    func testJumpActionTitle() {
        XCTAssertEqual(SaveLocationHint.jumpActionTitle(for: .records), "去「记录」")
    }

    func testBannerTextCombinesLocationAndPosition() {
        XCTAssertEqual(SaveLocationHint.bannerText(for: .records), "已保存到「记录」（底部第 2 个）")
        XCTAssertEqual(SaveLocationHint.bannerText(for: .deadlines), "已保存到「期限」（底部第 4 个）")
    }

    func testEveryTabHasGuidance() {
        for tab in AppTab.allCases {
            XCTAssertFalse(SaveLocationHint.guidance(for: tab).isEmpty)
        }
    }
}
