import SwiftUI

/// M0 阶段的占位视图。
///
/// 每个 Tab 在后续里程碑里会被替换成真实界面；
/// 在那之前，用统一的占位保证导航结构和视觉一致性可验证。
struct PlaceholderView: View {
    let title: String
    let systemImage: String
    let message: String

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: systemImage)
                    .font(.system(size: 44, weight: .light))
                    .foregroundStyle(.tint)

                Text(title)
                    .font(.title2.weight(.semibold))

                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle(title)
        }
    }
}

#Preview {
    PlaceholderView(
        title: "首页",
        systemImage: "house",
        message: "今日计划、即将到期与重要摘要会显示在这里。"
    )
}
