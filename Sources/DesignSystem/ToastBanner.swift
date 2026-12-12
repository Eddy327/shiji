import SwiftUI

/// 页面内浮层提示。
///
/// 保存、归档这类操作发生在 sheet 关闭的同一瞬间，
/// 此时用 `.alert` 会被系统丢弃（sheet 还在退场），所以改用页面内浮层。
struct ToastBanner: View {
    let text: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.subheadline)

            Text(text)
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.footnote.weight(.semibold))
                    .underline()
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Theme.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 16)
        .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
    }
}

#Preview {
    ToastBanner(text: "已保存到「记录」（底部第 2 个）", actionTitle: "去「记录」") {}
}
