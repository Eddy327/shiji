import Foundation

/// 构建标记。
///
/// CI 在编译前会把下面的占位符替换成「提交号 + 构建时间」，
/// 用来在手机上确认当前安装的到底是哪一版。
enum BuildInfo {
    static let stamp = "__BUILD_STAMP__"
}
