import XCTest
@testable import ShijiCore

/// 校验底部导航结构严格符合 PRD §2.1。
///
/// 这组测试保证：无论后续怎么重构界面，五个模块的顺序和标题都不会被悄悄改掉。
final class AppTabTests: XCTestCase {

    func testThereAreExactlyFiveTabs() {
        XCTAssertEqual(AppTab.allCases.count, 5, "PRD §2.1 规定 App 有且只有 5 个模块")
    }

    func testDisplayOrderMatchesPRD() {
        // PRD §2.1：首页 → 记录 → 整理 → 期限 → 设置
        XCTAssertEqual(
            AppTab.displayOrder,
            [.home, .records, .organize, .deadlines, .settings],
            "底部导航顺序必须与 PRD 一致"
        )
    }

    func testDisplayOrderCoversAllCases() {
        XCTAssertEqual(
            Set(AppTab.displayOrder),
            Set(AppTab.allCases),
            "展示顺序必须完整覆盖所有 Tab，不能遗漏或重复"
        )
        XCTAssertEqual(
            AppTab.displayOrder.count,
            Set(AppTab.displayOrder).count,
            "展示顺序里不能有重复项"
        )
    }

    func testTitlesMatchPRD() {
        XCTAssertEqual(AppTab.home.title, "首页")
        XCTAssertEqual(AppTab.records.title, "记录")
        XCTAssertEqual(AppTab.organize.title, "整理")
        XCTAssertEqual(AppTab.deadlines.title, "期限")
        XCTAssertEqual(AppTab.settings.title, "设置")
    }

    func testEveryTabHasDistinctSystemImage() {
        let images = AppTab.allCases.map(\.systemImage)
        for image in images {
            XCTAssertFalse(image.isEmpty, "每个 Tab 都必须有图标名")
        }
        XCTAssertEqual(images.count, Set(images).count, "不同 Tab 的图标不应重复")
    }

    func testDefaultSelectionIsHome() {
        XCTAssertEqual(AppTab.defaultSelection, .home, "打开 App 应落在首页")
        XCTAssertTrue(
            AppTab.displayOrder.contains(AppTab.defaultSelection),
            "默认选中的 Tab 必须存在于展示顺序中"
        )
    }

    func testRawValuesAreStableIdentifiers() {
        // rawValue 用作持久化标识，不能被随意改动
        XCTAssertEqual(AppTab.home.rawValue, "home")
        XCTAssertEqual(AppTab.records.rawValue, "records")
        XCTAssertEqual(AppTab.organize.rawValue, "organize")
        XCTAssertEqual(AppTab.deadlines.rawValue, "deadlines")
        XCTAssertEqual(AppTab.settings.rawValue, "settings")
    }
}
