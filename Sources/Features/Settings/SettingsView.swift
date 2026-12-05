import SwiftUI

/// 数据与设置。M0 阶段为占位，M6 里程碑实现备份、恢复与偏好项。
struct SettingsView: View {
    var body: some View {
        PlaceholderView(
            title: "设置",
            systemImage: "gearshape",
            message: "备份、恢复与提醒偏好会放在这里。"
        )
    }
}

#Preview {
    SettingsView()
}
