import SwiftUI
import SwiftData
import ShijiCore

@main
struct ShijiApp: App {
    private let container: ModelContainer

    init() {
        do {
            container = try DataStore.makeContainer()
        } catch {
            fatalError("无法初始化本地数据库：\(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
        }
        .modelContainer(container)
    }
}
