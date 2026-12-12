import XCTest
@testable import ShijiCore

final class TabSwipeResolverTests: XCTestCase {

    private func target(_ current: AppTab, dx: Double, dy: Double = 0) -> AppTab? {
        TabSwipeResolver.target(from: current, deltaX: dx, deltaY: dy)
    }

    // MARK: - 基本方向

    func testSwipeLeftGoesToNextTab() {
        XCTAssertEqual(target(.home, dx: -120), .records)
        XCTAssertEqual(target(.records, dx: -120), .organize)
        XCTAssertEqual(target(.organize, dx: -120), .deadlines)
        XCTAssertEqual(target(.deadlines, dx: -120), .settings)
    }

    func testSwipeRightGoesToPreviousTab() {
        XCTAssertEqual(target(.settings, dx: 120), .deadlines)
        XCTAssertEqual(target(.deadlines, dx: 120), .organize)
        XCTAssertEqual(target(.organize, dx: 120), .records)
        XCTAssertEqual(target(.records, dx: 120), .home)
    }

    // MARK: - 边界

    func testSwipeLeftAtLastTabDoesNothing() {
        XCTAssertNil(target(.settings, dx: -200))
    }

    func testSwipeRightAtFirstTabDoesNothing() {
        XCTAssertNil(target(.home, dx: 200))
    }

    // MARK: - 位移不足

    func testShortSwipeDoesNothing() {
        XCTAssertNil(target(.home, dx: -79))
        XCTAssertNil(target(.home, dx: 79))
    }

    func testExactMinimumDistanceWorks() {
        XCTAssertEqual(target(.home, dx: -TabSwipeResolver.minimumDistance), .records)
    }

    // MARK: - 方向判定

    func testVerticalDragDoesNotSwitch() {
        XCTAssertNil(target(.home, dx: 100, dy: 200))
        XCTAssertNil(target(.home, dx: -100, dy: 200))
    }

    func testDiagonalSwipeSwitchesWhenClearlyHorizontal() {
        XCTAssertEqual(target(.home, dx: -150, dy: 60), .records)
    }

    func testEqualDiagonalIsRejected() {
        XCTAssertNil(target(.home, dx: 100, dy: 100))
    }

    // MARK: - 按方向判定

    func testMovingLeftAdvances() {
        XCTAssertEqual(TabSwipeResolver.target(from: .home, moving: .left), .records)
        XCTAssertEqual(TabSwipeResolver.target(from: .deadlines, moving: .left), .settings)
    }

    func testMovingRightGoesBack() {
        XCTAssertEqual(TabSwipeResolver.target(from: .settings, moving: .right), .deadlines)
        XCTAssertEqual(TabSwipeResolver.target(from: .records, moving: .right), .home)
    }

    func testMovingBeyondEdgesReturnsNil() {
        XCTAssertNil(TabSwipeResolver.target(from: .settings, moving: .left))
        XCTAssertNil(TabSwipeResolver.target(from: .home, moving: .right))
    }

    func testEveryDirectionPairIsConsistent() {
        let order = AppTab.displayOrder
        for index in 0..<(order.count - 1) {
            XCTAssertEqual(TabSwipeResolver.target(from: order[index], moving: .left), order[index + 1])
            XCTAssertEqual(TabSwipeResolver.target(from: order[index + 1], moving: .right), order[index])
        }
    }

    // MARK: - 顺序

    func testAllAdjacentPairsAreReachable() {
        let order = AppTab.displayOrder
        for index in 0..<(order.count - 1) {
            XCTAssertEqual(target(order[index], dx: -150), order[index + 1], "左滑应到下一个")
            XCTAssertEqual(target(order[index + 1], dx: 150), order[index], "右滑应回上一个")
        }
    }
}
