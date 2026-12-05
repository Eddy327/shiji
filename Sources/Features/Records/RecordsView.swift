import SwiftUI
import SwiftData
import ShijiCore

/// 记录列表（PRD §5.1）。M1 阶段支持：浏览、新建纯文字、删除（含二次确认）。
struct RecordsView: View {
    @Environment(\.modelContext) private var context

    @Query(sort: \Entry.createdAt, order: .reverse)
    private var allEntries: [Entry]

    @State private var isEditorPresented = false
    @State private var pendingDeletion: Entry?

    /// 归档的记录不出现在默认列表（PRD §5.1）。
    private var entries: [Entry] {
        allEntries.filter { !$0.isArchived }
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("记录")
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            isEditorPresented = true
                        } label: {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel("新建记录")
                    }
                }
                .sheet(isPresented: $isEditorPresented) {
                    RecordEditorView()
                }
                .alert("删除这条记录？", isPresented: isDeleteAlertPresented) {
                    Button("删除", role: .destructive) { confirmDeletion() }
                    Button("取消", role: .cancel) { pendingDeletion = nil }
                } message: {
                    Text("删除后无法恢复。")
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        if entries.isEmpty {
            EmptyStateView(
                icon: "square.and.pencil",
                title: "还没有记录",
                message: "想到什么，先记下来，分类的事以后再说。"
            )
        } else {
            List {
                ForEach(entries) { entry in
                    EntryRow(entry: entry)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                pendingDeletion = entry
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }
                }
            }
            .listStyle(.plain)
        }
    }

    private var isDeleteAlertPresented: Binding<Bool> {
        Binding(
            get: { pendingDeletion != nil },
            set: { presented in if !presented { pendingDeletion = nil } }
        )
    }

    private func confirmDeletion() {
        guard let target = pendingDeletion else { return }
        context.delete(target)
        try? context.save()
        pendingDeletion = nil
    }
}

/// 单条记录的行样式。
struct EntryRow: View {
    let entry: Entry

    var body: some View {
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

            Text(entry.createdAt.formatted(date: .abbreviated, time: .shortened))
                .font(.caption2)
                .foregroundStyle(.tertiary)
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
