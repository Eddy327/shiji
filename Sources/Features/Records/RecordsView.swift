import SwiftUI

/// 记录模块。M0 阶段为占位，M2 里程碑实现列表、编辑、图片与搜索。
struct RecordsView: View {
    var body: some View {
        PlaceholderView(
            title: "记录",
            systemImage: "square.and.pencil",
            message: "随手记下的文字和图片会出现在这里。"
        )
    }
}

#Preview {
    RecordsView()
}
