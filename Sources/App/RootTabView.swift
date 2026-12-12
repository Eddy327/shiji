import SwiftUI
import SwiftData
import ShijiCore

/// 底部导航容器。
///
/// 使用系统原生 `TabView`：
/// - 大标题的左右边距由导航栏自己保证（之前用分页容器时会被清零，标题贴到屏幕边缘）
/// - 底部标签栏自动获得 iOS 26 的液态玻璃外观与选中高亮
/// 左右滑动由窗口级轻扫识别器补充（原生 TabView 本身不支持滑动切换）。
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
        .background(swipeInstaller)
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

    private var swipeInstaller: some View {
        SwipeNavigationInstaller { direction in
            guard let target = TabSwipeResolver.target(from: selection, moving: direction) else { return }
            withAnimation(
                .spring(
                    response: MotionTokens.tabSwitchResponse,
                    dampingFraction: MotionTokens.tabSwitchDamping
                )
            ) {
                selection = target
            }
        }
        .frame(width: 0, height: 0)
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
