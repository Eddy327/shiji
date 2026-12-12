import SwiftUI
import SwiftData
import ShijiCore

/// 归纳整理（PRD §4、§5.2、§5.4）。
///
/// 四个视角：待整理 / 标签 / 摘要 / 建议。
/// 以手动为主，App 只给建议，必须用户确认才生效。
struct OrganizeView: View {
    @Environment(\.modelContext) private var context

    @Query(sort: \Entry.createdAt, order: .reverse)
    private var allEntries: [Entry]

    @Query(sort: \Tag.createdAt)
    private var tags: [Tag]

    @Query(sort: \Summary.createdAt, order: .reverse)
    private var summaries: [Summary]

    @State private var segment: OrganizeSegment = .untagged
    @State private var tagForDetail: Tag?
    @State private var tagForEditing: Tag?
    @State private var entryForTagging: Entry?
    @State private var editingSummary: Summary?
    @State private var alertMessage: String?
    @State private var dismissedSuggestions: Set<String> = []

    private var tagMap: [UUID: Tag] {
        var map: [UUID: Tag] = [:]
        for tag in tags { map[tag.id] = tag }
        return map
    }

    private var activeEntries: [Entry] {
        allEntries.filter { !$0.isArchived }
    }

    private var untaggedEntries: [Entry] {
        activeEntries.filter { $0.tagIDs.isEmpty }
    }

    private var suggestions: [EntryGroupSuggestion] {
        let snapshots = activeEntries.map { entry in
            EntrySummary(
                id: entry.id,
                title: entry.displayTitle,
                content: entry.content,
                tagNames: entry.tagIDs.compactMap { tagMap[$0]?.name },
                createdAt: entry.createdAt
            )
        }
        return SuggestionEngine.suggestions(for: snapshots)
            .filter { !dismissedSuggestions.contains(suggestionKey($0)) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("视角", selection: $segment) {
                    ForEach(OrganizeSegment.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .padding(6)
                .glassPanel(cornerRadius: 18)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)

                content
            }
            .navigationTitle("整理")
            .sheet(item: $tagForDetail) { tag in
                TagDetailView(tag: tag)
            }
            .sheet(item: $tagForEditing) { tag in
                TagEditorSheet(tag: tag)
            }
            .sheet(item: $entryForTagging) { entry in
                TagPickerSheet(entry: entry)
            }
            .sheet(item: $editingSummary) { summary in
                SummaryEditorView(summary: summary)
            }
            .alert("提示", isPresented: isAlertPresented) {
                Button("好", role: .cancel) { alertMessage = nil }
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch segment {
        case .untagged: untaggedView
        case .tags: tagsView
        case .summaries: summariesView
        case .suggestions: suggestionsView
        }
    }

    // MARK: - 待整理

    @ViewBuilder
    private var untaggedView: some View {
        if untaggedEntries.isEmpty {
            EmptyStateView(
                icon: "checkmark.circle",
                title: "都整理好了",
                message: "没有未打标签的记录。"
            )
        } else {
            List {
                Section {
                    ForEach(untaggedEntries) { entry in
                        HStack(alignment: .top, spacing: 8) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(entry.displayTitle)
                                    .font(.body.weight(.medium))
                                    .lineLimit(1)
                                Text(entry.content)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }

                            Spacer(minLength: 8)

                            Button {
                                entryForTagging = entry
                            } label: {
                                Image(systemName: "tag")
                                    .font(.caption)
                                    .padding(8)
                                    .background(Theme.accent.opacity(0.12), in: Circle())
                                    .foregroundStyle(Theme.accent)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("打标签")
                        }
                    }
                } header: {
                    Text("还有 \(untaggedEntries.count) 条待归类")
                }
            }
            .listStyle(.plain)
        }
    }

    // MARK: - 标签

    @ViewBuilder
    private var tagsView: some View {
        if tags.isEmpty {
            EmptyStateView(icon: "tag", title: "还没有标签", message: "在记录里可以新建标签。")
        } else {
            List {
                ForEach(tags) { tag in
                    Button {
                        tagForDetail = tag
                    } label: {
                        HStack {
                            TagChip(name: tag.name, color: Theme.color(fromHex: tag.colorHex))
                            Spacer()
                            Text("\(count(of: tag)) 条")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Image(systemName: "chevron.right")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button {
                            tagForEditing = tag
                        } label: {
                            Label("编辑标签", systemImage: "pencil")
                        }
                    }
                }
            }
            .listStyle(.plain)
        }
    }

    private func count(of tag: Tag) -> Int {
        activeEntries.filter { $0.tagIDs.contains(tag.id) }.count
    }

    // MARK: - 摘要

    @ViewBuilder
    private var summariesView: some View {
        if summaries.isEmpty {
            EmptyStateView(
                icon: "doc.text",
                title: "还没有摘要",
                message: "在「标签」里多选记录，就能合并成一条摘要。"
            )
        } else {
            List {
                ForEach(summaries) { summary in
                    Button {
                        editingSummary = summary
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                if summary.isPinned {
                                    Image(systemName: "pin.fill")
                                        .font(.caption2)
                                        .foregroundStyle(Theme.accent)
                                }
                                Text(summary.title)
                                    .font(.body.weight(.medium))
                                    .lineLimit(1)
                            }
                            if !summary.body.isEmpty {
                                Text(summary.body)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            Text("关联 \(summary.entryIDs.count) 条记录")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button {
                            summary.isPinned.toggle()
                            try? context.save()
                        } label: {
                            Label(summary.isPinned ? "取消置顶" : "置顶", systemImage: "pin")
                        }
                        Button(role: .destructive) {
                            context.delete(summary)
                            try? context.save()
                        } label: {
                            Label("删除摘要", systemImage: "trash")
                        }
                    }
                }
            }
            .listStyle(.plain)
        }
    }

    // MARK: - 建议

    @ViewBuilder
    private var suggestionsView: some View {
        if suggestions.isEmpty {
            EmptyStateView(
                icon: "sparkles",
                title: "暂时没有建议",
                message: "记录多起来之后，这里会提示可能相关的组合。"
            )
        } else {
            List {
                ForEach(suggestions, id: \.entryIDs) { suggestion in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(suggestion.reason.displayText)
                            .font(.subheadline.weight(.medium))
                        Text("共 \(suggestion.entryIDs.count) 条记录")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 12) {
                            Button("合并成摘要") { merge(suggestion) }
                                .buttonStyle(.borderedProminent)
                                .tint(Theme.accent)
                            Button("忽略") {
                                dismissedSuggestions.insert(suggestionKey(suggestion))
                            }
                            .buttonStyle(.bordered)
                        }
                        .font(.caption)
                    }
                    .padding(.vertical, 4)
                }
            }
            .listStyle(.plain)
        }
    }

    // MARK: - 操作

    private func suggestionKey(_ suggestion: EntryGroupSuggestion) -> String {
        suggestion.entryIDs.map(\.uuidString).sorted().joined(separator: ",")
    }

    private func merge(_ suggestion: EntryGroupSuggestion) {
        let selected = suggestion.entryIDs.compactMap { id in
            activeEntries.first { $0.id == id }
        }
        guard selected.count >= 1 else { return }

        let summary = Summary(
            title: SummaryComposer.title(for: selected.map(\.displayTitle)),
            body: SummaryComposer.body(for: selected.map(\.content)),
            entryIDs: selected.map(\.id)
        )
        context.insert(summary)
        try? context.save()
        dismissedSuggestions.insert(suggestionKey(suggestion))
        alertMessage = "已生成摘要，可在「摘要」里查看。"
    }

    private var isAlertPresented: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { presented in if !presented { alertMessage = nil } }
        )
    }
}

enum OrganizeSegment: String, CaseIterable, Identifiable {
    case untagged, tags, summaries, suggestions

    var id: String { rawValue }

    var title: String {
        switch self {
        case .untagged: return "待整理"
        case .tags: return "标签"
        case .summaries: return "摘要"
        case .suggestions: return "建议"
        }
    }
}

#Preview {
    OrganizeView()
}
