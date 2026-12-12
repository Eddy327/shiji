import XCTest
@testable import ShijiCore

final class ImageSourcePolicyTests: XCTestCase {

    func testRemainingSlotsCountsDown() {
        XCTAssertEqual(ImageSourcePolicy.remainingSlots(current: 0), 9)
        XCTAssertEqual(ImageSourcePolicy.remainingSlots(current: 8), 1)
        XCTAssertEqual(ImageSourcePolicy.remainingSlots(current: 9), 0)
    }

    func testRemainingSlotsNeverNegative() {
        XCTAssertEqual(ImageSourcePolicy.remainingSlots(current: 20), 0)
        XCTAssertEqual(ImageSourcePolicy.remainingSlots(current: -3), 9)
    }

    func testCanPickUntilLimit() {
        XCTAssertTrue(ImageSourcePolicy.canPickFromLibrary(current: 0))
        XCTAssertTrue(ImageSourcePolicy.canPickFromLibrary(current: 8))
        XCTAssertFalse(ImageSourcePolicy.canPickFromLibrary(current: 9))
        XCTAssertFalse(ImageSourcePolicy.canPickFromLibrary(current: 10))
    }

    func testCanTakePhotoNeedsCameraAndSpace() {
        XCTAssertTrue(ImageSourcePolicy.canTakePhoto(current: 0, cameraAvailable: true))
        XCTAssertFalse(ImageSourcePolicy.canTakePhoto(current: 0, cameraAvailable: false))
        XCTAssertFalse(ImageSourcePolicy.canTakePhoto(current: 9, cameraAvailable: true))
    }

    func testSelectionLimitIsAlwaysPositive() {
        XCTAssertEqual(ImageSourcePolicy.selectionLimit(current: 0), 9)
        XCTAssertEqual(ImageSourcePolicy.selectionLimit(current: 9), 1)
        XCTAssertGreaterThanOrEqual(ImageSourcePolicy.selectionLimit(current: 99), 1)
    }
}
