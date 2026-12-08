import AppKit
import Foundation
import Observation

enum KeybindAction: String, CaseIterable, Identifiable, Codable {
    case playPause
    case nextTrack
    case previousTrack
    case toggleLike
    case toggleShuffle
    case cycleRepeat
    case toggleFullPlayer
    case volumeUp
    case volumeDown
    case toggleMute
    case openHome
    case openSearch
    case openLibrary
    case openProfile
    case openQueue
    case openSettings

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .playPause: return L("Воспроизведение / Пауза", lang: lang)
        case .nextTrack: return L("Следующий трек", lang: lang)
        case .previousTrack: return L("Предыдущий трек", lang: lang)
        case .toggleLike: return L("Лайк текущего трека", lang: lang)
        case .toggleShuffle: return L("Перемешать", lang: lang)
        case .cycleRepeat: return L("Повтор", lang: lang)
        case .toggleFullPlayer: return L("Развернуть / Свернуть плеер", lang: lang)
        case .volumeUp: return L("Увеличить громкость", lang: lang)
        case .volumeDown: return L("Уменьшить громкость", lang: lang)
        case .toggleMute: return L("Выключить / Включить звук", lang: lang)
        case .openHome: return L("Открыть Главную", lang: lang)
        case .openSearch: return L("Открыть Поиск", lang: lang)
        case .openLibrary: return L("Открыть Библиотеку", lang: lang)
        case .openProfile: return L("Открыть Профиль", lang: lang)
        case .openQueue: return L("Открыть Очередь", lang: lang)
        case .openSettings: return L("Открыть Настройки", lang: lang)
        }
    }
}

struct KeybindShortcut: Codable, Equatable, Sendable {
    let keyCode: UInt16
    let modifiersRaw: UInt
    let keyLabel: String

    var modifiers: NSEvent.ModifierFlags {
        NSEvent.ModifierFlags(rawValue: modifiersRaw).intersection([.command, .option, .control, .shift])
    }

    var displayString: String {
        var parts = ""
        let flags = modifiers
        if flags.contains(.control) { parts += "⌃" }
        if flags.contains(.option) { parts += "⌥" }
        if flags.contains(.shift) { parts += "⇧" }
        if flags.contains(.command) { parts += "⌘" }
        parts += keyLabel
        return parts
    }

    func matches(_ event: NSEvent) -> Bool {
        let eventFlags = event.modifierFlags.intersection([.command, .option, .control, .shift])
        return event.keyCode == keyCode && eventFlags == modifiers
    }

    static func from(event: NSEvent) -> KeybindShortcut? {
        let code = event.keyCode
        // Ignore modifier-only keys & Esc (53)
        let ignored: Set<UInt16> = [53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63]
        guard !ignored.contains(code) else { return nil }
        let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
        let label = labelForKeyCode(code, characters: event.charactersIgnoringModifiers)
        return KeybindShortcut(keyCode: code, modifiersRaw: flags.rawValue, keyLabel: label)
    }

    private static func labelForKeyCode(_ code: UInt16, characters: String?) -> String {
        switch code {
        case 49: return "Space"
        case 36: return "↩"
        case 48: return "⇥"
        case 51: return "⌫"
        case 123: return "←"
        case 124: return "→"
        case 125: return "↓"
        case 126: return "↑"
        default:
            if let ch = characters?.trimmingCharacters(in: .whitespacesAndNewlines), !ch.isEmpty {
                return ch.uppercased()
            }
            return "#\(code)"
        }
    }
}

@Observable
@MainActor
final class KeybindManager {
    static let shared = KeybindManager()

    private let storageKey = "sc_custom_keybinds_v1"
    var bindings: [KeybindAction: KeybindShortcut] = [:]
    var recordingAction: KeybindAction?

    private init() {
        load()
    }

    func setShortcut(_ shortcut: KeybindShortcut?, for action: KeybindAction) {
        if let shortcut {
            // Remove duplicate binding from any other action
            for (existingAction, existingShortcut) in bindings where existingAction != action && existingShortcut == shortcut {
                bindings.removeValue(forKey: existingAction)
            }
            bindings[action] = shortcut
        } else {
            bindings.removeValue(forKey: action)
        }
        save()
    }

    func resetDefaults() {
        bindings = Self.defaultBindings
        save()
    }

    func exportBindings() -> [String: KeybindShortcut] {
        Dictionary(uniqueKeysWithValues: bindings.map { ($0.key.rawValue, $0.value) })
    }

    func importBindings(_ raw: [String: KeybindShortcut]) {
        var mapped: [KeybindAction: KeybindShortcut] = [:]
        for (k, v) in raw {
            if let action = KeybindAction(rawValue: k) {
                mapped[action] = v
            }
        }
        bindings = mapped
        save()
    }

    func action(for event: NSEvent) -> KeybindAction? {
        for (action, shortcut) in bindings where shortcut.matches(event) {
            return action
        }
        return nil
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([String: KeybindShortcut].self, from: data) else {
            bindings = Self.defaultBindings
            return
        }
        var mapped: [KeybindAction: KeybindShortcut] = [:]
        for (k, v) in decoded {
            if let action = KeybindAction(rawValue: k) {
                mapped[action] = v
            }
        }
        bindings = mapped
    }

    private func save() {
        let raw = Dictionary(uniqueKeysWithValues: bindings.map { ($0.key.rawValue, $0.value) })
        if let data = try? JSONEncoder().encode(raw) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private static let defaultBindings: [KeybindAction: KeybindShortcut] = [
        .playPause: KeybindShortcut(keyCode: 49, modifiersRaw: 0, keyLabel: "Space"),
        .nextTrack: KeybindShortcut(keyCode: 124, modifiersRaw: NSEvent.ModifierFlags.command.rawValue, keyLabel: "→"),
        .previousTrack: KeybindShortcut(keyCode: 123, modifiersRaw: NSEvent.ModifierFlags.command.rawValue, keyLabel: "←"),
        .openSearch: KeybindShortcut(keyCode: 3, modifiersRaw: NSEvent.ModifierFlags.command.rawValue, keyLabel: "F")
    ]
}
