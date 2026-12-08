import AppKit
import SwiftUI

struct NowPlayingFullView: View {
    @Bindable var player: AudioPlayer
    var language: AppLanguage = .ru
    let isLiked: Bool
    var isReposted: Bool = false
    let isLoggedIn: Bool
    var isDownloading: Bool = false
    let onToggleLike: (SCTrack) -> Void
    var onToggleRepost: ((SCTrack) -> Void)? = nil
    var onDownload: ((SCTrack) -> Void)? = nil
    let onSelectArtist: (Int) -> Void
    let onOpenComments: (SCTrack) -> Void
    let onClose: () -> Void

    @State private var isDraggingSlider = false
    @State private var sliderTime: TimeInterval = 0
    @State private var primaryColor: Color = Color(red: 0.16, green: 0.18, blue: 0.28)
    @State private var secondaryColor: Color = Color(red: 0.42, green: 0.24, blue: 0.52)
    @State private var tertiaryColor: Color = Color(red: 0.24, green: 0.34, blue: 0.46)
    @State private var quaternaryColor: Color = Color(red: 0.08, green: 0.09, blue: 0.14)
    @State private var waveformSamples: [Float] = []

    private let sliderAccentColor = Color(red: 0.98, green: 0.17, blue: 0.34)

    var body: some View {
        GeometryReader { geo in
            let availW = geo.size.width
            let availH = geo.size.height
            let isCompactHeight = availH < 660
            let isCompactWidth = availW < 540
            let topPadding = min(38, max(16, availH * 0.045))
            let contentSpacing = min(22, max(10, availH * 0.024))
            let horizontalPadding = min(32, max(16, availW * 0.04))
            let cardWidth = min(460, max(280, availW - horizontalPadding * 2))
            let titleWidth = min(520, max(260, availW - horizontalPadding * 2))
            let waveformHeight: CGFloat = isCompactHeight ? 38 : 50
            let cardChromeHeight: CGFloat = isCompactHeight ? 122 : 142
            let reservedChrome: CGFloat = topPadding + 36 + 16 + 82 + waveformHeight + cardChromeHeight + (contentSpacing * 2)
            let artworkSize = min(360, max(96, min(availW - horizontalPadding * 2, availH - reservedChrome)))

            VStack(spacing: 0) {
                topBar(
                    topPadding: topPadding,
                    horizontalPadding: min(24, horizontalPadding),
                    compact: isCompactWidth
                )

                Spacer(minLength: 6)

                if let track = player.currentTrack {
                    VStack(spacing: contentSpacing) {
                        artworkView(for: track, size: artworkSize)

                        VStack(spacing: isCompactHeight ? 4 : 8) {
                            HStack(spacing: 12) {
                                Text(track.title)
                                    .font(isCompactHeight ? .title2.bold() : .title.bold())
                                    .foregroundStyle(.white)
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.82)
                                    .multilineTextAlignment(.center)

                                Button {
                                    onToggleLike(track)
                                } label: {
                                    Image(systemName: isLiked ? "heart.fill" : "heart")
                                        .font(isCompactHeight ? .title3 : .title2)
                                        .foregroundStyle(isLiked ? Color.pink : Color.white.opacity(0.75))
                                }
                                .buttonStyle(.plain)
                                .help(L(isLiked ? "Убрать из избранного" : "Добавить в избранное", lang: language))
                            }

                            Button {
                                onClose()
                                onSelectArtist(track.user.id)
                            } label: {
                                Text(track.user.username)
                                    .font(isCompactHeight ? .body : .title3)
                                    .foregroundStyle(.white.opacity(0.75))
                                    .lineLimit(1)
                            }
                            .buttonStyle(.plain)
                        }
                        .frame(maxWidth: titleWidth)

                        playerControlsCard(for: track, barHeight: waveformHeight, compact: isCompactHeight)
                            .frame(width: cardWidth)
                    }
                    .padding(.horizontal, horizontalPadding)
                }

                Spacer(minLength: 10)
            }
            .frame(width: availW, height: availH)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            dynamicPatternBackground
                .ignoresSafeArea(.all)
        }
        .task(id: player.currentTrack?.id) {
            await extractColorsFromCurrentArtwork()
        }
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
    private var dynamicPatternBackground: some View {
        ZStack {
            // Solid opaque base so the underlying app UI never bleeds through
            Color(red: 0.05, green: 0.05, blue: 0.07)

            TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: !player.isPlaying)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let wave = 0.5 + 0.5 * sin(t * 1.1)
                let dx1 = Float(0.18 * sin(t * 0.45))
                let dy1 = Float(0.16 * cos(t * 0.38))
                let dx2 = Float(0.16 * cos(t * 0.41))
                let dy2 = Float(0.18 * sin(t * 0.52))

                ZStack {
                    MeshGradient(
                        width: 3,
                        height: 3,
                        points: [
                            SIMD2<Float>(0.0, 0.0),
                            SIMD2<Float>(0.5 + dx1 * 0.4, 0.0),
                            SIMD2<Float>(1.0, 0.0),

                            SIMD2<Float>(0.0, 0.5 + dy1 * 0.4),
                            SIMD2<Float>(0.5 + dx1, 0.5 + dy2),
                            SIMD2<Float>(1.0, 0.5 - dy1 * 0.4),

                            SIMD2<Float>(0.0, 1.0),
                            SIMD2<Float>(0.5 + dx2 * 0.4, 1.0),
                            SIMD2<Float>(1.0, 1.0)
                        ],
                        colors: [
                            primaryColor, secondaryColor, tertiaryColor,
                            tertiaryColor, secondaryColor, primaryColor,
                            quaternaryColor, primaryColor.opacity(0.85), quaternaryColor
                        ],
                        smoothsColors: true
                    )
                    .saturation(1.25 + 0.15 * wave)

                    if let url = player.currentTrack?.highResArtworkURL {
                        Color.clear
                            .overlay {
                                CachedAsyncImage(url: url) {
                                    Color.clear
                                }
                            }
                            .clipped()
                            .blur(radius: 100, opaque: true)
                            .opacity(0.28 + 0.08 * wave)
                            .blendMode(.softLight)
                    }

                    // Soft pulsing glow behind the cover artwork
                    RadialGradient(
                        colors: [secondaryColor.opacity(0.36 + 0.18 * wave), .clear],
                        center: UnitPoint(x: 0.5, y: 0.42),
                        startRadius: 20,
                        endRadius: 460
                    )
                    .scaleEffect(0.95 + 0.12 * wave)
                }
            }

            // Subtle dark vignette at the bottom for crisp control contrast
            LinearGradient(
                colors: [.clear, Color.black.opacity(0.42)],
                startPoint: .center,
                endPoint: .bottom
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea(.all)
        .clipped()
        .animation(.easeInOut(duration: 0.9), value: primaryColor)
        .animation(.easeInOut(duration: 0.9), value: secondaryColor)
        .animation(.easeInOut(duration: 0.9), value: tertiaryColor)
        .animation(.easeInOut(duration: 0.9), value: quaternaryColor)
    }

    private func topBar(topPadding: CGFloat, horizontalPadding: CGFloat, compact: Bool) -> some View {
        HStack {
            Button(action: onClose) {
                Label(L("Свернуть", lang: language), systemImage: "chevron.down")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, compact ? 10 : 14)
                    .padding(.vertical, 7)
            }
            .buttonStyle(.plain)
            .adaptiveGlass(in: Capsule(), interactive: true)

            Spacer()

            HStack(spacing: compact ? 6 : 10) {
                if let track = player.currentTrack, let onToggleRepost {
                    Button {
                        onToggleRepost(track)
                    } label: {
                        Image(systemName: "arrow.2.squarepath")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(isReposted ? Color.orange : Color.white)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)
                    .adaptiveGlass(
                        in: Circle(),
                        tint: isReposted ? .orange.opacity(0.35) : nil,
                        interactive: true
                    )
                    .help(L(isReposted ? "Убрать репост" : "Репостнуть", lang: language))
                }

                if let track = player.currentTrack,
                   let shareURL = track.permalinkURL.flatMap(URL.init(string:)) {
                    ShareLink(item: shareURL) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)
                    .adaptiveGlass(in: Circle(), interactive: true)
                    .help(L("Поделиться", lang: language))
                }

                if let track = player.currentTrack, let onDownload {
                    Button {
                        onDownload(track)
                    } label: {
                        if isDownloading {
                            ProgressView()
                                .controlSize(.small)
                                .frame(width: 34, height: 34)
                        } else {
                            Image(systemName: "arrow.down.circle")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                        }
                    }
                    .buttonStyle(.plain)
                    .adaptiveGlass(in: Circle(), interactive: true)
                    .disabled(isDownloading)
                    .help(L("Скачать MP3 в Загрузки", lang: language))
                }

                if let track = player.currentTrack {
                    Button {
                        onClose()
                        onOpenComments(track)
                    } label: {
                        if compact {
                            Image(systemName: "bubble.left.and.bubble.right")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                        } else {
                            Label(L("Комментарии", lang: language), systemImage: "bubble.left.and.bubble.right")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                        }
                    }
                    .buttonStyle(.plain)
                    .adaptiveGlass(in: Capsule(), interactive: true)
                }
            }
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.top, topPadding)
    }

    private func artworkView(for track: SCTrack, size: CGFloat) -> some View {
        let cornerRadius = max(14, size * 0.072)
        return AsyncImage(url: track.highResArtworkURL) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            default:
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.white.opacity(0.15))
                    .overlay {
                        Image(systemName: "music.note")
                            .font(.system(size: max(32, size * 0.21)))
                            .foregroundStyle(.white.opacity(0.6))
                    }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .shadow(color: primaryColor.opacity(0.5), radius: 32, y: 14)
        .scaleEffect(player.isPlaying ? 1.0 : 0.92)
        .animation(.spring(response: 0.4, dampingFraction: 0.75), value: player.isPlaying)
    }

    private func playerControlsCard(for track: SCTrack, barHeight: CGFloat, compact: Bool) -> some View {
        VStack(spacing: compact ? 10 : 14) {
            progressSection(barHeight: barHeight)

            transportControls

            volumeSection(for: track)
        }
        .padding(.horizontal, compact ? 16 : 22)
        .padding(.vertical, compact ? 12 : 16)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white.opacity(0.08))
        }
        .adaptiveGlass(
            in: RoundedRectangle(cornerRadius: 28, style: .continuous),
            tint: Color.white.opacity(0.06),
            interactive: false
        )
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.42),
                            Color.white.opacity(0.14),
                            Color.white.opacity(0.24)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        }
        .shadow(color: .black.opacity(0.24), radius: 24, y: 12)
    }

    private func progressSection(barHeight: CGFloat) -> some View {
        let totalDuration = max(1, max(player.duration, player.currentTrack?.durationSeconds ?? 0))
        let displayedTime = min(totalDuration, max(0, isDraggingSlider ? sliderTime : player.currentTime))

        return VStack(spacing: 6) {
            WaveformSeekBar(
                samples: waveformSamples,
                currentTime: player.currentTime,
                duration: totalDuration,
                accent: .white,
                isPlaying: player.isPlaying,
                barHeight: barHeight,
                onScrubChanged: { time in
                    isDraggingSlider = true
                    sliderTime = time
                },
                onScrubEnded: { time in
                    isDraggingSlider = false
                    player.seek(to: time)
                }
            )
            .frame(height: barHeight)
            .animation(.easeInOut(duration: 0.35), value: waveformSamples.count)

            HStack {
                Text(formatTime(displayedTime))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.75))
                Spacer()
                Text(formatTime(totalDuration))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.75))
            }
        }
    }

    private var transportControls: some View {
        HStack(spacing: 0) {
            Button {
                player.toggleShuffle()
            } label: {
                Image(systemName: "shuffle")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(player.isShuffleEnabled ? Color.white : Color.white.opacity(0.55))
                    .frame(width: 38, height: 38)
                    .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .help(L("Перемешать", lang: language))

            Spacer()

            Button {
                player.playPrevious()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundStyle(player.canGoPrevious ? Color.white : Color.white.opacity(0.4))
                    .frame(width: 44, height: 42)
                    .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .disabled(!player.canGoPrevious)

            Spacer()

            Button {
                player.togglePlayPause()
            } label: {
                if player.isLoadingTrack {
                    ProgressView()
                        .controlSize(.regular)
                        .tint(.white)
                        .frame(width: 54, height: 48)
                } else {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 54, height: 48)
                        .contentShape(Rectangle())
                }
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                player.playNext()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundStyle(player.canGoNext ? Color.white : Color.white.opacity(0.4))
                    .frame(width: 44, height: 42)
                    .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .disabled(!player.canGoNext)

            Spacer()

            Button {
                player.cycleRepeatMode()
            } label: {
                let isActive = player.repeatMode != .off
                let fg: Color = player.repeatMode == .one ? sliderAccentColor : (isActive ? .white : .white.opacity(0.55))
                Image(systemName: player.repeatMode == .one ? "repeat.1" : "repeat")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(fg)
                    .frame(width: 38, height: 38)
                    .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .help(L(player.repeatMode == .one ? "Повтор трека" : (player.repeatMode == .all ? "Повтор очереди" : "Повтор выключен"), lang: language))
        }
        .padding(.horizontal, 12)
    }

    private func volumeSection(for track: SCTrack) -> some View {
        HStack(spacing: 10) {
            Button {
                player.volume = player.volume > 0 ? 0 : 0.8
            } label: {
                Image(systemName: player.volume == 0 ? "speaker.slash.fill" : "speaker.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.68))
            }
            .buttonStyle(.plain)

            GlassTrackSlider(
                value: Double(player.volume),
                range: 0...1,
                accentColor: sliderAccentColor,
                onChanged: { newVolume in
                    player.volume = Float(newVolume)
                },
                onEnded: { newVolume in
                    player.volume = Float(newVolume)
                }
            )

            Image(systemName: "speaker.wave.2.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.68))

            Spacer().frame(width: 10)

            Menu {
                Button {
                    onToggleLike(track)
                } label: {
                    Label(
                        L(isLiked ? "Убрать из избранного" : "Добавить в избранное", lang: language),
                        systemImage: isLiked ? "heart.fill" : "heart"
                    )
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

                if let onDownload {
                    Button {
                        onDownload(track)
                    } label: {
                        Label(L("Скачать MP3 в Загрузки", lang: language), systemImage: "arrow.down.circle")
                    }
                    .disabled(isDownloading)
                }

                Divider()

                Button {
                    onClose()
                    onOpenComments(track)
                } label: {
                    Label(L("Комментарии", lang: language), systemImage: "bubble.left.and.bubble.right")
                }

                Button {
                    onClose()
                    onSelectArtist(track.user.id)
                } label: {
                    Label(track.user.username, systemImage: "person.circle")
                }

                if let urlString = track.permalinkURL, let url = URL(string: urlString) {
                    ShareLink(item: url) {
                        Label(L("Поделиться", lang: language), systemImage: "square.and.arrow.up")
                    }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.white.opacity(0.82))
                    .frame(width: 24, height: 24)
                    .contentShape(.circle)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        }
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    private func extractColorsFromCurrentArtwork() async {
        guard let url = player.currentTrack?.highResArtworkURL,
              let (data, _) = try? await URLSession.shared.data(from: url) else {
            return
        }

        let colors = await Task.detached(priority: .utility) {
            Self.sampleColors(from: data)
        }.value

        if let colors {
            withAnimation(.easeInOut(duration: 0.9)) {
                primaryColor = colors.0
                secondaryColor = colors.1
                tertiaryColor = colors.2
                quaternaryColor = colors.3
            }
        }
    }

    nonisolated private static func sampleColors(from data: Data) -> (Color, Color, Color, Color)? {
        guard let image = NSImage(data: data),
              let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff) else {
            return nil
        }

        let width = bitmap.pixelsWide
        let height = bitmap.pixelsHigh
        guard width > 0, height > 0 else { return nil }

        let stepX = max(1, width / 14)
        let stepY = max(1, height / 14)

        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, count1: CGFloat = 0
        var r3: CGFloat = 0, g3: CGFloat = 0, b3: CGFloat = 0, count3: CGFloat = 0
        var bestSat: CGFloat = -1
        var r2: CGFloat = 0.3, g2: CGFloat = 0.3, b2: CGFloat = 0.5

        for y in stride(from: 0, to: height, by: stepY) {
            for x in stride(from: 0, to: width, by: stepX) {
                guard let c = bitmap.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
                if y < height / 2 {
                    r1 += c.redComponent
                    g1 += c.greenComponent
                    b1 += c.blueComponent
                    count1 += 1
                } else {
                    r3 += c.redComponent
                    g3 += c.greenComponent
                    b3 += c.blueComponent
                    count3 += 1
                }

                let sat = c.saturationComponent * c.brightnessComponent
                if sat > bestSat {
                    bestSat = sat
                    r2 = c.redComponent
                    g2 = c.greenComponent
                    b2 = c.blueComponent
                }
            }
        }

        guard count1 > 0 else { return nil }
        let topAvg = Color(
            red: Double(r1 / count1) * 0.72,
            green: Double(g1 / count1) * 0.72,
            blue: Double(b1 / count1) * 0.72
        )
        let bottomAvg = count3 > 0
            ? Color(
                red: Double(r3 / count3) * 0.78,
                green: Double(g3 / count3) * 0.78,
                blue: Double(b3 / count3) * 0.78
            )
            : topAvg
        let accentColor = Color(red: Double(r2), green: Double(g2), blue: Double(b2))
        let deepColor = Color(
            red: Double(r1 / count1) * 0.32,
            green: Double(g1 / count1) * 0.32,
            blue: Double(b1 / count1) * 0.32
        )
        return (topAvg, accentColor, bottomAvg, deepColor)
    }
}

private struct GlassTrackSlider: View {
    let value: Double
    let range: ClosedRange<Double>
    let accentColor: Color
    var onChanged: (Double) -> Void
    var onEnded: ((Double) -> Void)? = nil

    @State private var isDragging = false

    private var normalizedValue: Double {
        let span = range.upperBound - range.lowerBound
        guard span > 0 else { return 0 }
        return min(1, max(0, (value - range.lowerBound) / span))
    }

    var body: some View {
        GeometryReader { geo in
            let width = max(1, geo.size.width)
            let thumbW: CGFloat = isDragging ? 18 : 15
            let thumbH: CGFloat = isDragging ? 15 : 13
            let usableWidth = max(1, width - thumbW)
            let thumbX = usableWidth * normalizedValue

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.28))
                    .frame(height: 4)

                Capsule()
                    .fill(accentColor)
                    .frame(width: max(4, thumbX + thumbW * 0.5), height: 4)

                Capsule()
                    .fill(Color.white)
                    .frame(width: thumbW, height: thumbH)
                    .shadow(color: Color.black.opacity(0.25), radius: 4, y: 1)
                    .offset(x: thumbX)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        isDragging = true
                        let ratio = min(1, max(0, (drag.location.x - thumbW * 0.5) / usableWidth))
                        let newValue = range.lowerBound + (range.upperBound - range.lowerBound) * ratio
                        onChanged(newValue)
                    }
                    .onEnded { drag in
                        let ratio = min(1, max(0, (drag.location.x - thumbW * 0.5) / usableWidth))
                        let newValue = range.lowerBound + (range.upperBound - range.lowerBound) * ratio
                        isDragging = false
                        onEnded?(newValue)
                    }
            )
            .animation(.spring(response: 0.2, dampingFraction: 0.8), value: isDragging)
        }
        .frame(height: 20)
    }
}

