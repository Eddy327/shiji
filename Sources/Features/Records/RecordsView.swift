import SwiftUI
import SwiftData
import ShijiCore

/// 记录列表（PRD §5.1、§5.2）。
///
/// 支持：浏览、搜索、新建、编辑、删除、归档、标重要、转成计划。
struct RecordsView: View {
    @Environment(\.modelContext) private var context

    @Query(sort: \Entry.createdAt, order: .reverse)
    private var allEntries: [Entry]

    @Query(sort: \Tag.createdAt)
    private var allTags: [Tag]

    @State private var searchText = ""
    @State private var showsArchived = false
    @State private var isCreatePresented = false
    @State private var editingEntry: Entry?
    @State private var activeAlert: ActiveAlert?
    @State private var bannerText: String?

    private var tagMap: [UUID: Tag] {
        var map: [UUID: Tag] = [:]
        for tag in allTags { map[tag.id] = tag }
        return map
    }

    /// 归档的默认不出现；有关键词时按标题 / 正文 / 标签名过滤（PRD §5.1）。
    private var visibleEntries: [Entry] {
        let active = showsArchived ? allEntries : allEntries.filter { !$0.isArchived }
        let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return active }

        return active.filter { entry in
            let names = entry.tagIDs.compactMap { tagMap[$0]?.name }
            return SearchMatcher.matches(
                query: keyword,
                title: entry.title,
                content: entry.content,
                tagNames: names
            )
        }
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("记录")
                .searchable(text: $searchText, prompt: "搜索标题、正文或标签")
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Menu {
                            Toggle(ArchiveHint.toggleTitle(showingArchived: showsArchived), isOn: $showsArchived)
                        } label: {
                            Image(systemName: "line.3.horizontal.decrease.circle")
                        }
                        .accessibilityLabel("筛选")
                    }
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            isCreatePresented = true
                        } label: {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel("新建记录")
                    }
                }
                .sheet(isPresented: $isCreatePresented) {
                    RecordEditorView()
                }
                .sheet(item: $editingEntry) { entry in
                    RecordEditorView(entry: entry)
                }
                .alert(activeAlert?.title ?? "提示", isPresented: isAlertPresented) {
                    switch activeAlert {
                    case .delete(let entry):
                        Button("删除", role: .destructive) { delete(entry) }
                        Button("取消", role: .cancel) { activeAlert = nil }
                    default:
                        Button("好", role: .cancel) { activeAlert = nil }
                    }
                } message: {
                    Text(activeAlert?.detail ?? "")
                }
                .overlay(alignment: .top) {
                    if let bannerText {
                        ToastBanner(
                            text: bannerText,
                            actionTitle: archivedCount > 0 ? "查看已归档" : nil
                        ) {
                            showsArchived = true
                            self.bannerText = nil
                        }
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .animation(.easeOut(duration: MotionTokens.bannerDuration), value: bannerText)
        }
    }

    @ViewBuilder
    private var content: some View {
        if visibleEntries.isEmpty {
            EmptyStateView(
                icon: "square.and.pencil",
                title: searchText.isEmpty ? "还没有记录" : "没有找到",
                message: searchText.isEmpty
                    ? "想到什么，先记下来，分类的事以后再说。"
                    : "换个关键词试试。"
            )
        } else {
            List {
                if archivedCount > 0 && !showsArchived {
                    Button {
                        showsArchived = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "archivebox")
                            Text(ArchiveHint.bannerTitle(count: archivedCount))
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }

                ForEach(visibleEntries) { entry in
                    EntryRow(entry: entry, tags: entry.tagIDs.compactMap { tagMap[$0] })
                        .contentShape(Rectangle())
                        .onTapGesture { editingEntry = entry }
                        .contextMenu {
                            Button {
                                entry.isImportant.toggle()
                                try? context.save()
                            } label: {
                                Label(entry.isImportant ? "取消重要" : "标记重要", systemImage: "star")
                            }
                            Button {
                                convert(entry)
                            } label: {
                                Label("转成计划", systemImage: "clock.badge.checkmark")
                            }
                            Button {
                                toggleArchive(entry)
                            } label: {
                                Label(entry.isArchived ? "取消归档" : "归档", systemImage: "archivebox")
                            }
                            Button(role: .destructive) {
                                activeAlert = .delete(entry)
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }
                }
            }
            .listStyle(.plain)
        }
    }

    private var isAlertPresented: Binding<Bool> {
        Binding(
            get: { activeAlert != nil },
            set: { presented in if !presented { activeAlert = nil } }
        )
    }

    private var archivedCount: Int {
        allEntries.filter(\.isArchived).count
    }

    private func toggleArchive(_ entry: Entry) {
        entry.isArchived.toggle()
        try? context.save()
        if entry.isArchived {
            showBanner(ArchiveHint.archivedMessage())
        } else {
            showBanner(ArchiveHint.unarchivedMessage())
        }
    }

    private func showBanner(_ text: String) {
        withAnimation(.easeOut(duration: MotionTokens.bannerDuration)) { bannerText = text }
        Task {
            try? await Task.sleep(nanoseconds: UInt64(MotionTokens.bannerVisibleSeconds * 1_000_000_000))
            if bannerText == text {
                withAnimation(.easeOut(duration: MotionTokens.bannerDuration)) { bannerText = nil }
            }
        }
    }

    private func delete(_ entry: Entry) {
        context.delete(entry)
        try? context.save()
        activeAlert = nil
    }

    private func convert(_ entry: Entry) {
        let plan = PlanFactory.makePlan(from: entry)
        context.insert(plan)
        try? context.save()
        activeAlert = .message(
            plan.dueDate == nil
                ? "已转成计划。没有识别到日期，可以在「期限」里补一个。"
                : "已转成计划，并带上了识别到的期限。"
        )
    }
}

/// 列表页的弹窗种类。合成一个 alert 状态，避免多个 alert 修饰符互相覆盖。
enum ActiveAlert: Identifiable {
    case delete(Entry)
    case message(String)

    var id: String {
        switch self {
        case .delete(let entry): return "delete-\(entry.id.uuidString)"
        case .message(let text): return "message-\(text)"
        }
    }

    var title: String {
        switch self {
        case .delete: return "删除这条记录？"
        case .message: return "提示"
        }
    }

    var detail: String {
        switch self {
        case .delete: return "删除后无法恢复。由它转成的计划会保留。"
        case .message(let text): return text
        }
    }
}

/// 单条记录的行样式（PRD §5.1：缩略图、标签、时间）。
struct EntryRow: View {
    let entry: Entry
    let tags: [Tag]

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if let firstImage = entry.imageFileNames.first {
                ThumbnailView(fileName: firstImage)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    if entry.isImportant {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundStyle(Theme.accent)
                    }
                    Text(entry.displayTitle)
                        .font(.body.weight(.medium))
                        .lineLimit(1)
                }

                if !bodyPreview.isEmpty {
                    Text(bodyPreview)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                HStack(spacing: 6) {
                    Text(entry.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)

                    if entry.isArchived {
                        TagChip(name: ArchiveHint.rowBadge(), color: .gray)
                    }

                    ForEach(Array(tags.prefix(3))) { tag in
                        TagChip(name: tag.name, color: Theme.color(fromHex: tag.colorHex))
                    }

                    if entry.imageFileNames.count > 1 {
                        Label("\(entry.imageFileNames.count)", systemImage: "photo")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
        }
        .padding(.vertical, 2)
    }

    /// 正文去掉首行后的内容；与标题重复时不展示。
    private var bodyPreview: String {
        let lines = entry.content
            .split(whereSeparator: { $0.isNewline })
            .map(String.init)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        return lines.dropFirst().joined(separator: " ")
    }
}

#Preview {
    RecordsView()
}
