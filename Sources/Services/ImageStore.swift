import Foundation
import UIKit

/// 图片的落盘与读取。
///
/// 图片不存进数据库，只存文件名；真实文件放在 Documents/Images 下，
/// 这样数据库保持轻量，备份时也能整目录打包（PRD §7.1）。
enum ImageStore {
    static let directoryName = "Images"

    static var directoryURL: URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documents.appendingPathComponent(directoryName, isDirectory: true)
    }

    /// 确保图片目录存在。
    static func ensureDirectory() {
        let url = directoryURL
        guard !FileManager.default.fileExists(atPath: url.path) else { return }
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    /// 保存一张图片，返回生成的文件名。
    /// 长边压到 2048、JPEG 质量 0.8，避免单张图片过大。
    static func save(_ image: UIImage) -> String? {
        ensureDirectory()
        guard let data = compress(image) else { return nil }
        let fileName = "\(UUID().uuidString).jpg"
        let url = directoryURL.appendingPathComponent(fileName)
        do {
            try data.write(to: url, options: .atomic)
            return fileName
        } catch {
            return nil
        }
    }

    /// 读取图片。
    static func load(_ fileName: String) -> UIImage? {
        let url = directoryURL.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    /// 删除图片文件。删除失败不视为错误（文件可能已不存在）。
    static func delete(_ fileName: String) {
        let url = directoryURL.appendingPathComponent(fileName)
        try? FileManager.default.removeItem(at: url)
    }

    /// 删除多张图片。
    static func delete(_ fileNames: [String]) {
        for name in fileNames { delete(name) }
    }

    // MARK: - 压缩

    private static func compress(_ image: UIImage, maxEdge: CGFloat = 2048, quality: CGFloat = 0.8) -> Data? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }

        let longest = max(size.width, size.height)
        let target: UIImage
        if longest <= maxEdge {
            target = image
        } else {
            let scale = maxEdge / longest
            let newSize = CGSize(width: size.width * scale, height: size.height * scale)
            let renderer = UIGraphicsImageRenderer(size: newSize)
            target = renderer.image { _ in
                image.draw(in: CGRect(origin: .zero, size: newSize))
            }
        }
        return target.jpegData(compressionQuality: quality)
    }
}
