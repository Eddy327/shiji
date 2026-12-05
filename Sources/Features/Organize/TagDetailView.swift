import SwiftUI
import SwiftData
import ShijiCore

/// 给一条记录打标签的轻量弹层。
struct TagPickerSheet: View {
    let entry: Entry

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @Query(sort: \Tag.createdAt)
    private var tags: [Tag]

    var body: some View {
        NavigationStack {
            List {
                if tags.isEmpty {
                    Text("还没有标签，去记录里新建一个。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                ForEach(tags) { tag in
                    Button {
                        toggle(tag)
                    } label: {
                        HStack {
                            TagChip(name: tag.name, color: Theme.color(fromHex: tag.colorHex))
                            Spacer()
                            if entry.tagIDs.contains(tag.id) {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Theme.accent)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationTitle("打标签")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func toggle(_ tag: Tag) {
        if let index = entry.tagIDs.firstIndex(of: tag.id) {
            entry.tagIDs.remove(at: index)
        } else {
            entry.tagIDs.append(tag.id)
        }
        try? context.save()
    }
}

/// 标签下的记录列表，支持多选批量操作（PRD §5.2、§8.2）。
struct TagDetailView: View {
    let tag: Tag

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @Query(sort: \Entry.createdAt, order: .reverse)
    private var allEntries: [Entry]

    @State private var selectedIDs: Set<UUID> = []
    @State private var isSelecting = false
    @State private var alertMessage: String?

    private var entries: [Entry] {
        allEntries.filter { !$0.isArchived && $0.tagIDs.contains(tag.id) }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(entries) { entry in
                    HStack {
                        if isSelecting {
                            Image(systemName: selectedIDs.contains(entry.id) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(selectedIDs.contains(entry.id) ? Theme.accent : Color.secondary)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(entry.displayTitle)
                                .font(.body)
                                .lineLimit(1)
                            Text(entry.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if isSelecting {
                            toggleSelection(entry)
                        }
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle(tag.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(isSelecting ? "取消" : "关闭") {
                        if isSelecting {
                            isSelecting = false
                            selectedIDs.removeAll()
                        } else {
                            dismiss()
                        }
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button(isSelecting ? "完成" : "多选") {
                        isSelecting.toggle()
                        if !isSelecting { selectedIDs.removeAll() }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if isSelecting {
                    batchBar
                }
            }
            .alert("提示", isPresented: isAlertPresented) {
                Button("好", role: .cancel) { alertMessage = nil }
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }

    private var batchBar: some View {
        HStack(spacing: 12) {
            Button("合并成摘要") { mergeSelected() }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
            Button("标重要") { markSelectedImportant() }
                .buttonStyle(.bordered)
            Button(role: .destructive) { deleteSelected() } label: {
                Text("删除")
            }
            .buttonStyle(.bordered)
            Spacer()
            Text("已选 \(selectedIDs.count)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.thinMaterial)
    }

    private func toggleSelection(_ entry: Entry) {
        if selectedIDs.contains(entry.id) {
            selectedIDs.remove(entry.id)
        } else {
            selectedIDs.insert(entry.id)
        }
    }

    private var selectedEntries: [Entry] {
        entries.filter { selectedIDs.contains($0.id) }
    }

    private func mergeSelected() {
        let selection = selectedEntries
        guard !selection.isEmpty else {
            alertMessage = "先选几条记录。"
            return
        }

        let summary = Summary(
            title: SummaryComposer.title(for: selection.map(\.displayTitle)),
            body: SummaryComposer.body(for: selection.map(\.content)),
            entryIDs: selection.map(\.id)
        )
        context.insert(summary)
        try? context.save()

        selectedIDs.removeAll()
        isSelecting = false
        alertMessage = "已生成摘要。"
    }

    private func markSelectedImportant() {
        let selection = selectedEntries
        guard !selection.isEmpty else { return }
        for entry in selection { entry.isImportant = true }
        try? context.save()
        selectedIDs.removeAll()
        isSelecting = false
    }

    private func deleteSelected() {
        let selection = selectedEntries
        guard !selection.isEmpty else { return }
        for entry in selection { context.delete(entry) }
        try? context.save()
        selectedIDs.removeAll()
        isSelecting = false
    }

    private var isAlertPresented: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { presented in if !presented { alertMessage = nil } }
        )
    }
}

/// 摘要编辑（PRD §5.4）。
struct SummaryEditorView: View {
    var summary: Summary?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var title: String
    @State private var bodyText: String
    @State private var isPinned: Bool
    @State private var alertMessage: String?

    init(summary: Summary? = nil) {
        self.summary = summary
        _title = State(initialValue: summary?.title ?? "")
        _bodyText = State(initialValue: summary?.body ?? "")
        _isPinned = State(initialValue: summary?.isPinned ?? false)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("标题") {
                    TextField("摘要标题", text: $title)
                }
                Section("内容") {
                    TextEditor(text: $bodyText)
                        .frame(minHeight: 160)
                }
                Section {
                    Toggle(isOn: $isPinned) {
                        Label("置顶（首页优先展示）", systemImage: "pin")
                    }
                }
                if let summary, !summary.entryIDs.isEmpty {
                    Section("关联记录") {
                        Text("\(summary.entryIDs.count) 条")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(summary == nil ? "新建摘要" : "编辑摘要")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .alert("提示", isPresented: isAlertPresented) {
                Button("好", role: .cancel) { alertMessage = nil }
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }

    private var isAlertPresented: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { presented in if !presented { alertMessage = nil } }
        )
    }

    private func save() {
        let cleanTitle = String(title.trimmingCharacters(in: .whitespacesAndNewlines)
            .prefix(ContentLimits.summaryTitleMax))
        guard !cleanTitle.isEmpty else {
            alertMessage = "标题不能为空"
            return
        }
        let cleanBody = String(bodyText.prefix(ContentLimits.summaryBodyMax))

        if let summary {
            summary.title = cleanTitle
            summary.body = cleanBody
            summary.isPinned = isPinned
            summary.updatedAt = .now
        } else {
            context.insert(Summary(title: cleanTitle, body: cleanBody, isPinned: isPinned))
        }
        try? context.save()
        dismiss()
    }
}

#Preview {
    SummaryEditorView()
}
