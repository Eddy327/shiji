import SwiftUI
import UserNotifications
import UIKit
import ShijiCore

/// 数据与设置。M3 阶段先落地通知权限部分，M6 再补备份与其余偏好。
struct SettingsView: View {
    @State private var status: UNAuthorizationStatus = .notDetermined
    @State private var pendingCount: Int = 0

    var body: some View {
        NavigationStack {
            Form {
                Section("通知") {
                    HStack {
                        Text("通知权限")
                        Spacer()
                        Text(statusText)
                            .foregroundStyle(status == .denied ? Color.red : Color.secondary)
                    }

                    HStack {
                        Text("已排期的提醒")
                        Spacer()
                        Text("\(pendingCount) 条")
                            .foregroundStyle(.secondary)
                    }

                    if status == .denied {
                        Button("去系统设置开启") { openSystemSettings() }
                    } else if status == .notDetermined {
                        Button("申请通知权限") {
                            Task {
                                _ = await NotificationService.shared.requestAuthorization()
                                await refresh()
                            }
                        }
                    }
                }

                Section("关于") {
                    HStack {
                        Text("版本")
                        Spacer()
                        Text("1.0.0").foregroundStyle(.secondary)
                    }
                    Text("所有记录只保存在这台手机上，不需要账号。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("设置")
            .task { await refresh() }
            .refreshable { await refresh() }
        }
    }

    private var statusText: String {
        switch status {
        case .notDetermined: return "未申请"
        case .denied: return "已关闭"
        case .authorized: return "已开启"
        case .provisional: return "临时授权"
        case .ephemeral: return "临时授权"
        @unknown default: return "未知"
        }
    }

    private func refresh() async {
        status = await NotificationService.shared.authorizationStatus()
        pendingCount = await NotificationService.shared.pendingCount()
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

#Preview {
    SettingsView()
}
