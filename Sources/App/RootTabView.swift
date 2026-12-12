import SwiftUI
import SwiftData
import ShijiCore

/// 底部导航容器。
///
/// 使用 `.page` 分页样式，而不是 `tabItem`：只有分页容器才能原生支持左右滑动切换，
/// 挂在 TabView 上的 DragGesture 会被子级滚动视图吞掉，不生效。
/// 底部栏因此改为自绘，顺序仍由 `AppTab.displayOrder` 驱动（有测试保护）。
struct RootTabView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase

    @State private var selection: AppTab = AppTab.defaultSelection

    var body: some View {
        TabView(selection: $selection) {
            ForEach(AppTab.displayOrder) { tab in
                rootView(for: tab)
                    .tag(tab)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .safeAreaInset(edge: .bottom, spacing: 0) {
            tabBar
                .padding(.horizontal, 14)
                .padding(.top, 6)
                .padding(.bottom, 4)
        }
        .tint(Theme.accent)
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

    // MARK: - 自绘底部栏

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.displayOrder) { tab in
                Button {
                    guard selection != tab else { return }
                    withAnimation(
                        .spring(
                            response: MotionTokens.tabSwitchResponse,
                            dampingFraction: MotionTokens.tabSwitchDamping
                        )
                    ) {
                        selection = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 20, weight: .regular))
                            .scaleEffect(
                                selection == tab
                                    ? MotionTokens.selectedIconScale
                                    : MotionTokens.unselectedIconScale
                            )
                        Text(tab.title)
                            .font(.system(size: 10, weight: selection == tab ? .semibold : .regular))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 7)
                    .padding(.bottom, 3)
                    .foregroundStyle(selection == tab ? Theme.accent : Color.secondary)
                    .contentShape(Rectangle())
                    .animation(
                        .spring(
                            response: MotionTokens.tabSwitchResponse,
                            dampingFraction: MotionTokens.tabSwitchDamping
                        ),
                        value: selection
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(selection == tab ? [.isSelected] : [])
            }
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 2)
        .glassPanel(cornerRadius: 30)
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
