import Foundation
import SwiftData
import ShijiCore

enum ImportMode {
    case overwrite
    case merge
}

/// 备份的导出与导入（PRD §7.3、§7.5）。
enum BackupService {

    static var documentsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static var exportsURL: URL {
        documentsURL.appendingPathComponent("Exports", isDirectory: true)
    }

    static var snapshotsURL: URL {
        documentsURL.appendingPathComponent("Snapshots", isDirectory: true)
    }

    static func ensureDirectory(_ url: URL) {
        guard !FileManager.default.fileExists(atPath: url.path) else { return }
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    // MARK: - 组装

    static func buildDocument(context: ModelContext, now: Date = .now) -> BackupDocument {
        let entries = (try? context.fetch(FetchDescriptor<Entry>())) ?? []
        let tags = (try? context.fetch(FetchDescriptor<Tag>())) ?? []
        let plans = (try? context.fetch(FetchDescriptor<Plan>())) ?? []
        let summaries = (try? context.fetch(FetchDescriptor<Summary>())) ?? []

        return BackupDocument(
            exportedAt: now,
            appVersion: "1.0.0",
            entries: entries.map { entry in
                BackupEntry(
                    id: entry.id,
                    title: entry.title,
                    content: entry.content,
                    imageFileNames: entry.imageFileNames,
                    tagIDs: entry.tagIDs,
                    isImportant: entry.isImportant,
                    isArchived: entry.isArchived,
                    createdAt: entry.createdAt,
                    updatedAt: entry.updatedAt
                )
            },
            tags: tags.map {
                BackupTag(id: $0.id, name: $0.name, colorHex: $0.colorHex, createdAt: $0.createdAt)
            },
            plans: plans.map { plan in
                BackupPlan(
                    id: plan.id,
                    title: plan.title,
                    note: plan.note,
                    dueDate: plan.dueDate,
                    hasDueTime: plan.hasDueTime,
                    remindAt: plan.remindAt,
                    status: plan.statusRaw,
                    isImportant: plan.isImportant,
                    sourceEntryID: plan.sourceEntryID,
                    createdAt: plan.createdAt,
                    completedAt: plan.completedAt
                )
            },
            summaries: summaries.map { summary in
                BackupSummary(
                    id: summary.id,
                    title: summary.title,
                    body: summary.body,
                    entryIDs: summary.entryIDs,
                    isPinned: summary.isPinned,
                    createdAt: summary.createdAt,
                    updatedAt: summary.updatedAt
                )
            },
            settings: currentSettings()
        )
    }

    /// 生成 zip 数据（manifest + data.json + images/）。
    static func buildArchive(context: ModelContext, now: Date = .now) throws -> Data {
        let document = buildDocument(context: context, now: now)
        let data = try BackupCodec.encode(document)

        let manifest: [String: Any] = [
            "formatVersion": document.formatVersion,
            "exportedAt": ISO8601DateFormatter().string(from: document.exportedAt),
            "appVersion": document.appVersion,
            "counts": [
                "entries": document.entries.count,
                "tags": document.tags.count,
                "plans": document.plans.count,
                "summaries": document.summaries.count
            ]
        ]
        let manifestData = (try? JSONSerialization.data(
            withJSONObject: manifest,
            options: [.prettyPrinted, .sortedKeys]
        )) ?? Data("{}".utf8)

        var zipEntries: [ZipEntry] = [
            ZipEntry(name: "manifest.json", data: manifestData),
            ZipEntry(name: "data.json", data: data)
        ]

        var seen = Set<String>()
        for entry in document.entries {
            for name in entry.imageFileNames where !seen.contains(name) {
                seen.insert(name)
                let url = ImageStore.directoryURL.appendingPathComponent(name)
                if let imageData = try? Data(contentsOf: url) {
                    zipEntries.append(ZipEntry(name: "images/\(name)", data: imageData))
                }
            }
        }

        return ZipWriter.archive(zipEntries)
    }

    // MARK: - 导出

    @discardableResult
    static func export(context: ModelContext, now: Date = .now) throws -> URL {
        ensureDirectory(exportsURL)
        let archive = try buildArchive(context: context, now: now)

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmm"
        formatter.locale = Locale(identifier: "zh_CN")
        let name = "拾记备份_\(formatter.string(from: now)).zip"

        let url = exportsURL.appendingPathComponent(name)
        try archive.write(to: url, options: .atomic)

        let markdown = MarkdownExporter.render(buildDocument(context: context, now: now))
        let mdURL = exportsURL.appendingPathComponent(name.replacingOccurrences(of: ".zip", with: ".md"))
        try? Data(markdown.utf8).write(to: mdURL, options: .atomic)

        return url
    }

    // MARK: - 导入

    /// 只读取并解析备份文件，不写入任何数据。
    /// 用于在用户确认覆盖之前，先展示「这份备份里有什么」。
    static func inspect(url: URL) throws -> BackupDocument {
        let needsScope = url.startAccessingSecurityScopedResource()
        defer { if needsScope { url.stopAccessingSecurityScopedResource() } }

        let data = try Data(contentsOf: url)
        let entries = try ZipReader.read(data)
        guard let dataEntry = entries.first(where: { $0.name == "data.json" }) else {
            throw BackupError.corrupted
        }
        return try BackupCodec.decode(dataEntry.data)
    }

    /// 从 zip 恢复数据，返回给用户看的摘要文字。
    static func importZip(at url: URL, context: ModelContext, mode: ImportMode) throws -> String {
        let needsScope = url.startAccessingSecurityScopedResource()
        defer { if needsScope { url.stopAccessingSecurityScopedResource() } }

        let archive = try Data(contentsOf: url)
        let entries = try ZipReader.read(archive)

        guard let dataEntry = entries.first(where: { $0.name == "data.json" }) else {
            throw BackupError.corrupted
        }
        let document = try BackupCodec.decode(dataEntry.data)

        // 先落盘图片，保证记录引用的文件存在
        ImageStore.ensureDirectory()
        for entry in entries where entry.name.hasPrefix("images/") {
            let fileName = String(entry.name.dropFirst("images/".count))
            guard !fileName.isEmpty else { continue }
            let target = ImageStore.directoryURL.appendingPathComponent(fileName)
            try? entry.data.write(to: target, options: .atomic)
        }

        if mode == .overwrite {
            for model in (try? context.fetch(FetchDescriptor<Entry>())) ?? [] { context.delete(model) }
            for model in (try? context.fetch(FetchDescriptor<Tag>())) ?? [] { context.delete(model) }
            for model in (try? context.fetch(FetchDescriptor<Plan>())) ?? [] { context.delete(model) }
            for model in (try? context.fetch(FetchDescriptor<Summary>())) ?? [] { context.delete(model) }
            try? context.save()
        }

        let existingEntryIDs = Set(((try? context.fetch(FetchDescriptor<Entry>())) ?? []).map(\.id))
        let existingTagIDs = Set(((try? context.fetch(FetchDescriptor<Tag>())) ?? []).map(\.id))
        let existingPlanIDs = Set(((try? context.fetch(FetchDescriptor<Plan>())) ?? []).map(\.id))
        let existingSummaryIDs = Set(((try? context.fetch(FetchDescriptor<Summary>())) ?? []).map(\.id))

        var insertedEntries = 0
        for backup in document.entries where !existingEntryIDs.contains(backup.id) {
            context.insert(Entry(
                id: backup.id,
                title: backup.title,
                content: backup.content,
                imageFileNames: backup.imageFileNames,
                tagIDs: backup.tagIDs,
                isImportant: backup.isImportant,
                isArchived: backup.isArchived,
                createdAt: backup.createdAt,
                updatedAt: backup.updatedAt
            ))
            insertedEntries += 1
        }

        for backup in document.tags where !existingTagIDs.contains(backup.id) {
            context.insert(Tag(id: backup.id, name: backup.name, colorHex: backup.colorHex, createdAt: backup.createdAt))
        }

        var insertedPlans = 0
        for backup in document.plans where !existingPlanIDs.contains(backup.id) {
            context.insert(Plan(
                id: backup.id,
                title: backup.title,
                note: backup.note,
                dueDate: backup.dueDate,
                hasDueTime: backup.hasDueTime,
                remindAt: backup.remindAt,
                status: PlanStatus(rawValue: backup.status) ?? .pending,
                isImportant: backup.isImportant,
                sourceEntryID: backup.sourceEntryID,
                createdAt: backup.createdAt,
                completedAt: backup.completedAt
            ))
            insertedPlans += 1
        }

        for backup in document.summaries where !existingSummaryIDs.contains(backup.id) {
            context.insert(Summary(
                id: backup.id,
                title: backup.title,
                body: backup.body,
                entryIDs: backup.entryIDs,
                isPinned: backup.isPinned,
                createdAt: backup.createdAt,
                updatedAt: backup.updatedAt
            ))
        }

        try context.save()
        return "已恢复 \(insertedEntries) 条记录、\(insertedPlans) 个计划。"
    }

    // MARK: - 设置快照

    static func currentSettings() -> BackupSettings {
        let defaults = UserDefaults.standard
        return BackupSettings(
            defaultReminderIntervalDays: defaults.object(forKey: SettingsKey.defaultReminderIntervalDays) as? Int
                ?? SettingsDefaults.defaultReminderIntervalDays,
            remindOnOverdueDaily: defaults.object(forKey: SettingsKey.remindOnOverdueDaily) as? Bool
                ?? SettingsDefaults.remindOnOverdueDaily,
            quietHoursEnabled: defaults.object(forKey: SettingsKey.quietHoursEnabled) as? Bool
                ?? SettingsDefaults.quietHoursEnabled,
            quietStartHour: defaults.object(forKey: SettingsKey.quietStartHour) as? Int
                ?? SettingsDefaults.quietStartHour,
            quietEndHour: defaults.object(forKey: SettingsKey.quietEndHour) as? Int
                ?? SettingsDefaults.quietEndHour,
            appearance: defaults.string(forKey: SettingsKey.appearance) ?? AppAppearance.system.rawValue,
            autoSnapshotEnabled: defaults.object(forKey: SettingsKey.autoSnapshotEnabled) as? Bool
                ?? SettingsDefaults.autoSnapshotEnabled,
            snapshotKeepCount: defaults.object(forKey: SettingsKey.snapshotKeepCount) as? Int
                ?? SettingsDefaults.snapshotKeepCount
        )
    }
}

/// 本地自动快照（PRD §7.4）。
enum SnapshotService {
    static func capture(context: ModelContext, now: Date = .now) {
        let defaults = UserDefaults.standard
        let enabled = defaults.object(forKey: SettingsKey.autoSnapshotEnabled) as? Bool
            ?? SettingsDefaults.autoSnapshotEnabled
        guard enabled else { return }

        do {
            let archive = try BackupService.buildArchive(context: context, now: now)
            BackupService.ensureDirectory(BackupService.snapshotsURL)
            try archive.write(to: url(for: now), options: .atomic)
            prune()
        } catch {
            // 快照失败不影响主流程
        }
    }

    static func list() -> [URL] {
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: BackupService.snapshotsURL,
            includingPropertiesForKeys: nil
        )) ?? []
        return urls
            .filter { $0.pathExtension == "zip" }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
    }

    static func restore(url: URL, context: ModelContext) throws -> String {
        try BackupService.importZip(at: url, context: context, mode: .overwrite)
    }

    static func prune() {
        let keep = UserDefaults.standard.object(forKey: SettingsKey.snapshotKeepCount) as? Int
            ?? SettingsDefaults.snapshotKeepCount
        let urls = list()
        guard urls.count > keep else { return }
        for url in urls.dropFirst(keep) {
            try? FileManager.default.removeItem(at: url)
        }
    }

    private static func url(for date: Date) -> URL {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return BackupService.snapshotsURL.appendingPathComponent("snapshot_\(formatter.string(from: date)).zip")
    }
}
