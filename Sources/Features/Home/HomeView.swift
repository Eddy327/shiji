import SwiftUI
import SwiftData
import ShijiCore

/// 首页总览（PRD §3）。
///
/// 三块固定顺序：今日计划 → 即将到期 → 重要摘要，底部「＋ 记一笔」。
/// 首页不存自己的数据，全部由记录 / 计划 / 摘要实时派生。
struct HomeView: View {
    @Binding var selection: AppTab

    @Environment(\.modelContext) private var context

    @Query(sort: \Plan.createdAt, order: .reverse)
    private var plans: [Plan]

    @Query(sort: \Entry.createdAt, order: .reverse)
    private var entries: [Entry]

    @Query(sort: \Summary.createdAt, order: .reverse)
    private var summaries: [Summary]

    @State private var isQuickAddPresented = false
    @State private var isPlanCreatePresented = false
    @State private var savedHintTab: AppTab?
    @State private var editingPlan: Plan?
    @State private var editingSummary: Summary?
    @State private var now = Date()

    private let calendar = Calendar.current

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.sectionSpacing) {
                    header
                    quickAddBar
                    todaySection
                    upcomingSection
                    importantSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .navigationTitle("首页")
            .refreshable { now = Date() }
            .sheet(isPresented: $isQuickAddPresented) {
                RecordEditorView(onSaved: { showSavedHint(.records) })
            }
            .sheet(isPresented: $isPlanCreatePresented) {
                PlanEditorView(onSaved: { showSavedHint(.deadlines) })
            }
            .sheet(item: $editingPlan) { plan in
                PlanEditorView(plan: plan)
            }
            .sheet(item: $editingSummary) { summary in
                SummaryEditorView(summary: summary)
            }
            .overlay(alignment: .top) {
                if let tab = savedHintTab {
                    ToastBanner(
                        text: SaveLocationHint.bannerText(for: tab),
                        actionTitle: SaveLocationHint.jumpActionTitle(for: tab)
                    ) {
                        selection = tab
                        withAnimation(.easeOut(duration: MotionTokens.bannerDuration)) { savedHintTab = nil }
                    }
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: MotionTokens.bannerDuration), value: savedHintTab)
            .onAppear { now = Date() }
        }
    }

    // MARK: - 顶部

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(now.formatted(.dateTime.month().day().weekday(.wide)))
                .font(.title2.weight(.semibold))
            Text(todayItems.isEmpty ? "今天没有安排" : "今天有 \(todayItems.count) 件事")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - A 今日计划

    private var todayItems: [HomePlanItem] {
        HomeAggregator.today(planInputs, now: now, calendar: calendar)
    }

    private var todaySection: some View {
        section(title: "今日计划", trailing: todayItems.isEmpty ? nil : "\(todayItems.count) 件") {
            if todayItems.isEmpty {
                inlineEmpty("今天没有安排")
            } else {
                ForEach(todayItems) { item in
                    planRow(item)
                }
            }
        }
    }

    // MARK: - B 即将到期

    private var upcomingItems: [HomePlanItem] {
        HomeAggregator.upcoming(planInputs, now: now, calendar: calendar)
    }

    private var upcomingSection: some View {
        section(title: "即将到期", trailing: "\(HomeAggregator.upcomingWindowDays) 天内") {
            if upcomingItems.isEmpty {
                inlineEmpty("近 \(HomeAggregator.upcomingWindowDays) 天没有到期的事")
            } else {
                ForEach(upcomingItems) { item in
                    planRow(item)
                }
            }
        }
    }

    // MARK: - C 重要摘要

    private var importantItems: [ImportantItem] {
        var items: [ImportantItem] = summaries
            .filter(\.isPinned)
            .prefix(3)
            .map { ImportantItem.summary($0) }

        let importantEntries = entries
            .filter { $0.isImportant && !$0.isArchived }
            .prefix(5)
        items.append(contentsOf: importantEntries.map { ImportantItem.entry($0) })

        return Array(items.prefix(5))
    }

    private var importantSection: some View {
        section(title: "重要摘要") {
            if importantItems.isEmpty {
                inlineEmpty("还没有重要内容，可以在记录里标一下")
            } else {
                ForEach(importantItems) { item in
                    switch item {
                    case .summary(let summary):
                        Button { editingSummary = summary } label: {
                            summaryCard(summary)
                        }
                        .buttonStyle(.plain)
                    case .entry(let entry):
                        entryCard(entry)
                    }
                }
            }
        }
    }

    // MARK: - 底部

    private var quickAddBar: some View {
        VStack(spacing: 6) {
            Text("记一笔 → 存到「记录」　　定计划 → 存到「期限」")
                .font(.caption2)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                Button {
                    isQuickAddPresented = true
                } label: {
                    Label("记一笔", systemImage: "square.and.pencil")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            Theme.accent,
                            in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                        )
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Button {
                    isPlanCreatePresented = true
                } label: {
                    Label("定计划", systemImage: "clock")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                                .stroke(Theme.accent.opacity(0.5), lineWidth: 1)
                        )
                        .foregroundStyle(Theme.accent)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 2)
    }

    private func showSavedHint(_ tab: AppTab) {
        withAnimation(.easeOut(duration: MotionTokens.bannerDuration)) { savedHintTab = tab }
        Task {
            try? await Task.sleep(nanoseconds: UInt64(MotionTokens.bannerVisibleSeconds * 1_000_000_000))
            if savedHintTab == tab {
                withAnimation(.easeOut(duration: MotionTokens.bannerDuration)) { savedHintTab = nil }
            }
        }
    }

    // MARK: - 组件

    private func section<Content: View>(
        title: String,
        trailing: String? = nil,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: title, trailing: trailing)
            VStack(alignment: .leading, spacing: 8) {
                content()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.cardPadding)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        }
    }

    private func inlineEmpty(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(.tertiary)
            .padding(.vertical, 6)
    }

    private func planRow(_ item: HomePlanItem) -> some View {
        HStack(spacing: 10) {
            Button {
                toggle(item)
            } label: {
                Image(systemName: "circle")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)

            Text(item.title)
                .font(.subheadline)
                .lineLimit(1)

            Spacer()

            Text(item.remainingText)
                .font(.caption)
                .foregroundStyle(item.isOverdue ? Color.red : Color.secondary)
        }
    }

    private func summaryCard(_ summary: Summary) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Image(systemName: "pin.fill")
                    .font(.caption2)
                    .foregroundStyle(Theme.accent)
                Text(summary.title)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
            }
            if !summary.body.isEmpty {
                Text(summary.body)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func entryCard(_ entry: Entry) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "star.fill")
                .font(.caption2)
                .foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.displayTitle)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                Text(entry.content)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
    }

    // MARK: - 数据

    private var planInputs: [HomePlanInput] {
        plans.map { plan in
            HomePlanInput(
                id: plan.id,
                title: plan.title,
                dueDate: plan.dueDate,
                isCompleted: plan.status == .completed
            )
        }
    }

    private func toggle(_ item: HomePlanItem) {
        guard let plan = plans.first(where: { $0.id == item.id }) else { return }
        plan.status = .completed
        plan.completedAt = .now
        try? context.save()
        Task { await NotificationCoordinator.rescheduleAll(context: context) }
    }
}

private enum ImportantItem: Identifiable {
    case summary(Summary)
    case entry(Entry)

    var id: UUID {
        switch self {
        case .summary(let summary): return summary.id
        case .entry(let entry): return entry.id
        }
    }
}

#Preview {
    HomeView(selection: .constant(.home))
}
