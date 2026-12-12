import XCTest
@testable import ShijiCore

final class BackupDescriptionTests: XCTestCase {

    private func document(entries: Int, plans: Int, summaries: Int, tags: Int) -> BackupDocument {
        BackupDocument(
            exportedAt: Date(timeIntervalSince1970: 1_766_000_000),
            appVersion: "1.0.0",
            entries: (0..<entries).map { index in
                BackupEntry(
                    id: UUID(),
                    title: "记录\(index)",
                    content: "内容",
                    imageFileNames: [],
                    tagIDs: [],
                    isImportant: false,
                    isArchived: false,
                    createdAt: Date(timeIntervalSince1970: 1_766_000_000),
                    updatedAt: Date(timeIntervalSince1970: 1_766_000_000)
                )
            },
            tags: (0..<tags).map { index in
                BackupTag(id: UUID(), name: "标签\(index)", colorHex: "FFFFFF", createdAt: Date(timeIntervalSince1970: 1_766_000_000))
            },
            plans: (0..<plans).map { index in
                BackupPlan(
                    id: UUID(),
                    title: "计划\(index)",
                    note: "",
                    dueDate: nil,
                    hasDueTime: false,
                    remindAt: nil,
                    status: "pending",
                    isImportant: false,
                    sourceEntryID: nil,
                    createdAt: Date(timeIntervalSince1970: 1_766_000_000),
                    completedAt: nil
                )
            },
            summaries: (0..<summaries).map { index in
                BackupSummary(
                    id: UUID(),
                    title: "摘要\(index)",
                    body: "",
                    entryIDs: [],
                    isPinned: false,
                    createdAt: Date(timeIntervalSince1970: 1_766_000_000),
                    updatedAt: Date(timeIntervalSince1970: 1_766_000_000)
                )
            }
        )
    }

    func testContentsListsAllCounts() {
        let text = BackupDescription.contents(document(entries: 3, plans: 2, summaries: 1, tags: 4))
        XCTAssertTrue(text.contains("3 条记录"))
        XCTAssertTrue(text.contains("2 个计划"))
        XCTAssertTrue(text.contains("1 条摘要"))
        XCTAssertTrue(text.contains("4 个标签"))
    }

    func testExportTimeFormat() {
        let text = BackupDescription.exportTime(document(entries: 0, plans: 0, summaries: 0, tags: 0))
        XCTAssertTrue(text.contains("年"))
        XCTAssertTrue(text.contains("月"))
        XCTAssertTrue(text.contains("日"))
    }

    func testOverwriteWarningMentionsBothSides() {
        let text = BackupDescription.overwriteWarning(currentEntries: 12, incomingEntries: 5)
        XCTAssertTrue(text.contains("5 条记录"))
        XCTAssertTrue(text.contains("12 条记录"))
        XCTAssertTrue(text.contains("无法撤销"))
        XCTAssertTrue(text.contains("建议先导出"))
    }

    func testMergeHintSaysNothingIsDeleted() {
        let text = BackupDescription.mergeHint(incomingEntries: 7)
        XCTAssertTrue(text.contains("7 条记录"))
        XCTAssertTrue(text.contains("不会删除"))
    }

    func testSnapshotWarningMentionsCurrentCount() {
        let text = BackupDescription.snapshotWarning(currentEntries: 9)
        XCTAssertTrue(text.contains("9"))
        XCTAssertTrue(text.contains("无法撤销"))
    }

    func testExportLocationHintMentionsFileName() {
        let text = BackupDescription.exportLocationHint(fileName: "拾记备份_20261212_2200.zip")
        XCTAssertTrue(text.contains("拾记备份_20261212_2200.zip"))
        XCTAssertTrue(text.contains("请勿"))
    }
}
