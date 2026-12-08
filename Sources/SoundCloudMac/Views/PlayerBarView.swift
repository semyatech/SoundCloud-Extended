import SwiftUI

struct PlayerBarView: View {
    @Bindable var player: AudioPlayer
    var language: AppLanguage = .ru
    var isQueueActive: Bool = false
    var isLiked: Bool = false
    var isReposted: Bool = false
    var isLoggedIn: Bool = false
    var isDownloading: Bool = false
    var onToggleLike: ((SCTrack) -> Void)? = nil
    var onToggleRepost: ((SCTrack) -> Void)? = nil
    var onDownload: ((SCTrack) -> Void)? = nil
    var onExpandPlayer: (() -> Void)? = nil
    var onToggleQueue: (() -> Void)? = nil
    var onOpenComments: ((SCTrack) -> Void)? = nil
    var onSelectArtist: ((Int) -> Void)? = nil
    var onStartRadio: ((SCTrack) -> Void)? = nil

    @State private var isDraggingSlider = false
    @State private var sliderTime: TimeInterval = 0
    @State private var waveformSamples: [Float] = []

    var body: some View {
        HStack(spacing: 12) {
            trackInfo
                .frame(minWidth: 130, idealWidth: 210, maxWidth: 230, alignment: .leading)
                .clipped()

            VStack(spacing: 4) {
                controls
                progressBar
            }
            .frame(minWidth: 160, maxWidth: .infinity)
            .layoutPriority(1)

            HStack(spacing: 8) {
                volumeControl

                if let track = player.currentTrack, let onToggleLike {
                    Button {
                        onToggleLike(track)
                    } label: {
                        Image(systemName: isLiked ? "heart.fill" : "heart")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(isLiked ? Color.pink : Color.primary)
                            .frame(width: 30, height: 30)
                            .background(Color.primary.opacity(0.12), in: .circle)
                    }
                    .buttonStyle(.plain)
                    .contentShape(.circle)
                    .help(isLiked ? "Убрать из избранного" : "Добавить в избранное")
                }

                if let track = player.currentTrack {
                    Menu {
                        if let onStartRadio {
                            Button {
                                onStartRadio(track)
                            } label: {
                                Label(L("Запустить радио по треку", "Start track radio", lang: language), systemImage: "dot.radiowaves.left.and.right")
                            }
                            Divider()
                        }

                        if let onToggleRepost {
                            Button {
                                onToggleRepost(track)
                            } label: {
                                Label(
                                    L(isReposted ? "Убрать репост" : "Репостнуть", lang: language),
                                    systemImage: "arrow.2.squarepath"
                                )
                            }
                        }

                        if let onOpenComments {
                            Button {
                                onOpenComments(track)
                            } label: {
                                Label(L("Комментарии", lang: language), systemImage: "bubble.left.and.bubble.right")
                            }
                        }

                        if let onDownload {
                            Button {
                                onDownload(track)
                            } label: {
                                Label(
                                    L(isDownloading ? "Скачивание..." : "Скачать MP3 в Загрузки", lang: language),
                                    systemImage: "arrow.down.circle"
                                )
                            }
                            .disabled(isDownloading)
                        }

                        if let onSelectArtist {
                            Button {
                                onSelectArtist(track.user.id)
                            } label: {
                                Label(L("Профиль исполнителя", lang: language), systemImage: "person.crop.circle")
                            }
                        }

                        if let shareURL = track.permalinkURL.flatMap(URL.init(string:)) {
                            Divider()
                            ShareLink(item: shareURL) {
                                Label(L("Поделиться", lang: language), systemImage: "square.and.arrow.up")
                            }
                        }
                    } label: {
                        Group {
                            if isDownloading {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Image(systemName: "ellipsis")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.primary)
                            }
                        }
                        .frame(width: 30, height: 30)
                        .background(Color.primary.opacity(0.12), in: .circle)
                        .contentShape(.circle)
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .fixedSize()
                    .contentShape(.circle)
                    .help("Действия с треком")
                }

                if let onToggleQueue {
                    Button(action: onToggleQueue) {
                        Image(systemName: "list.bullet")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(isQueueActive ? Color.accentColor : Color.primary)
                            .frame(width: 30, height: 30)
                            .background(
                                isQueueActive ? Color.accentColor.opacity(0.24) : Color.primary.opacity(0.12),
                                in: .circle
                            )
                    }
                    .buttonStyle(.plain)
                    .contentShape(.circle)
                    .help("Очередь воспроизведения")
                }
            }
            .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity)
        .frame(height: 76)
        .adaptiveGlass(in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 20, y: 8)
        .task(id: player.currentTrack?.id) {
            waveformSamples = []
            guard let track = player.currentTrack else { return }
            let samples = await SoundCloudAPI.shared.fetchWaveform(for: track)
            if !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.4)) {
                    waveformSamples = samples
                }
            }
        }
    }

    @ViewBuilder
    private var trackInfo: some View {
        if let track = player.currentTrack {
            HStack(spacing: 10) {
                Button {
                    onExpandPlayer?()
                } label: {
                    AsyncImage(url: track.smallArtworkURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        default:
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.secondary.opacity(0.2))
                                .overlay {
                                    Image(systemName: "music.note")
                                        .foregroundStyle(.secondary)
                                }
                        }
                    }
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
                }
                .buttonStyle(.plain)
                .help("Развернуть плеер")

                VStack(alignment: .leading, spacing: 2) {
                    Text(track.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)

                    Button {
                        onSelectArtist?(track.user.id)
                    } label: {
                        Text(track.user.username)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .buttonStyle(.plain)
                }
            }
        } else {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.secondary.opacity(0.15))
                    .frame(width: 44, height: 44)
                    .overlay {
                        Image(systemName: "waveform")
                            .foregroundStyle(.secondary)
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Не воспроизводится", lang: language))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text(L("Выберите трек", lang: language))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 14) {
            Button {
                player.toggleShuffle()
            } label: {
                VStack(spacing: 1) {
                    Image(systemName: "shuffle")
                        .font(.system(size: 12, weight: .semibold))
                    if player.isShuffleEnabled {
                        Circle()
                            .fill(Color.accentColor)
                            .frame(width: 4, height: 4)
                    }
                }
                .foregroundStyle(player.isShuffleEnabled ? Color.accentColor : Color.secondary)
                .frame(width: 30, height: 30)
                .background(
                    player.isShuffleEnabled ? Color.accentColor.opacity(0.22) : Color.clear,
                    in: .circle
                )
            }
            .buttonStyle(.plain)
            .contentShape(.circle)
            .help("Перемешать")

            Button {
                player.playPrevious()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)
            .contentShape(.circle)
            .disabled(!player.canGoPrevious)

            Button {
                player.togglePlayPause()
            } label: {
                if player.isLoadingTrack {
                    ProgressView()
                        .controlSize(.small)
                        .frame(width: 36, height: 36)
                } else {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 17, weight: .bold))
                        .frame(width: 36, height: 36)
                        .background(Color.accentColor.opacity(0.18), in: .circle)
                        .foregroundStyle(player.currentTrack == nil ? Color.secondary : Color.primary)
                }
            }
            .buttonStyle(.plain)
            .contentShape(.circle)
            .disabled(player.currentTrack == nil)

            Button {
                player.playNext()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)
            .contentShape(.circle)
            .disabled(!player.canGoNext)

            Button {
                player.cycleRepeatMode()
            } label: {
                let repeatColor: Color = player.repeatMode == .one ? .orange : (player.repeatMode == .all ? .accentColor : .secondary)
                VStack(spacing: 1) {
                    Image(systemName: player.repeatMode == .one ? "repeat.1" : "repeat")
                        .font(.system(size: 12, weight: .semibold))
                    if player.repeatMode != .off {
                        Circle()
                            .fill(repeatColor)
                            .frame(width: 4, height: 4)
                    }
                }
                .foregroundStyle(repeatColor)
                .frame(width: 30, height: 30)
                .background(
                    player.repeatMode != .off ? repeatColor.opacity(0.22) : Color.clear,
                    in: .circle
                )
            }
            .buttonStyle(.plain)
            .contentShape(.circle)
            .help(repeatHelpText)
        }
    }

    private var repeatHelpText: String {
        switch player.repeatMode {
        case .off: return L("Повтор выключен", lang: language)
        case .all: return L("Повтор очереди", lang: language)
        case .one: return L("Повтор трека", lang: language)
        }
    }

    private var progressBar: some View {
        HStack(spacing: 8) {
            Text(formatTime(isDraggingSlider ? sliderTime : player.currentTime))
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .trailing)

            WaveformSeekBar(
                samples: waveformSamples,
                currentTime: player.currentTime,
                duration: max(player.duration, player.currentTrack?.durationSeconds ?? 0),
                accent: Color.accentColor,
                isPlaying: player.isPlaying,
                barHeight: 22,
                barWidth: 2,
                barSpacing: 1.5,
                onScrubChanged: { time in
                    isDraggingSlider = true
                    sliderTime = time
                },
                onScrubEnded: { time in
                    isDraggingSlider = false
                    player.seek(to: time)
                }
            )
            .frame(height: 22)
            .animation(.easeInOut(duration: 0.35), value: waveformSamples.count)
            .disabled(player.currentTrack == nil)

            Text(formatTime(player.duration))
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .leading)
        }
    }

    private var volumeControl: some View {
        HStack(spacing: 6) {
            Image(systemName: player.volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                .font(.caption)
                .foregroundStyle(.secondary)
            Slider(value: $player.volume, in: 0...1)
                .controlSize(.small)
                .frame(width: 64)
        }
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        let mins = total / 60
        let secs = total % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
