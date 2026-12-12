import Foundation

/// 记录编辑页里「加图片」的可用性规则。
///
/// 视图只负责展示，能不能从相册选、能不能拍照由这里决定，便于测试。
public enum ImageSourcePolicy {

    /// 单条记录最多几张图（PRD §5.1）。
    public static var maxImages: Int { ContentLimits.entryImagesMax }

    /// 还能再加几张，永不为负。
    public static func remainingSlots(current: Int) -> Int {
        max(0, maxImages - max(0, current))
    }

    /// 还能不能从相册添加。
    public static func canPickFromLibrary(current: Int) -> Bool {
        remainingSlots(current: current) > 0
    }

    /// 还能不能拍照：既要还有空位，也要设备有相机。
    public static func canTakePhoto(current: Int, cameraAvailable: Bool) -> Bool {
        cameraAvailable && remainingSlots(current: current) > 0
    }

    /// 本次最多能选几张，用于 PhotosPicker 的 maxSelectionCount。
    public static func selectionLimit(current: Int) -> Int {
        max(1, remainingSlots(current: current))
    }
}
