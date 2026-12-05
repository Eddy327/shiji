import SwiftUI
import SwiftData
import ShijiCore

/// 底部导航容器。五个模块由 `AppTab.displayOrder` 统一驱动，
/// 顺序与标题在 ShijiCore 中有测试保护（PRD §2.1）。
struct RootTabView: View {
    @Environment(\.modelContext) private var context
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
