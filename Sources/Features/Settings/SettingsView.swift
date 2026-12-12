import SwiftUI
import SwiftData
import UserNotifications
import UIKit
import UniformTypeIdentifiers
import ShijiCore

/// 数据与设置（PRD §5.5、§7）。
struct SettingsView: View {
    @Environment(\.modelContext) private var context

    @AppStorage(SettingsKey.defaultReminderIntervalDays) private var intervalDays = SettingsDefaults.defaultReminderIntervalDays
    @AppStorage(SettingsKey.remindOnOverdueDaily) private var remindOverdue = SettingsDefaults.remindOnOverdueDaily
    @AppStorage(SettingsKey.quietHoursEnabled) private var quietEnabled = SettingsDefaults.quietHoursEnabled
    @AppStorage(SettingsKey.quietStartHour) private var quietStart = SettingsDefaults.quietStartHour
    @AppStorage(SettingsKey.quietEndHour) private var quietEnd = SettingsDefaults.quietEndHour
    @AppStorage(SettingsKey.appearance) private var appearanceRaw = AppAppearance.system.rawValue
    @AppStorage(SettingsKey.autoSnapshotEnabled) private var autoSnapshot = SettingsDefaults.autoSnapshotEnabled
    @AppStorage(SettingsKey.snapshotKeepCount) private var snapshotKeep = SettingsDefaults.snapshotKeepCount

    @State private var status: UNAuthorizationStatus = .notDetermined
    @State private var pendingCount = 0
    @State private var alertMessage: String?
    @State private var exportedURL: URL?

    @State private var isImporterPresented = false
    @State private var pickedImportURL: URL?
    @State private var inspectedDocument: BackupDocument?
    @State private var isImportDialogPresented = false

    @State private var storageText = "—"

    var body: some View {
        NavigationStack {
            Form {
                notificationSection
                reminderSection
                dataSection
                appearanceSection
                aboutSection
            }
            .navigationTitle("设置")
            .task {
                await refresh()
                refreshStorage()
            }
            .onChange(of: intervalDays) { _, _ in reschedule() }
            .onChange(of: remindOverdue) { _, _ in reschedule() }
            .onChange(of: quietEnabled) { _, _ in reschedule() }
            .onChange(of: quietStart) { _, _ in reschedule() }
            .onChange(of: quietEnd) { _, _ in reschedule() }
            .fileImporter(
                isPresented: $isImporterPresented,
                allowedContentTypes: [.zip],
                allowsMultipleSelection: false
            ) { result in
                guard case .success(let urls) = result, let url = urls.first else { return }
                do {
                    let document = try BackupService.inspect(url: url)
                    inspectedDocument = document
                    pickedImportURL = url
                    isImportDialogPresented = true
                } catch {
                    alertMessage = (error as? LocalizedError)?.errorDescription ?? "无法读取这份备份"
                }
            }
            .confirmationDialog("恢复备份", isPresented: $isImportDialogPresented, titleVisibility: .visible) {
                Button("覆盖恢复（会删除现有数据）", role: .destructive) {
                    performImport(mode: .overwrite)
                }
                Button("合并（保留现有数据）") {
                    performImport(mode: .merge)
                }
                Button("取消", role: .cancel) {
                    pickedImportURL = nil
                    inspectedDocument = nil
                }
            } message: {
                if let document = inspectedDocument {
                    Text(importDialogMessage(for: document))
                } else {
                    Text("请确认后再继续。")
                }
            }
            .alert("提示", isPresented: isAlertPresented) {
                Button("好", role: .cancel) { alertMessage = nil }
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }

    // MARK: - 通知

    private var notificationSection: some View {
        Section("通知") {
            HStack {
                Text("通知权限")
                Spacer()
                Text(statusText)
                    .foregroundStyle(status == .denied ? Color.red : Color.secondary)
            }

            HStack {
                Text("已排期的提醒")
                Spacer()
                Text("\(pendingCount) 条").foregroundStyle(.secondary)
            }

            if status == .denied {
                Button("去系统设置开启") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            } else if status == .notDetermined {
                Button("申请通知权限") {
                    Task {
                        _ = await NotificationService.shared.requestAuthorization()
                        await refresh()
                    }
                }
            }
        }
    }

    // MARK: - 提醒设置

    private var reminderSection: some View {
        Section("提醒") {
            Stepper("无期限计划 \(intervalDays) 天后提醒", value: $intervalDays, in: 1...30)

            Toggle("逾期后每天提醒", isOn: $remindOverdue)

            Toggle("免打扰时段", isOn: $quietEnabled)

            if quietEnabled {
                Stepper("从 \(quietStart) 点", value: $quietStart, in: 0...23)
                Stepper("到 \(quietEnd) 点", value: $quietEnd, in: 0...23)
            }
        }
    }

    // MARK: - 数据

    private var dataSection: some View {
        Section("数据") {
            Button {
                exportBackup()
            } label: {
                Label("导出备份", systemImage: "square.and.arrow.up")
            }

            if let exportedURL {
                ShareLink(item: exportedURL) {
                    Label("分享刚导出的备份", systemImage: "doc.badge.arrow.up")
                }
            }

            Button {
                isImporterPresented = true
            } label: {
                Label("从备份恢复", systemImage: "square.and.arrow.down")
            }

            NavigationLink {
                SnapshotsView()
            } label: {
                Label("本地快照", systemImage: "clock.arrow.circlepath")
            }

            Toggle("自动快照", isOn: $autoSnapshot)
            Stepper("保留 \(snapshotKeep) 份", value: $snapshotKeep, in: 1...30)

            HStack {
                Text("存储概况")
                Spacer()
                Text(storageText).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - 外观

    private var appearanceSection: some View {
        Section("外观") {
            Picker("主题", selection: $appearanceRaw) {
                ForEach(AppAppearance.allCases, id: \.rawValue) { item in
                    Text(item.title).tag(item.rawValue)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var aboutSection: some View {
        Section("关于") {
            HStack {
                Text("版本")
                Spacer()
                Text(appVersion).foregroundStyle(.secondary)
            }
            HStack {
                Text("构建")
                Spacer()
                Text(BuildInfo.stamp)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Text("所有记录只保存在这台手机上，不需要账号。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - 动作

    private var appVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "—"
    }

    private var statusText: String {
        switch status {
        case .notDetermined: return "未申请"
        case .denied: return "已关闭"
        case .authorized: return "已开启"
        case .provisional: return "临时授权"
        case .ephemeral: return "临时授权"
        @unknown default: return "未知"
        }
    }

    private var isAlertPresented: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { presented in if !presented { alertMessage = nil } }
        )
    }

    private func refresh() async {
        status = await NotificationService.shared.authorizationStatus()
        pendingCount = await NotificationService.shared.pendingCount()
    }

    private func refreshStorage() {
        let entries = (try? context.fetch(FetchDescriptor<Entry>()))?.count ?? 0
        let plans = (try? context.fetch(FetchDescriptor<Plan>()))?.count ?? 0
        let images = ((try? context.fetch(FetchDescriptor<Entry>())) ?? []).reduce(0) { $0 + $1.imageFileNames.count }
        let bytes = directorySize(BackupService.documentsURL)
        let formatted = ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
        storageText = "\(entries) 条 · \(plans) 个计划 · \(images) 张图 · \(formatted)"
    }

    private func directorySize(_ url: URL) -> Int {
        let keys: [URLResourceKey] = [.fileSizeKey]
        guard let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: keys) else { return 0 }
        var total = 0
        for case let fileURL as URL in enumerator {
            let size = (try? fileURL.resourceValues(forKeys: Set(keys)).fileSize) ?? 0
            total += size
        }
        return total
    }

    private func exportBackup() {
        do {
            let url = try BackupService.export(context: context)
            exportedURL = url
            alertMessage = BackupDescription.exportLocationHint(fileName: url.lastPathComponent)
            refreshStorage()
        } catch {
            alertMessage = (error as? LocalizedError)?.errorDescription ?? "导出失败"
        }
    }

    private func performImport(mode: ImportMode) {
        guard let url = pickedImportURL else { return }
        do {
            let summary = try BackupService.importZip(at: url, context: context, mode: mode)
            pickedImportURL = nil
            inspectedDocument = nil
            alertMessage = summary
            refreshStorage()
            Task {
                await NotificationCoordinator.rescheduleAll(context: context)
                await refresh()
            }
        } catch {
            alertMessage = (error as? LocalizedError)?.errorDescription ?? "恢复失败"
        }
    }

    private func reschedule() {
        Task { await NotificationCoordinator.rescheduleAll(context: context) }
    }

    private var currentEntryCount: Int {
        (try? context.fetch(FetchDescriptor<Entry>()))?.count ?? 0
    }

    /// 恢复前的完整说明：这份备份是什么、会替换掉什么。
    private func importDialogMessage(for document: BackupDocument) -> String {
        let header = "导出时间：\(BackupDescription.exportTime(document))\n包含：\(BackupDescription.contents(document))"
        let risk = BackupDescription.overwriteWarning(
            currentEntries: currentEntryCount,
            incomingEntries: document.entries.count
        )
        return header + "\n\n" + risk
    }
}

/// 本地快照列表与回滚（PRD §7.4、AC-27）。
struct SnapshotsView: View {
    @Environment(\.modelContext) private var context

    @State private var snapshots: [URL] = []
    @State private var pendingRestore: URL?
    @State private var alertMessage: String?

    var body: some View {
        List {
            if snapshots.isEmpty {
                Text("还没有快照。App 会在数据变化后自动保留最近几份。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            ForEach(snapshots, id: \.self) { url in
                Button {
                    pendingRestore = url
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(url.lastPathComponent)
                                .font(.subheadline)
                            Text("点击恢复")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        Spacer()
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .navigationTitle("本地快照")
        .navigationBarTitleDisplayMode(.inline)
        .task { snapshots = SnapshotService.list() }
        .confirmationDialog("用这份快照覆盖当前数据？", isPresented: isRestorePresented, titleVisibility: .visible) {
            Button("覆盖恢复", role: .destructive) { restore() }
            Button("取消", role: .cancel) { pendingRestore = nil }
        } message: {
            Text(BackupDescription.snapshotWarning(currentEntries: currentEntryCount))
        }
        .alert("提示", isPresented: isAlertPresented) {
            Button("好", role: .cancel) { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
    }

    private var currentEntryCount: Int {
        (try? context.fetch(FetchDescriptor<Entry>()))?.count ?? 0
    }

    private var isRestorePresented: Binding<Bool> {
        Binding(
            get: { pendingRestore != nil },
            set: { presented in if !presented { pendingRestore = nil } }
        )
    }

    private var isAlertPresented: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { presented in if !presented { alertMessage = nil } }
        )
    }

    private func restore() {
        guard let url = pendingRestore else { return }
        do {
            let summary = try SnapshotService.restore(url: url, context: context)
            alertMessage = summary
            pendingRestore = nil
            snapshots = SnapshotService.list()
            Task { await NotificationCoordinator.rescheduleAll(context: context) }
        } catch {
            alertMessage = (error as? LocalizedError)?.errorDescription ?? "恢复失败"
            pendingRestore = nil
        }
    }
}

#Preview {
    SettingsView()
}
