import SwiftUI

/// 期限提醒模块。M0 阶段为占位，M3 里程碑实现计划列表与本地通知。
struct DeadlinesView: View {
    var body: some View {
        PlaceholderView(
            title: "期限",
            systemImage: "clock",
            message: "有期限的计划会在这里按紧急程度排列。"
        )
    }
}

#Preview {
    DeadlinesView()
}
