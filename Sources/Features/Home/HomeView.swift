import SwiftUI

/// 首页总览。M0 阶段为占位，M5 里程碑实现三个板块。
struct HomeView: View {
    var body: some View {
        PlaceholderView(
            title: "首页",
            systemImage: "house",
            message: "今日计划、即将到期与重要摘要会显示在这里。"
        )
    }
}

#Preview {
    HomeView()
}
