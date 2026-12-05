import Foundation

// MARK: - 备份数据结构

public struct BackupEntry: Codable, Equatable, Sendable {
    public var id: UUID
    public var title: String
    public var content: String
    public var imageFileNames: [String]
    public var tagIDs: [UUID]
    public var isImportant: Bool
    public var isArchived: Bool
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID,
        title: String,
        content: String,
        imageFileNames: [String],
        tagIDs: [UUID],
        isImportant: Bool,
        isArchived: Bool,
        createdAt: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.imageFileNames = imageFileNames
        self.tagIDs = tagIDs
        self.isImportant = isImportant
        self.isArchived = isArchived
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct BackupTag: Codable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var colorHex: String
    public var createdAt: Date

    public init(id: UUID, name: String, colorHex: String, createdAt: Date) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.createdAt = createdAt
    }
}

public struct BackupPlan: Codable, Equatable, Sendable {
    public var id: UUID
    public var title: String
    public var note: String
    public var dueDate: Date?
    public var hasDueTime: Bool
    public var remindAt: Date?
    public var status: String
    public var isImportant: Bool
    public var sourceEntryID: UUID?
    public var createdAt: Date
    public var completedAt: Date?

    public init(
        id: UUID,
        title: String,
        note: String,
        dueDate: Date?,
        hasDueTime: Bool,
        remindAt: Date?,
        status: String,
        isImportant: Bool,
        sourceEntryID: UUID?,
        createdAt: Date,
        completedAt: Date?
    ) {
        self.id = id
        self.title = title
        self.note = note
        self.dueDate = dueDate
        self.hasDueTime = hasDueTime
        self.remindAt = remindAt
        self.status = status
        self.isImportant = isImportant
        self.sourceEntryID = sourceEntryID
        self.createdAt = createdAt
        self.completedAt = completedAt
    }
}

public struct BackupSummary: Codable, Equatable, Sendable {
    public var id: UUID
    public var title: String
    public var body: String
    public var entryIDs: [UUID]
    public var isPinned: Bool
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID,
        title: String,
        body: String,
        entryIDs: [UUID],
        isPinned: Bool,
        createdAt: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.entryIDs = entryIDs
        self.isPinned = isPinned
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct BackupSettings: Codable, Equatable, Sendable {
    public var defaultReminderIntervalDays: Int
    public var remindOnOverdueDaily: Bool
    public var quietHoursEnabled: Bool
    public var quietStartHour: Int
    public var quietEndHour: Int
    public var appearance: String
    public var autoSnapshotEnabled: Bool
    public var snapshotKeepCount: Int

    public init(
        defaultReminderIntervalDays: Int,
        remindOnOverdueDaily: Bool,
        quietHoursEnabled: Bool,
        quietStartHour: Int,
        quietEndHour: Int,
        appearance: String,
        autoSnapshotEnabled: Bool,
        snapshotKeepCount: Int
    ) {
        self.defaultReminderIntervalDays = defaultReminderIntervalDays
        self.remindOnOverdueDaily = remindOnOverdueDaily
        self.quietHoursEnabled = quietHoursEnabled
        self.quietStartHour = quietStartHour
        self.quietEndHour = quietEndHour
        self.appearance = appearance
        self.autoSnapshotEnabled = autoSnapshotEnabled
        self.snapshotKeepCount = snapshotKeepCount
    }
}

/// 备份文件的完整内容（PRD §7.3：manifest + data + images）。
public struct BackupDocument: Codable, Equatable, Sendable {
    public var formatVersion: Int
    public var exportedAt: Date
    public var appVersion: String
    public var entries: [BackupEntry]
    public var tags: [BackupTag]
    public var plans: [BackupPlan]
    public var summaries: [BackupSummary]
    public var settings: BackupSettings?

    public init(
        formatVersion: Int = BackupCodec.currentVersion,
        exportedAt: Date,
        appVersion: String,
        entries: [BackupEntry] = [],
        tags: [BackupTag] = [],
        plans: [BackupPlan] = [],
        summaries: [BackupSummary] = [],
        settings: BackupSettings? = nil
    ) {
        self.formatVersion = formatVersion
        self.exportedAt = exportedAt
        self.appVersion = appVersion
        self.entries = entries
        self.tags = tags
        self.plans = plans
        self.summaries = summaries
        self.settings = settings
    }
}

// MARK: - 编解码

public enum BackupError: Error, Equatable {
    case unsupportedVersion(Int)
    case corrupted
}

extension BackupError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .unsupportedVersion(let version):
            return "备份文件版本 \(version) 不受支持"
        case .corrupted:
            return "备份文件已损坏或不完整"
        }
    }
}

public enum BackupCodec {
    public static let currentVersion = 1

    public static func encode(_ document: BackupDocument) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(document)
    }

    public static func decode(_ data: Data) throws -> BackupDocument {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let document: BackupDocument
        do {
            document = try decoder.decode(BackupDocument.self, from: data)
        } catch {
            throw BackupError.corrupted
        }

        guard document.formatVersion == currentVersion else {
            throw BackupError.unsupportedVersion(document.formatVersion)
        }
        return document
    }
}

// MARK: - 人类可读导出

/// 导出成 Markdown，方便长期存档和肉眼查看（PRD §7.3）。
public enum MarkdownExporter {
    public static func render(_ document: BackupDocument) -> String {
        var lines: [String] = []
        lines.append("# 拾记备份")
        lines.append("")
        lines.append("- 导出时间：\(document.exportedAt.formatted(.iso8601))")
        lines.append("- 记录：\(document.entries.count) 条")
        lines.append("- 计划：\(document.plans.count) 条")
        lines.append("- 摘要：\(document.summaries.count) 条")
        lines.append("- 标签：\(document.tags.count) 个")
        lines.append("")

        if !document.tags.isEmpty {
            lines.append("## 标签")
            lines.append("")
            for tag in document.tags {
                lines.append("- \(tag.name)")
            }
            lines.append("")
        }

        if !document.entries.isEmpty {
            lines.append("## 记录")
            lines.append("")
            for entry in document.entries {
                let title = entry.title.isEmpty ? "（无标题）" : entry.title
                lines.append("### \(title)")
                lines.append("")
                lines.append(entry.content)
                lines.append("")
            }
        }

        if !document.plans.isEmpty {
            lines.append("## 计划")
            lines.append("")
            for plan in document.plans {
                let status = plan.status == "completed" ? "✅" : "⬜️"
                let due = plan.dueDate.map { "（\($0.formatted(.iso8601.year().month().day()))）" } ?? ""
                lines.append("- \(status) \(plan.title)\(due)")
            }
            lines.append("")
        }

        if !document.summaries.isEmpty {
            lines.append("## 摘要")
            lines.append("")
            for summary in document.summaries {
                lines.append("### \(summary.title)")
                lines.append("")
                if !summary.body.isEmpty {
                    lines.append(summary.body)
                    lines.append("")
                }
            }
        }

        return lines.joined(separator: "\n")
    }
}
