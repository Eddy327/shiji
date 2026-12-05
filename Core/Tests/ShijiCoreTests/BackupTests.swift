import XCTest
@testable import ShijiCore

final class ZipWriterTests: XCTestCase {

    private func u16(_ data: Data, _ offset: Int) -> UInt16 {
        UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
    }

    private func u32(_ data: Data, _ offset: Int) -> UInt32 {
        UInt32(data[offset])
            | (UInt32(data[offset + 1]) << 8)
            | (UInt32(data[offset + 2]) << 16)
            | (UInt32(data[offset + 3]) << 24)
    }

    func testCrc32KnownVector() {
        // 标准测试向量："123456789" -> 0xCBF43926
        let data = Data("123456789".utf8)
        XCTAssertEqual(ZipWriter.crc32(data), 0xCBF4_3926)
    }

    func testCrc32Empty() {
        XCTAssertEqual(ZipWriter.crc32(Data()), 0)
    }

    func testArchiveStartsWithLocalHeader() {
        let archive = ZipWriter.archive([ZipEntry(name: "a.txt", data: Data("hi".utf8))])
        XCTAssertEqual(u32(archive, 0), 0x0403_4B50)
    }

    func testArchiveEndsWithEndOfCentralDirectory() {
        let archive = ZipWriter.archive([ZipEntry(name: "a.txt", data: Data("hi".utf8))])
        let eocdOffset = archive.count - 22
        XCTAssertEqual(u32(archive, eocdOffset), 0x0605_4B50)
        XCTAssertEqual(u16(archive, eocdOffset + 10), 1, "条目数应为 1")
    }

    func testEmptyArchiveHasZeroEntries() {
        let archive = ZipWriter.archive([])
        XCTAssertEqual(archive.count, 22)
        XCTAssertEqual(u16(archive, 10), 0)
    }

    func testEntryNamesAreStored() {
        let archive = ZipWriter.archive([
            ZipEntry(name: "data.json", data: Data("{}".utf8)),
            ZipEntry(name: "images/a.jpg", data: Data([0xFF, 0xD8]))
        ])
        let text = String(decoding: archive, as: UTF8.self)
        XCTAssertTrue(text.contains("data.json"))
        XCTAssertTrue(text.contains("images/a.jpg"))
        XCTAssertEqual(u16(archive, archive.count - 12), 2, "中央目录条目数应为 2")
    }

    func testArchiveIsDeterministic() {
        let entries = [ZipEntry(name: "x.txt", data: Data("abc".utf8))]
        XCTAssertEqual(ZipWriter.archive(entries), ZipWriter.archive(entries))
    }

    func testStoredDataIsPresentVerbatim() {
        let payload = Data("备份内容测试".utf8)
        let archive = ZipWriter.archive([ZipEntry(name: "n.txt", data: payload)])
        // 存储模式下数据区紧跟在文件名之后
        let nameLength = "n.txt".utf8.count
        let dataStart = 30 + nameLength
        XCTAssertEqual(archive.subdata(in: dataStart..<(dataStart + payload.count)), payload)
    }
}

final class BackupDocumentTests: XCTestCase {

    private let stamp = Date(timeIntervalSince1970: 1_700_000_000)

    private func sample() -> BackupDocument {
        BackupDocument(
            exportedAt: stamp,
            appVersion: "1.0.0",
            entries: [
                BackupEntry(
                    id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
                    title: "买菜",
                    content: "买牛奶和鸡蛋",
                    imageFileNames: ["a.jpg"],
                    tagIDs: [],
                    isImportant: true,
                    isArchived: false,
                    createdAt: stamp,
                    updatedAt: stamp
                )
            ],
            tags: [
                BackupTag(
                    id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
                    name: "生活",
                    colorHex: "27AE60",
                    createdAt: stamp
                )
            ],
            plans: [
                BackupPlan(
                    id: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!,
                    title: "交房租",
                    note: "",
                    dueDate: stamp,
                    hasDueTime: false,
                    remindAt: nil,
                    status: "pending",
                    isImportant: false,
                    sourceEntryID: nil,
                    createdAt: stamp,
                    completedAt: nil
                )
            ],
            summaries: [
                BackupSummary(
                    id: UUID(uuidString: "44444444-4444-4444-4444-444444444444")!,
                    title: "本周要点",
                    body: "内容",
                    entryIDs: [],
                    isPinned: true,
                    createdAt: stamp,
                    updatedAt: stamp
                )
            ],
            settings: BackupSettings(
                defaultReminderIntervalDays: 3,
                remindOnOverdueDaily: true,
                quietHoursEnabled: true,
                quietStartHour: 22,
                quietEndHour: 8,
                appearance: "system",
                autoSnapshotEnabled: true,
                snapshotKeepCount: 7
            )
        )
    }

    func testRoundTripPreservesEverything() throws {
        let original = sample()
        let data = try BackupCodec.encode(original)
        let decoded = try BackupCodec.decode(data)
        XCTAssertEqual(decoded, original)
    }

    func testDecodingRejectsWrongVersion() throws {
        var document = sample()
        document.formatVersion = 99
        let data = try BackupCodec.encode(document)
        XCTAssertThrowsError(try BackupCodec.decode(data)) { error in
            XCTAssertEqual(error as? BackupError, .unsupportedVersion(99))
        }
    }

    func testDecodingRejectsCorruptedData() {
        XCTAssertThrowsError(try BackupCodec.decode(Data("not json".utf8))) { error in
            XCTAssertEqual(error as? BackupError, .corrupted)
        }
    }

    func testMarkdownContainsContent() {
        let markdown = MarkdownExporter.render(sample())
        XCTAssertTrue(markdown.contains("# 拾记备份"))
        XCTAssertTrue(markdown.contains("买菜"))
        XCTAssertTrue(markdown.contains("买牛奶和鸡蛋"))
        XCTAssertTrue(markdown.contains("交房租"))
        XCTAssertTrue(markdown.contains("本周要点"))
        XCTAssertTrue(markdown.contains("生活"))
    }

    func testMarkdownHandlesEmptyTitle() {
        var document = sample()
        document.entries[0].title = ""
        XCTAssertTrue(MarkdownExporter.render(document).contains("（无标题）"))
    }
}
