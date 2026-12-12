import XCTest
@testable import ShijiCore

final class MotionTokensTests: XCTestCase {

    func testDurationsArePositive() {
        XCTAssertGreaterThan(MotionTokens.tabSwitchResponse, 0)
        XCTAssertGreaterThan(MotionTokens.bannerDuration, 0)
        XCTAssertGreaterThan(MotionTokens.bannerVisibleSeconds, 0)
    }

    func testTabSwitchFeelsQuickButVisible() {
        // 太快会显得生硬，太慢会拖沓：落在 0.2–0.5 秒之间
        XCTAssertGreaterThanOrEqual(MotionTokens.tabSwitchResponse, 0.2)
        XCTAssertLessThanOrEqual(MotionTokens.tabSwitchResponse, 0.5)
    }

    func testDampingIsUnderDampedButNotBouncy() {
        // 0.8–0.95：略有回弹但不夸张
        XCTAssertGreaterThan(MotionTokens.tabSwitchDamping, 0)
        XCTAssertLessThan(MotionTokens.tabSwitchDamping, 1)
        XCTAssertGreaterThanOrEqual(MotionTokens.tabSwitchDamping, 0.8)
        XCTAssertLessThanOrEqual(MotionTokens.tabSwitchDamping, 0.95)
    }

    func testBannerStaysLongEnoughToRead() {
        XCTAssertGreaterThanOrEqual(MotionTokens.bannerVisibleSeconds, 3)
        XCTAssertLessThanOrEqual(MotionTokens.bannerVisibleSeconds, 8)
    }

    func testIconScalesAreOrdered() {
        XCTAssertGreaterThan(MotionTokens.selectedIconScale, MotionTokens.unselectedIconScale)
        XCTAssertGreaterThan(MotionTokens.iconScaleDelta, 1)
        XCTAssertLessThan(MotionTokens.iconScaleDelta, 1.2, "缩放差过大会显得跳动")
    }
}
