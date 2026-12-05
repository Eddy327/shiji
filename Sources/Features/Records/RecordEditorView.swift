import SwiftUI
import SwiftData
import ShijiCore

/// 新建记录。M1 阶段只支持纯文字；图片与标签在 M2 加入。
struct RecordEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var text: String = ""
    @State private var errorMessage: String?
    @FocusState private var isFocused: Bool

    private var trimmedCount: Int {
        text.trimmingCharacters(in: .whitespacesAndNewlines).count
    }

    private var isOverLimit: Bool {
        trimmedCount > ContentLimits.entryContentMax
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TextEditor(text: $text)
                    .focused($isFocused)
                    .font(.body)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 12)
                    .padding(.top, 8)

                HStack {
                    Spacer()
                    Text("\(trimmedCount)/\(ContentLimits.entryContentMax)")
                        .font(.caption2)
                        .foregroundStyle(isOverLimit ? Color.red : Color.secondary)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
            .navigationTitle("新建记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(trimmedCount == 0 || isOverLimit)
                }
            }
            .alert("保存失败", isPresented: isErrorAlertPresented) {
                Button("好", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
            .task { isFocused = true }
        }
    }

    private var isErrorAlertPresented: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { presented in if !presented { errorMessage = nil } }
        )
    }

    private func save() {
        do {
            let content = try Validator.entryContent(text)
            let entry = Entry(
                title: Validator.deriveTitle(from: content),
                content: content
            )
            context.insert(entry)
            try context.save()
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "请稍后重试"
        }
    }
}

#Preview {
    RecordEditorView()
}
