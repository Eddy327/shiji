import Foundation
import SwiftData

/// 数据层的统一入口：建库、种子数据。
enum DataStore {
    static let schema = Schema([
        Entry.self,
        Tag.self,
        Plan.self,
        Summary.self
    ])

    /// 建立本地数据库容器。`cloudKitDatabase: .none` 确保数据只在本机，不尝试同步 iCloud。
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    /// 首次启动时写入默认标签（工作 / 生活 / 想法），避免用户面对空标签列表。
    /// 已有标签时什么都不做。
    static func seedDefaultTagsIfNeeded(_ context: ModelContext) {
        let descriptor = FetchDescriptor<Tag>()
        let existingCount = (try? context.fetchCount(descriptor)) ?? 0
        guard existingCount == 0 else { return }

        let defaults: [(name: String, hex: String)] = [
            ("工作", "F2994A"),
            ("生活", "27AE60"),
            ("想法", "2D9CDB")
        ]
        for item in defaults {
            context.insert(Tag(name: item.name, colorHex: item.hex))
        }
        try? context.save()
    }
}
