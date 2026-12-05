import SwiftUI
import SwiftData
import ShijiCore

@main
struct ShijiApp: App {
    private let container: ModelContainer

    @AppStorage(SettingsKey.appearance) private var appearanceRaw = AppAppearance.system.rawValue

    init() {
        do {
            container = try DataStore.makeContainer()
        } catch {
            fatalError("无法初始化本地数据库：\(error)")
        }
    }

    private var preferredColorScheme: ColorScheme? {
        switch AppAppearance(rawValue: appearanceRaw) ?? .system {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .preferredColorScheme(preferredColorScheme)
        }
        .modelContainer(container)
    }
}
