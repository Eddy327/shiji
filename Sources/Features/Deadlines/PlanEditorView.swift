import SwiftUI
import SwiftData
import ShijiCore

/// 新建 / 编辑计划（PRD §5.3）。
struct PlanEditorView: View {
    var plan: Plan?

    /// 保存成功后回调，用于告诉调用方「存到哪了」。
    var onSaved: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var title: String
    @State private var note: String
    @State private var hasDueDate: Bool
    @State private var dueDate: Date
    @State private var hasDueTime: Bool
    @State private var isImportant: Bool
    @State private var alertMessage: String?

    init(plan: Plan? = nil, onSaved: (() -> Void)? = nil) {
        self.plan = plan
        self.onSaved = onSaved
        _title = State(initialValue: plan?.title ?? "")
        _note = State(initialValue: plan?.note ?? "")
        _hasDueDate = State(initialValue: plan?.dueDate != nil)
        _dueDate = State(initialValue: plan?.dueDate ?? Date())
        _hasDueTime = State(initialValue: plan?.hasDueTime ?? false)
        _isImportant = State(initialValue: plan?.isImportant ?? false)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("要做什么", text: $title)
                }

                Section("期限") {
                    Toggle("设置期限", isOn: $hasDueDate)

                    if hasDueDate {
                        DatePicker("日期", selection: $dueDate, displayedComponents: .date)
                        Toggle("包含具体时间", isOn: $hasDueTime)
                        if hasDueTime {
                            DatePicker("时间", selection: $dueDate, displayedComponents: .hourAndMinute)
                        }
                    } else {
                        Text("没有期限时，会在创建后 \(AppSettingsStore.notificationSettings().defaultReminderIntervalDays) 天提醒你一次。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("备注") {
                    TextField("补充说明", text: $note, axis: .vertical)
                        .lineLimit(2...5)
                }

                Section {
                    Toggle(isOn: $isImportant) {
                        Label("标记为重要", systemImage: "star")
                    }
                }
            }
            .navigationTitle(plan == nil ? "新建计划" : "编辑计划")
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

    private func normalizedDueDate() -> Date? {
        guard hasDueDate else { return nil }
        if hasDueTime { return dueDate }
        // 只有日期时统一归到当天 9:00，避免存进随机时刻
        return Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: dueDate) ?? dueDate
    }

    private func save() {
        do {
            let cleanTitle = try Validator.planTitle(title)
            let due = normalizedDueDate()
            let includesTime = hasDueDate && hasDueTime

            if let plan {
                plan.title = cleanTitle
                plan.note = note
                plan.dueDate = due
                plan.hasDueTime = includesTime
                plan.isImportant = isImportant
            } else {
                let newPlan = Plan(
                    title: cleanTitle,
                    note: note,
                    dueDate: due,
                    hasDueTime: includesTime,
                    isImportant: isImportant
                )
                context.insert(newPlan)
            }

            try context.save()
            onSaved?()
            Task { await NotificationCoordinator.rescheduleAll(context: context) }
            dismiss()
        } catch {
            alertMessage = (error as? LocalizedError)?.errorDescription ?? "保存失败"
        }
    }
}

#Preview {
    PlanEditorView()
}
