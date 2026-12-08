import AppKit
import Foundation
import UniformTypeIdentifiers

struct FullSettingsBackup: Codable {
    let version: Int
    let theme: String
    let layoutStyle: String
    let language: String
    let glassAmount: Double
    let iconStyle: String
    let iconTint: String
    let isIconLiquidGlass: Bool
    let equalizer: EqualizerConfig
    let keybinds: [String: KeybindShortcut]
    let oauthToken: String?
    let customClientID: String?
}

@MainActor
enum ConfigBackupManager {
    static func exportJSON<T: Encodable>(_ value: T, defaultFilename: String) -> Bool {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = defaultFilename
        guard panel.runModal() == .OK, let url = panel.url else { return false }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(value) else { return false }
        do {
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    static func importJSON<T: Decodable>(_ type: T.Type) -> T? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url,
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}
