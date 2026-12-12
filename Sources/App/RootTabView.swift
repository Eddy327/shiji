import SwiftUI
import SwiftData
import ShijiCore

/// 底部导航容器。五个模块由 `AppTab.displayOrder` 统一驱动，
/// 顺序与标题在 ShijiCore 中有测试保护（PRD §2.1）。
struct RootTabView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase

    @State private var selection: AppTab = AppTab.defaultSelection

    var body: some View {
        TabView(selection: $selection) {
            ForEach(AppTab.displayOrder) { tab in
                rootView(for: tab)
                    .tabItem {
                        Label(tab.title, systemImage: tab.systemImage)
                    }
                    .tag(tab)
            }
        }
        .tint(Theme.accent)
        .simultaneousGesture(
            DragGesture(minimumDistance: 20)
                .onEnded { value in
                    guard let target = TabSwipeResolver.target(
                        from: selection,
                        deltaX: value.translation.width,
                        deltaY: value.translation.height
                    ) else { return }
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selection = target
                    }
                }
        )
        .task {
            DataStore.seedDefaultTagsIfNeeded(context)
            await NotificationCoordinator.rescheduleAll(context: context)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                // 回到前台时重排一次，保证「逾期每日提醒」的窗口始终是未来 7 天
                Task { await NotificationCoordinator.rescheduleAll(context: context) }
            case .background:
                // 进入后台时留一份本地快照，作为误操作与异常的安全网
                SnapshotService.capture(context: context)
            default:
                break
            }
        }
    }

    @ViewBuilder
    private func rootView(for tab: AppTab) -> some View {
        switch tab {
        case .home:
            HomeView(selection: $selection)
        case .records:
            RecordsView()
        case .organize:
            OrganizeView()
        case .deadlines:
            DeadlinesView()
        case .settings:
            SettingsView()
        }
    }
}

#Preview {
    RootTabView()
}
