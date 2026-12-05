import Foundation

/// 一个待打包的文件。
public struct ZipEntry: Equatable, Sendable {
    public let name: String
    public let data: Data

    public init(name: String, data: Data) {
        self.name = name
        self.data = data
    }
}

/// 极简 ZIP 写入器（仅存储模式，不压缩）。
///
/// iOS 没有公开的打包 API，而备份格式要求是可被系统解压的 zip（PRD §7.3）。
/// 采用「stored」方式：体积略大，但格式标准、实现可控、无第三方依赖。
public enum ZipWriter {

    /// 固定时间戳（2020-01-01 00:00），保证相同输入产出相同字节。
    private static let dosTime: UInt16 = 0
    private static let dosDate: UInt16 = 0x5021

    public static func archive(_ entries: [ZipEntry]) -> Data {
        var local = Data()
        var central = Data()
        var count: UInt16 = 0

        for entry in entries {
            let nameData = Data(entry.name.utf8)
            let crc = crc32(entry.data)
            let size = UInt32(entry.data.count)
            let offset = UInt32(local.count)

            local.append(le32(0x0403_4B50))
            local.append(le16(20))
            local.append(le16(0x0800)) // UTF-8 文件名
            local.append(le16(0))      // stored
            local.append(le16(dosTime))
            local.append(le16(dosDate))
            local.append(le32(crc))
            local.append(le32(size))
            local.append(le32(size))
            local.append(le16(UInt16(nameData.count)))
            local.append(le16(0))
            local.append(nameData)
            local.append(entry.data)

            central.append(le32(0x0201_4B50))
            central.append(le16(20))
            central.append(le16(20))
            central.append(le16(0x0800))
            central.append(le16(0))
            central.append(le16(dosTime))
            central.append(le16(dosDate))
            central.append(le32(crc))
            central.append(le32(size))
            central.append(le32(size))
            central.append(le16(UInt16(nameData.count)))
            central.append(le16(0))
            central.append(le16(0))
            central.append(le16(0))
            central.append(le16(0))
            central.append(le32(0))
            central.append(le32(offset))
            central.append(nameData)

            count += 1
        }

        var output = local
        let centralOffset = UInt32(output.count)
        output.append(central)
        let centralSize = UInt32(central.count)

        output.append(le32(0x0605_4B50))
        output.append(le16(0))
        output.append(le16(0))
        output.append(le16(count))
        output.append(le16(count))
        output.append(le32(centralSize))
        output.append(le32(centralOffset))
        output.append(le16(0))

        return output
    }

    // MARK: - CRC32

    private static let crcTable: [UInt32] = (0..<256).map { index -> UInt32 in
        var value = UInt32(index)
        for _ in 0..<8 {
            value = (value & 1) != 0 ? (0xEDB8_8320 ^ (value >> 1)) : (value >> 1)
        }
        return value
    }

    public static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFF_FFFF
        for byte in data {
            crc = crcTable[Int((crc ^ UInt32(byte)) & 0xFF)] ^ (crc >> 8)
        }
        return crc ^ 0xFFFF_FFFF
    }

    // MARK: - 小端编码

    private static func le16(_ value: UInt16) -> Data {
        Data([UInt8(value & 0xFF), UInt8((value >> 8) & 0xFF)])
    }

    private static func le32(_ value: UInt32) -> Data {
        Data([
            UInt8(value & 0xFF),
            UInt8((value >> 8) & 0xFF),
            UInt8((value >> 16) & 0xFF),
            UInt8((value >> 24) & 0xFF)
        ])
    }
}
