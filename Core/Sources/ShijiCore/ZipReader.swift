import Foundation

public enum ZipReaderError: Error, Equatable {
    case invalidFormat
    case unsupportedCompression
}

extension ZipReaderError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidFormat: return "压缩包格式不正确"
        case .unsupportedCompression: return "压缩包使用了不支持的压缩方式"
        }
    }
}

/// 与 `ZipWriter` 配套的读取器，只支持「存储」模式的 zip。
///
/// 拾记自己导出的备份就是这种格式；同时也能读出系统工具用 -0 参数打出的包。
public enum ZipReader {

    public static func read(_ data: Data) throws -> [ZipEntry] {
        var entries: [ZipEntry] = []
        var offset = 0

        while offset + 30 <= data.count {
            let signature = u32(data, offset)
            if signature == 0x0201_4B50 { break }        // 到达中央目录
            guard signature == 0x0403_4B50 else { break } // 不是本地文件头

            let method = u16(data, offset + 8)
            guard method == 0 else { throw ZipReaderError.unsupportedCompression }

            let crc = u32(data, offset + 14)
            let compressedSize = Int(u32(data, offset + 18))
            let uncompressedSize = Int(u32(data, offset + 22))
            let nameLength = Int(u16(data, offset + 26))
            let extraLength = Int(u16(data, offset + 28))

            let nameStart = offset + 30
            guard nameStart + nameLength <= data.count else { throw ZipReaderError.invalidFormat }
            let nameData = data.subdata(in: nameStart..<(nameStart + nameLength))
            let name = String(decoding: nameData, as: UTF8.self)

            let payloadStart = nameStart + nameLength + extraLength
            guard payloadStart + compressedSize <= data.count else { throw ZipReaderError.invalidFormat }
            let payload = data.subdata(in: payloadStart..<(payloadStart + compressedSize))

            guard compressedSize == uncompressedSize else { throw ZipReaderError.unsupportedCompression }
            guard ZipWriter.crc32(payload) == crc else { throw ZipReaderError.invalidFormat }

            entries.append(ZipEntry(name: name, data: payload))
            offset = payloadStart + compressedSize
        }

        guard !entries.isEmpty else { throw ZipReaderError.invalidFormat }
        return entries
    }

    private static func u16(_ data: Data, _ offset: Int) -> UInt16 {
        guard offset + 1 < data.count else { return 0 }
        return UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
    }

    private static func u32(_ data: Data, _ offset: Int) -> UInt32 {
        guard offset + 3 < data.count else { return 0 }
        return UInt32(data[offset])
            | (UInt32(data[offset + 1]) << 8)
            | (UInt32(data[offset + 2]) << 16)
            | (UInt32(data[offset + 3]) << 24)
    }
}
