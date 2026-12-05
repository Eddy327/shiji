import SwiftUI
import SwiftData
import ShijiCore

/// 期限提醒（PRD §5.3、§8.3）。
///
/// 分段：今天 / 本周 / 以后 / 无期限 / 已完成。
struct DeadlinesView: View {
    @Environment(\.modelContext) private var context

    @Query(sort: \Plan.createdAt, order: .reverse)
    private var allPlans: [Plan]

    @State private var segment: DeadlineSegment = .today
    @State private var isCreatePresented = false
    @State private var editingPlan: Plan?
    @State private var pendingDeletion: Plan?

    private let calendar = Calendar.current

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("分组", selection: $segment) {
                    ForEach(DeadlineSegment.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)

                content
            }
            .navigationTitle("期限")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isCreatePresented = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("新建计划")
                }
            }
            .sheet(isPresented: $isCreatePresented) {
                PlanEditorView()
            }
            .sheet(item: $editingPlan) { plan in
                PlanEditorView(plan: plan)
            }
            .alert("删除这个计划？", isPresented: isDeleteAlertPresented) {
                Button("删除", role: .destructive) { confirmDeletion() }
                Button("取消", role: .cancel) { pendingDeletion = nil }
            } message: {
                Text("删除后不再提醒。")
            }
            .task {
                await NotificationCoordinator.rescheduleAll(context: context)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        let items = plans(in: segment)
        if items.isEmpty {
            EmptyStateView(
                icon: segment.emptyIcon,
                title: segment.emptyTitle,
                message: segment.emptyMessage
            )
        } else {
            List {
                ForEach(items) { plan in
                    PlanRow(
                        plan: plan,
                        remaining: remainingText(for: plan),
                        isOverdue: PlanRemaining.isOverdue(
                            dueDate: plan.dueDate,
                            isCompleted: plan.status == .completed,
                            now: .now,
                            calendar: calendar
                        )
                    ) {
                        toggleCompletion(plan)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { editingPlan = plan }
                    .contextMenu {
                        Button {
                            postpone(plan, byDays: 7)
                        } label: {
                            Label("延后一周", systemImage: "calendar.badge.plus")
                        }
                        Button {
                            plan.isImportant.toggle()
                            try? context.save()
                        } label: {
                            Label(plan.isImportant ? "取消重要" : "标记重要", systemImage: "star")
                        }
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            pendingDeletion = plan
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                        if plan.status == .pending {
                            Button {
                                postpone(plan, byDays: 1)
                            } label: {
                                Label("+1 天", systemImage: "calendar.badge.plus")
                            }
                            .tint(Theme.accent)
                        }
                    }
                }
            }
            .listStyle(.plain)
        }
    }

    // MARK: - 分组

    private var pendingPlans: [Plan] {
        allPlans.filter { $0.status == .pending }
    }

    private func plans(in segment: DeadlineSegment) -> [Plan] {
        let today = calendar.startOfDay(for: .now)
        let weekEnd = calendar.dateInterval(of: .weekOfYear, for: .now)?.end

        switch segment {
        case .today:
            let items = pendingPlans.filter { plan in
                guard let due = plan.dueDate else { return false }
                return calendar.startOfDay(for: due) <= today
            }
            return items.sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }

        case .week:
            let items = pendingPlans.filter { plan in
                guard let due = plan.dueDate, let weekEnd else { return false }
                let day = calendar.startOfDay(for: due)
                return day > today && day < weekEnd
            }
            return items.sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }

        case .later:
            let items = pendingPlans.filter { plan in
                guard let due = plan.dueDate, let weekEnd else { return false }
                return calendar.startOfDay(for: due) >= weekEnd
            }
            return items.sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }

        case .undated:
            return pendingPlans
                .filter { $0.dueDate == nil }
                .sorted { $0.createdAt > $1.createdAt }

        case .completed:
            return allPlans
                .filter { $0.status == .completed }
                .sorted { ($0.completedAt ?? $0.createdAt) > ($1.completedAt ?? $1.createdAt) }
        }
    }

    private func remainingText(for plan: Plan) -> String {
        PlanRemaining.describe(
            dueDate: plan.dueDate,
            isCompleted: plan.status == .completed,
            now: .now,
            calendar: calendar
        )
    }

    // MARK: - 操作

    private func toggleCompletion(_ plan: Plan) {
        if plan.status == .completed {
            plan.status = .pending
            plan.completedAt = nil
        } else {
            plan.status = .completed
            plan.completedAt = .now
        }
        try? context.save()
        Task { await NotificationCoordinator.rescheduleAll(context: context) }
    }

    private func postpone(_ plan: Plan, byDays days: Int) {
        let base = plan.dueDate ?? .now
        plan.dueDate = calendar.date(byAdding: .day, value: days, to: base)
        try? context.save()
        Task { await NotificationCoordinator.rescheduleAll(context: context) }
    }

    private func confirmDeletion() {
        guard let target = pendingDeletion else { return }
        context.delete(target)
        try? context.save()
        pendingDeletion = nil
        Task { await NotificationCoordinator.rescheduleAll(context: context) }
    }

    private var isDeleteAlertPresented: Binding<Bool> {
        Binding(
            get: { pendingDeletion != nil },
            set: { presented in if !presented { pendingDeletion = nil } }
        )
    }
}

/// 期限页的分组。
enum DeadlineSegment: String, CaseIterable, Identifiable {
    case today, week, later, undated, completed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: return "今天"
        case .week: return "本周"
        case .later: return "以后"
        case .undated: return "无期限"
        case .completed: return "已完成"
        }
    }

    var emptyIcon: String {
        switch self {
        case .today: return "sun.max"
        case .week: return "calendar"
        case .later: return "tray"
        case .undated: return "infinity"
        case .completed: return "checkmark.circle"
        }
    }

    var emptyTitle: String {
        switch self {
        case .today: return "今天没有到期的计划"
        case .week: return "本周没有别的计划"
        case .later: return "以后没有安排"
        case .undated: return "没有无期限的计划"
        case .completed: return "还没有完成的事"
        }
    }

    var emptyMessage: String {
        switch self {
        case .today: return "有期限的事会出现在这里。"
        case .week: return "本周剩余时间空着。"
        case .later: return "点右上角加一个。"
        case .undated: return "没有期限的计划会在这里，并在一段时间后提醒你。"
        case .completed: return "完成的事会归档到这里。"
        }
    }
}

/// 计划行。
struct PlanRow: View {
    let plan: Plan
    let remaining: String
    let isOverdue: Bool
    let onToggle: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Button(action: onToggle) {
                Image(systemName: plan.status == .completed ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(plan.status == .completed ? Color.green : Color.secondary)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    if plan.isImportant {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundStyle(Theme.accent)
                    }
                    Text(plan.title)
                        .font(.body)
                        .strikethrough(plan.status == .completed)
                        .foregroundStyle(plan.status == .completed ? Color.secondary : Color.primary)
                }

                Text(remaining)
                    .font(.caption)
                    .foregroundStyle(isOverdue ? Color.red : Color.secondary)

                if !plan.note.isEmpty {
                    Text(plan.note)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }

            Spacer()
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    DeadlinesView()
}
