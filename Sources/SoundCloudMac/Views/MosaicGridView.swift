import SwiftUI

struct BentoMosaicGridView: View {
    let tracks: [SCTrack]
    let language: AppLanguage
    let currentTrackID: Int?
    let isPlaying: Bool
    let likedTrackIDs: Set<Int>
    let onTapTrack: (SCTrack, [SCTrack]) -> Void
    let onToggleLike: (SCTrack) -> Void
    let onSelectArtist: (Int) -> Void

    var body: some View {
        let chunkSize = 9
        let fullBlocks = stride(from: 0, to: tracks.count, by: chunkSize).map { start -> [SCTrack] in
            Array(tracks[start..<min(start + chunkSize, tracks.count)])
        }

        LazyVStack(alignment: .leading, spacing: 10) {
            ForEach(Array(fullBlocks.enumerated()), id: \.offset) { blockIndex, chunk in
                if chunk.count == chunkSize {
                    bentoBlock(chunk: chunk, blockIndex: blockIndex)
                } else {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 155, maximum: 200), spacing: 10)],
                        spacing: 10
                    ) {
                        ForEach(chunk) { track in
                            tile(track)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func bentoBlock(chunk: [SCTrack], blockIndex: Int) -> some View {
        let gap: CGFloat = 10
        let leftGrid = VStack(spacing: gap) {
            HStack(spacing: gap) {
                tile(chunk[0])
                tile(chunk[1])
            }
            HStack(spacing: gap) {
                tile(chunk[2])
                tile(chunk[3])
            }
        }
        let heroCenter = tile(chunk[4], isHero: true)
        let rightGrid = VStack(spacing: gap) {
            HStack(spacing: gap) {
                tile(chunk[5])
                tile(chunk[6])
            }
            HStack(spacing: gap) {
                tile(chunk[7])
                tile(chunk[8])
            }
        }

        HStack(alignment: .top, spacing: gap) {
            switch blockIndex % 3 {
            case 1:
                heroCenter.frame(maxWidth: .infinity)
                leftGrid.frame(maxWidth: .infinity)
                rightGrid.frame(maxWidth: .infinity)
            case 2:
                leftGrid.frame(maxWidth: .infinity)
                rightGrid.frame(maxWidth: .infinity)
                heroCenter.frame(maxWidth: .infinity)
            default:
                leftGrid.frame(maxWidth: .infinity)
                heroCenter.frame(maxWidth: .infinity)
                rightGrid.frame(maxWidth: .infinity)
            }
        }
    }

    private func tile(_ track: SCTrack, isHero: Bool = false) -> some View {
        MosaicTileView(
            track: track,
            language: language,
            isHero: isHero,
            isCurrent: currentTrackID == track.id,
            isPlaying: currentTrackID == track.id && isPlaying,
            isLiked: likedTrackIDs.contains(track.id),
            onTap: { onTapTrack(track, tracks) },
            onToggleLike: { onToggleLike(track) },
            onSelectArtist: { onSelectArtist(track.user.id) }
        )
        .aspectRatio(1, contentMode: .fit)
    }
}

struct MosaicTileView: View {
    let track: SCTrack
    let language: AppLanguage
    var isHero: Bool = false
    let isCurrent: Bool
    let isPlaying: Bool
    let isLiked: Bool
    let onTap: () -> Void
    let onToggleLike: () -> Void
    let onSelectArtist: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .bottomLeading) {
                Color.clear
                    .aspectRatio(1, contentMode: .fit)
                    .overlay {
                        CachedAsyncImage(url: track.highResArtworkURL) {
                            Rectangle()
                                .fill(Color.secondary.opacity(0.18))
                                .overlay {
                                    Image(systemName: "music.note")
                                        .font(.largeTitle)
                                        .foregroundStyle(.secondary)
                                }
                        }
                    }
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                // Subtle bottom scrim so title & artist stay crisp without obscuring artwork
                LinearGradient(
                    colors: [.clear, .clear, Color.black.opacity(isHovered ? 0.78 : 0.62)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                HStack(alignment: .bottom, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(track.title)
                            .font(isHero ? .subheadline.weight(.semibold) : .caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        Text(track.user.username)
                            .font(isHero ? .caption.weight(.medium) : .caption2.weight(.medium))
                            .foregroundStyle(.white.opacity(0.76))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)

                    if isHovered || (isCurrent && isPlaying) {
                        Image(systemName: isCurrent && isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: isHero ? 12 : 10, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: isHero ? 28 : 24, height: isHero ? 28 : 24)
                            .background(Color.white.opacity(0.22), in: Circle())
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .padding(isHero ? 12 : 9)

                if isLiked || isCurrent {
                    VStack {
                        HStack {
                            Spacer()
                            Image(systemName: isCurrent && isPlaying ? "waveform" : "heart.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(isCurrent ? Color.accentColor : Color.orange)
                                .padding(6)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        Spacer()
                    }
                    .padding(8)
                }
            }
            .overlay {
                if isCurrent {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.accentColor, lineWidth: 2)
                }
            }
            .scaleEffect(isHovered ? 1.02 : 1.0)
        }
        .buttonStyle(.plain)
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.16)) {
                isHovered = hovering
            }
        }
        .contextMenu {
            Button(action: onToggleLike) {
                Label(
                    L(isLiked ? "Убрать из избранного" : "Добавить в избранное", lang: language),
                    systemImage: isLiked ? "heart.slash" : "heart"
                )
            }
            Button(action: onSelectArtist) {
                Label(L("Профиль исполнителя", lang: language), systemImage: "person.crop.circle")
            }
        }
    }
}
