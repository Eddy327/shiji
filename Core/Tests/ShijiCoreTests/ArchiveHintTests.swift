import XCTest
@testable import ShijiCore

final class ArchiveHintTests: XCTestCase {

    func testArchivedMessageExplainsWhereToLook() {
        let text = ArchiveHint.archivedMessage()
        XCTAssertTrue(text.contains("已归档"))
        XCTAssertTrue(text.contains("记录"))
        XCTAssertTrue(text.contains("取消归档"))
    }

    func testBannerTitleShowsCount() {
        XCTAssertEqual(ArchiveHint.bannerTitle(count: 3), "已归档 3 条 · 点此查看")
        XCTAssertEqual(ArchiveHint.bannerTitle(count: 1), "已归档 1 条 · 点此查看")
    }

    func testBannerTitleHandlesEmpty() {
        XCTAssertEqual(ArchiveHint.bannerTitle(count: 0), "没有已归档的记录")
        XCTAssertEqual(ArchiveHint.bannerTitle(count: -1), "没有已归档的记录")
    }

    func testUnarchivedMessage() {
        XCTAssertTrue(ArchiveHint.unarchivedMessage().contains("取消归档"))
    }

    func testToggleTitleReflectsState() {
        XCTAssertEqual(ArchiveHint.toggleTitle(showingArchived: false), "显示已归档")
        XCTAssertEqual(ArchiveHint.toggleTitle(showingArchived: true), "只看未归档")
    }

    func testRowBadge() {
        XCTAssertEqual(ArchiveHint.rowBadge(), "已归档")
    }
}
