import AppKit
import SwiftUI

enum MenuBarLabelStyle: String, CaseIterable, Identifiable {
    case iconOnly = "iconOnly"
    case trackTitle = "trackTitle"
    case artistAndTrack = "artistAndTrack"

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .iconOnly:
            return L("Только иконка", "Icon only", lang: lang)
        case .trackTitle:
            return L("Название трека", "Track title", lang: lang)
        case .artistAndTrack:
            return L("Исполнитель и трек", "Artist & track", lang: lang)
        }
    }
}

struct MenuBarLabelView: View {
    @Bindable var player: AudioPlayer

    @AppStorage("sc_menubar_label_style") private var labelStyle: MenuBarLabelStyle = .trackTitle
    @AppStorage("sc_menubar_max_chars") private var maxChars: Int = 24

    var body: some View {
        Image(nsImage: makeStatusBarImage())
            .renderingMode(.template)
    }

    private func makeStatusBarImage() -> NSImage {
        let baseConfig = NSImage.SymbolConfiguration(pointSize: 13, weight: .medium)
        let blackConfig = baseConfig.applying(NSImage.SymbolConfiguration(paletteColors: [.black]))
        let symbol = NSImage(systemSymbolName: iconName, accessibilityDescription: "SoundCloud Extended")?
            .withSymbolConfiguration(blackConfig) ?? NSImage(size: NSSize(width: 14, height: 14))

        guard let title = formattedTitle else {
            let templateSymbol = (NSImage(systemSymbolName: iconName, accessibilityDescription: "SoundCloud Extended")?
                .withSymbolConfiguration(baseConfig)) ?? symbol
            templateSymbol.isTemplate = true
            return templateSymbol
        }

        let font = NSFont.menuBarFont(ofSize: 13)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.black
        ]
        let attributedTitle = NSAttributedString(string: title, attributes: attributes)
        let textSize = attributedTitle.size()
        let symbolSize = symbol.size
        let spacing: CGFloat = 5
        let height: CGFloat = 18
        let totalWidth = ceil(symbolSize.width + spacing + textSize.width)

        let image = NSImage(size: NSSize(width: totalWidth, height: height), flipped: false) { _ in
            let symbolRect = NSRect(
                x: 0,
                y: (height - symbolSize.height) / 2,
                width: symbolSize.width,
                height: symbolSize.height
            )
            symbol.draw(in: symbolRect)
            let textY = (height - textSize.height) / 2
            attributedTitle.draw(at: NSPoint(x: symbolSize.width + spacing, y: textY))
            return true
        }
        image.isTemplate = true
        return image
    }

    private var iconName: String {
        if player.isPlaying {
            return "waveform"
        }
        return player.currentTrack == nil ? "music.note" : "pause.circle"
    }

    private var formattedTitle: String? {
        guard labelStyle != .iconOnly, let track = player.currentTrack else { return nil }
        let raw: String
        switch labelStyle {
        case .iconOnly:
            return nil
        case .trackTitle:
            raw = track.title
        case .artistAndTrack:
            raw = "\(track.user.username) — \(track.title)"
        }
        let limit = max(8, maxChars)
        if raw.count <= limit {
            return raw
        }
        return String(raw.prefix(limit - 1)).trimmingCharacters(in: .whitespaces) + "…"
    }
}

struct MenuBarMiniPlayerView: View {
    @Bindable var player: AudioPlayer

    @Environment(\.openWindow) private var openWindow
    @AppStorage("sc_app_language") private var selectedLanguage: AppLanguage = .ru
    @AppStorage("sc_menubar_show_artwork") private var showArtwork: Bool = true
    @AppStorage("sc_menubar_show_progress") private var showProgress: Bool = true
    @AppStorage("sc_menubar_show_volume") private var showVolume: Bool = true

    @State private var isDraggingProgress = false
    @State private var draggedTime: TimeInterval = 0
    @State private var previousVolume: Float = 0.8

    var body: some View {
        VStack(spacing: 14) {
            if let track = player.currentTrack {
                activePlayerContent(for: track)
            } else {
                emptyStateContent
            }

            Divider()

            footerRow
        }
        .padding(14)
        .frame(width: 316)
    }

    private func activePlayerContent(for track: SCTrack) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                if showArtwork {
                    CachedAsyncImage(url: track.highResArtworkURL) {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.secondary.opacity(0.18))
                            .overlay {
                                Image(systemName: "music.note")
                                    .font(.headline)
                                    .foregroundStyle(.secondary)
                            }
                    }
                    .frame(width: 50, height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(track.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)

                    Text(track.user.username)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Button {
                    openMainWindow()
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 26, height: 26)
                        .background(Color.primary.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)
                .help(L("Открыть окно", "Open window", lang: selectedLanguage))
            }

            if showProgress {
                progressSection(for: track)
            }

            transportControls

            if showVolume {
                volumeSection
            }
        }
    }

    private var emptyStateContent: some View {
        VStack(spacing: 10) {
            Image(systemName: "music.note.list")
                .font(.system(size: 28))
                .foregroundStyle(.secondary)

            Text(L("Ничего не воспроизводится", "Nothing playing", lang: selectedLanguage))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            Button {
                openMainWindow()
            } label: {
                Text(L("Открыть SoundCloud Extended", "Open SoundCloud Extended", lang: selectedLanguage))
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
    }

    private func progressSection(for track: SCTrack) -> some View {
        let totalDuration = max(1, max(player.duration, track.durationSeconds))
        let displayedTime = min(totalDuration, max(0, isDraggingProgress ? draggedTime : player.currentTime))
        let remainingTime = max(0, totalDuration - displayedTime)
        let progress = displayedTime / totalDuration

        return VStack(spacing: 4) {
            GeometryReader { geo in
                let width = max(1, geo.size.width)
                let fillWidth = max(0, min(width, width * progress))

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.14))
                        .frame(height: 4)

                    Capsule()
                        .fill(Color.accentColor)
                        .frame(width: max(4, fillWidth), height: 4)

                    Circle()
                        .fill(Color.primary)
                        .frame(width: isDraggingProgress ? 12 : 9, height: isDraggingProgress ? 12 : 9)
                        .shadow(color: .black.opacity(0.22), radius: 2, y: 1)
                        .offset(x: max(0, min(width - 10, fillWidth - 5)))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { drag in
                            isDraggingProgress = true
                            let ratio = min(1, max(0, drag.location.x / width))
                            draggedTime = totalDuration * ratio
                        }
                        .onEnded { drag in
                            let ratio = min(1, max(0, drag.location.x / width))
                            let finalTime = totalDuration * ratio
                            isDraggingProgress = false
                            player.seek(to: finalTime)
                        }
                )
            }
            .frame(height: 16)

            HStack {
                Text(formatTime(displayedTime))
                Spacer()
                Text("-\(formatTime(remainingTime))")
            }
            .font(.caption2.monospacedDigit())
            .foregroundStyle(.secondary)
        }
    }

    private var transportControls: some View {
        HStack(spacing: 18) {
            Button {
                player.toggleShuffle()
            } label: {
                Image(systemName: "shuffle")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(player.isShuffleEnabled ? Color.accentColor : Color.secondary)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .help(L("Перемешать", lang: selectedLanguage))

            Button {
                player.playPrevious()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(player.canGoPrevious ? Color.primary : Color.secondary.opacity(0.45))
                    .frame(width: 32, height: 32)
            }
            .buttonStyle(.plain)
            .disabled(!player.canGoPrevious)

            Button {
                player.togglePlayPause()
            } label: {
                if player.isLoadingTrack {
                    ProgressView()
                        .controlSize(.small)
                        .frame(width: 38, height: 38)
                } else {
                    Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(Color.primary)
                        .frame(width: 38, height: 38)
                }
            }
            .buttonStyle(.plain)

            Button {
                player.playNext()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(player.canGoNext ? Color.primary : Color.secondary.opacity(0.45))
                    .frame(width: 32, height: 32)
            }
            .buttonStyle(.plain)
            .disabled(!player.canGoNext)

            Button {
                player.cycleRepeatMode()
            } label: {
                let isActive = player.repeatMode != .off
                Image(systemName: player.repeatMode == .one ? "repeat.1" : "repeat")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isActive ? Color.accentColor : Color.secondary)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .help(L(player.repeatMode == .one ? "Повтор трека" : (player.repeatMode == .all ? "Повтор очереди" : "Повтор выключен"), lang: selectedLanguage))
        }
    }

    private var volumeSection: some View {
        HStack(spacing: 8) {
            Button {
                if player.volume > 0.01 {
                    previousVolume = player.volume
                    player.volume = 0
                } else {
                    player.volume = max(0.25, previousVolume)
                }
            } label: {
                Image(systemName: player.volume == 0 ? "speaker.slash.fill" : "speaker.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)

            Slider(value: $player.volume, in: 0...1)
                .controlSize(.small)

            Image(systemName: "speaker.wave.2.fill")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
    }

    private var footerRow: some View {
        HStack {
            Button {
                openMainWindow()
            } label: {
                Label(L("Открыть приложение", "Open App", lang: selectedLanguage), systemImage: "macwindow")
                    .font(.caption.weight(.medium))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)

            Spacer()

            Button {
                NSApp.terminate(nil)
            } label: {
                Label(L("Выйти", "Quit", lang: selectedLanguage), systemImage: "power")
                    .font(.caption.weight(.medium))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
        }
    }

    private func openMainWindow() {
        NSApp.activate(ignoringOtherApps: true)
        if let existing = NSApp.windows.first(where: {
            $0.canBecomeMain && ($0.isVisible || $0.isMiniaturized)
        }) {
            if existing.isMiniaturized {
                existing.deminiaturize(nil)
            }
            existing.makeKeyAndOrderFront(nil)
        } else {
            openWindow(id: "main")
        }
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
