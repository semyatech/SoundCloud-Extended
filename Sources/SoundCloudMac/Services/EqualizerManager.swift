import AVFoundation
import Foundation
import Observation

enum TrackSortOrder: String, CaseIterable, Identifiable {
    case `default`
    case title
    case artist
    case duration
    case popularity

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .default: return L("По умолчанию", lang: lang)
        case .title: return L("По названию", lang: lang)
        case .artist: return L("По исполнителю", lang: lang)
        case .duration: return L("По длительности", lang: lang)
        case .popularity: return L("По популярности", lang: lang)
        }
    }

    func sorted(_ tracks: [SCTrack]) -> [SCTrack] {
        switch self {
        case .default:
            return tracks
        case .title:
            return tracks.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        case .artist:
            return tracks.sorted { $0.user.username.localizedCaseInsensitiveCompare($1.user.username) == .orderedAscending }
        case .duration:
            return tracks.sorted { $0.duration > $1.duration }
        case .popularity:
            return tracks.sorted { ($0.playbackCount ?? 0) > ($1.playbackCount ?? 0) }
        }
    }
}

enum PlaylistSortOrder: String, CaseIterable, Identifiable {
    case `default`
    case title
    case trackCount

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .default: return L("По умолчанию", lang: lang)
        case .title: return L("По названию", lang: lang)
        case .trackCount: return L("По количеству треков", lang: lang)
        }
    }

    func sorted(_ playlists: [SCPlaylist]) -> [SCPlaylist] {
        switch self {
        case .default:
            return playlists
        case .title:
            return playlists.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        case .trackCount:
            return playlists.sorted { ($0.trackCount ?? $0.tracks?.count ?? 0) > ($1.trackCount ?? $1.tracks?.count ?? 0) }
        }
    }
}

enum EqualizerPreset: String, CaseIterable, Identifiable, Codable {
    case flat
    case bassBoost
    case pop
    case rock
    case electronic
    case vocal
    case custom

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .flat: return L("Обычный", lang: lang)
        case .bassBoost: return L("Усиление баса", lang: lang)
        case .pop: return "Pop"
        case .rock: return "Rock"
        case .electronic: return "Electronic"
        case .vocal: return L("Вокал", lang: lang)
        case .custom: return L("Свой", lang: lang)
        }
    }

    var defaultGains: [Double] {
        switch self {
        case .flat: return [0, 0, 0, 0, 0]
        case .bassBoost: return [7.5, 4.5, 0.5, 0.0, 1.5]
        case .pop: return [-1.5, 2.5, 4.5, 3.0, -1.0]
        case .rock: return [5.0, 2.5, -1.5, 3.5, 5.5]
        case .electronic: return [6.5, 4.0, -1.0, 2.5, 5.0]
        case .vocal: return [-3.0, -1.0, 4.5, 5.0, 1.5]
        case .custom: return [0, 0, 0, 0, 0]
        }
    }
}

struct EqualizerConfig: Codable {
    var isEnabled: Bool
    var preset: EqualizerPreset
    var gains: [Double]
}

@Observable
@MainActor
final class EqualizerManager {
    static let shared = EqualizerManager()

    static let frequencies: [Float] = [60, 230, 910, 3600, 14000]
    static let labels: [String] = ["60 Hz", "230 Hz", "910 Hz", "3.6 kHz", "14 kHz"]

    var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: "sc_eq_enabled")
            applyToRegisteredNodes()
        }
    }

    var preset: EqualizerPreset {
        didSet {
            UserDefaults.standard.set(preset.rawValue, forKey: "sc_eq_preset")
            if preset != .custom {
                gains = preset.defaultGains
            }
        }
    }

    var gains: [Double] {
        didSet {
            UserDefaults.standard.set(gains, forKey: "sc_eq_gains")
            applyToRegisteredNodes()
        }
    }

    private weak var activeEQNode: AVAudioUnitEQ?

    private init() {
        self.isEnabled = UserDefaults.standard.bool(forKey: "sc_eq_enabled")
        if let raw = UserDefaults.standard.string(forKey: "sc_eq_preset"),
           let savedPreset = EqualizerPreset(rawValue: raw) {
            self.preset = savedPreset
        } else {
            self.preset = .flat
        }
        if let savedGains = UserDefaults.standard.array(forKey: "sc_eq_gains") as? [Double],
           savedGains.count == 5 {
            self.gains = savedGains
        } else {
            self.gains = [0, 0, 0, 0, 0]
        }
    }

    func setBandGain(_ index: Int, value: Double) {
        guard index >= 0 && index < 5 else { return }
        gains[index] = value
        if preset != .custom {
            preset = .custom
        }
    }

    func reset() {
        preset = .flat
        gains = [0, 0, 0, 0, 0]
    }

    func exportConfig() -> EqualizerConfig {
        EqualizerConfig(isEnabled: isEnabled, preset: preset, gains: gains)
    }

    func importConfig(_ config: EqualizerConfig) {
        let validGains = config.gains.count == 5 ? config.gains : [0, 0, 0, 0, 0]
        self.isEnabled = config.isEnabled
        self.preset = config.preset
        self.gains = validGains
        applyToRegisteredNodes()
    }

    func registerAndApply(to eqNode: AVAudioUnitEQ) {
        self.activeEQNode = eqNode
        configureAndApply(eqNode)
    }

    private func applyToRegisteredNodes() {
        if let activeEQNode {
            configureAndApply(activeEQNode)
        }
    }

    func configureAndApply(_ eqNode: AVAudioUnitEQ) {
        eqNode.bypass = false
        eqNode.globalGain = 0
        for i in 0..<min(eqNode.bands.count, 5) {
            let band = eqNode.bands[i]
            band.filterType = .parametric
            band.frequency = Self.frequencies[i]
            band.bandwidth = 1.2
            band.bypass = false
            band.gain = isEnabled ? Float(gains[i]) : 0
        }
    }
}
