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
        .task {
            DataStore.seedDefaultTagsIfNeeded(context)
            await NotificationCoordinator.rescheduleAll(context: context)
        }
        .onChange(of: scenePhase) { _, phase in
            // 回到前台时重排一次，保证「逾期每日提醒」的窗口始终是未来 7 天
            guard phase == .active else { return }
            Task { await NotificationCoordinator.rescheduleAll(context: context) }
        }
    }

    @ViewBuilder
    private func rootView(for tab: AppTab) -> some View {
        switch tab {
        case .home:
            HomeView()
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
