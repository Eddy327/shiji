import XCTest
@testable import ShijiCore

final class ZipReaderTests: XCTestCase {

    func testRoundTripWithSingleEntry() throws {
        let payload = Data("hello 备份".utf8)
        let archive = ZipWriter.archive([ZipEntry(name: "data.json", data: payload)])

        let entries = try ZipReader.read(archive)
        XCTAssertEqual(entries.count, 1)
        XCTAssertEqual(entries[0].name, "data.json")
        XCTAssertEqual(entries[0].data, payload)
    }

    func testRoundTripWithMultipleEntries() throws {
        let archive = ZipWriter.archive([
            ZipEntry(name: "manifest.json", data: Data("{}".utf8)),
            ZipEntry(name: "data.json", data: Data("{\"a\":1}".utf8)),
            ZipEntry(name: "images/a.jpg", data: Data([0xFF, 0xD8, 0xFF]))
        ])

        let entries = try ZipReader.read(archive)
        XCTAssertEqual(entries.map(\.name), ["manifest.json", "data.json", "images/a.jpg"])
        XCTAssertEqual(entries[2].data, Data([0xFF, 0xD8, 0xFF]))
    }

    func testEmptyDataThrows() {
        XCTAssertThrowsError(try ZipReader.read(Data()))
    }

    func testGarbageThrows() {
        XCTAssertThrowsError(try ZipReader.read(Data("not a zip".utf8)))
    }

    func testCorruptedPayloadIsDetected() {
        var archive = ZipWriter.archive([ZipEntry(name: "a.txt", data: Data("abc".utf8))])
        // 破坏数据区最后一个字节，CRC 应该对不上
        let lastDataIndex = 30 + "a.txt".utf8.count + 2
        archive[lastDataIndex] = 0xFF
        XCTAssertThrowsError(try ZipReader.read(archive))
    }
}
