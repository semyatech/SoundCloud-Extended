import AppKit
import SwiftUI
import UniformTypeIdentifiers

enum ProfileSectionTab: String, CaseIterable, Identifiable {
    case likes = "Избранное"
    case reposts = "Репосты"
    case topTracks = "Лучшие треки"
    case spotlight = "Spotlight"
    case playlists = "Плейлисты"
    case tracks = "Треки"
    case following = "Любимые исполнители"
    case messages = "Сообщения"

    var id: String { rawValue }
}

enum ArtistSectionTab: String, CaseIterable, Identifiable {
    case tracks = "Треки"
    case topTracks = "Лучшие треки"
    case spotlight = "Spotlight"
    case reposts = "Репосты"
    case likes = "Нравится"
    case albums = "Альбомы"
    case following = "Любимые исполнители"
    case followers = "Подписчики"

    var id: String { rawValue }
}

struct ArtistProfileView: View {
    let userId: Int
    @Bindable var player: AudioPlayer
    let isOwnProfile: Bool
    var language: AppLanguage = .ru
    var likedTrackIDs: Set<Int> = []
    var likedPlaylistIDs: Set<String> = []
    var repostedTrackIDs: Set<Int> = []
    var downloadingTrackIDs: Set<Int> = []
    var isDownloadingPlaylist: Bool = false
    var onToggleLike: ((SCTrack) -> Void)? = nil
    var onTogglePlaylistLike: ((SCPlaylist) -> Void)? = nil
    var onToggleRepost: ((SCTrack) -> Void)? = nil
    var onDownload: ((SCTrack) -> Void)? = nil
    var onDownloadPlaylist: ((String, [SCTrack]) -> Void)? = nil
    var onSelectArtist: ((Int) -> Void)? = nil
    var onSelectComments: ((SCTrack) -> Void)? = nil
    var onBack: (() -> Void)? = nil

    @AppStorage("sc_layout_style") private var layoutStyle: AppLayoutStyle = .classic
    @State private var user: SCUser?
    @State private var tracks: [SCTrack] = []
    @State private var topTracks: [SCTrack] = []
    @State private var spotlightTracks: [SCTrack] = []
    @State private var repostTracks: [SCTrack] = []
    @State private var albums: [SCPlaylist] = []
    @State private var likedTracks: [SCTrack] = []
    @State private var playlists: [SCPlaylist] = []
    @State private var followers: [SCUser] = []
    @State private var followings: [SCUser] = []
    @State private var conversations: [SCConversation] = []
    @State private var selectedPlaylist: SCPlaylist?
    @State private var selectedPlaylistTracks: [SCTrack] = []
    @State private var isLoadingPlaylistTracks = false

    @State private var activeSection: ProfileSectionTab = .likes
    @State private var activeArtistSection: ArtistSectionTab = .tracks
    @State private var trackSortOrder: TrackSortOrder = .default
    @State private var playlistSortOrder: PlaylistSortOrder = .default
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var isFollowing = false
    @State private var isUpdatingFollow = false
    @State private var followError: String?
    @State private var messageRecipient: SCUser?
    @State private var isEditingProfile = false
    @State private var isShowingUploadSheet = false
    @State private var isShowingArtistStudio = false
    @State private var isShowingSubscriptions = false

    @State private var isHoveringAvatar = false
    @State private var isUploadingAvatar = false
    @State private var localAvatarImage: NSImage?
    @State private var avatarError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let onBack {
                    Button(action: onBack) {
                        Label(L("Назад", lang: language), systemImage: "chevron.left")
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .adaptiveGlass(in: Capsule(), interactive: true)
                }

                if isLoading {
                    ProgressView(L("Загрузка профиля...", lang: language))
                        .frame(maxWidth: .infinity, minHeight: 240)
                } else if let errorMessage {
                    VStack(spacing: 10) {
                        Image(systemName: "person.crop.circle.badge.exclamationmark")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text(errorMessage)
                            .foregroundStyle(.secondary)
                        Button(L("Повторить", lang: language)) {
                            Task { await loadProfile() }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity, minHeight: 240)
                } else if let user {
                    profileHeader(user)

                    if let avatarError {
                        Text(avatarError)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    if let description = user.description, !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(description)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .adaptiveGlass(in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    if isOwnProfile {
                        if !visibleProfileTabs.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(visibleProfileTabs) { tab in
                                        Button {
                                            activeSection = tab
                                            selectedPlaylist = nil
                                        } label: {
                                            Text(sectionTitle(tab))
                                                .font(.subheadline.weight(activeSection == tab ? .semibold : .regular))
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 7)
                                                .adaptiveGlass(
                                                    in: Capsule(),
                                                    tint: activeSection == tab ? .accentColor.opacity(0.35) : nil
                                                )
                                        }
                                        .buttonStyle(.plain)
                                        .contentShape(Capsule())
                                    }
                                }
                                .padding(.vertical, 2)
                                .horizontalMouseScroll()
                            }
                        }

                        switch activeSection {
                        case .likes:
                            trackListSection(
                                title: "\(L("Избранные треки", lang: language)) (\(likedTracks.count))",
                                emptyText: L("У вас пока нет избранных треков.", lang: language),
                                items: likedTracks
                            )
                        case .reposts:
                            trackListSection(
                                title: "\(L("Репосты", lang: language)) (\(repostTracks.count))",
                                emptyText: L("Репостов пока нет.", lang: language),
                                items: repostTracks
                            )
                        case .topTracks:
                            trackListSection(
                                title: "\(L("Лучшие треки", lang: language)) (\(topTracks.count))",
                                emptyText: L("Лучших треков пока нет.", lang: language),
                                items: topTracks
                            )
                        case .spotlight:
                            trackListSection(
                                title: "Spotlight (\(spotlightTracks.count))",
                                emptyText: L("В Spotlight пока ничего не закреплено.", lang: language),
                                items: spotlightTracks
                            )
                        case .playlists:
                            collectionsSection(
                                items: playlists,
                                emptyText: L("У вас пока нет избранных или созданных плейлистов.", lang: language),
                                backLabel: L("Все плейлисты", lang: language)
                            )
                        case .tracks:
                            trackListSection(
                                title: "\(L("Мои треки", lang: language)) (\(tracks.count))",
                                emptyText: L("У вас пока нет загруженных треков.", lang: language),
                                items: tracks
                            )
                        case .following:
                            usersGridSection(items: followings, emptyText: L("У вас пока нет подписок на исполнителей.", lang: language))
                        case .messages:
                            messagesInboxSection
                        }
                    } else {
                        if !visibleArtistTabs.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(visibleArtistTabs) { tab in
                                        Button {
                                            activeArtistSection = tab
                                            selectedPlaylist = nil
                                        } label: {
                                            Text(artistSectionTitle(tab))
                                                .font(.subheadline.weight(activeArtistSection == tab ? .semibold : .regular))
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 7)
                                                .adaptiveGlass(
                                                    in: Capsule(),
                                                    tint: activeArtistSection == tab ? .accentColor.opacity(0.35) : nil
                                                )
                                        }
                                        .buttonStyle(.plain)
                                        .contentShape(Capsule())
                                    }
                                }
                                .padding(.vertical, 2)
                                .horizontalMouseScroll()
                            }
                        }

                        switch activeArtistSection {
                        case .tracks:
                            trackListSection(
                                title: "\(L("Треки", lang: language)) (\(tracks.count))",
                                emptyText: L("У этого пользователя пока нет загруженных треков.", lang: language),
                                items: tracks
                            )
                        case .topTracks:
                            trackListSection(
                                title: "\(L("Лучшие треки", lang: language)) (\(topTracks.count))",
                                emptyText: L("Лучших треков пока нет.", lang: language),
                                items: topTracks
                            )
                        case .spotlight:
                            trackListSection(
                                title: "Spotlight (\(spotlightTracks.count))",
                                emptyText: L("В Spotlight пока ничего не закреплено.", lang: language),
                                items: spotlightTracks
                            )
                        case .reposts:
                            trackListSection(
                                title: "\(L("Репосты", lang: language)) (\(repostTracks.count))",
                                emptyText: L("Репостов пока нет.", lang: language),
                                items: repostTracks
                            )
                        case .likes:
                            trackListSection(
                                title: "\(L("Нравится", lang: language)) (\(likedTracks.count))",
                                emptyText: L("Понравившихся треков пока нет.", lang: language),
                                items: likedTracks
                            )
                        case .albums:
                            collectionsSection(
                                items: albums,
                                emptyText: L("У этого артиста пока нет альбомов.", lang: language),
                                backLabel: L("Все альбомы", lang: language)
                            )
                        case .following:
                            usersGridSection(items: followings, emptyText: L("У вас пока нет подписок на исполнителей.", lang: language))
                        case .followers:
                            followersSection
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 52)
            .padding(.bottom, 110)
        }
        .task(id: userId) {
            await loadProfile()
        }
        .sheet(isPresented: $isEditingProfile) {
            if let user {
                EditProfileSheet(user: user, language: language) { updatedUser in
                    self.user = updatedUser
                }
            }
        }
        .sheet(isPresented: $isShowingUploadSheet) {
            UploadTrackSheet(language: language) { uploadedTrack in
                self.tracks.insert(uploadedTrack, at: 0)
                self.activeSection = .tracks
            }
        }
        .sheet(isPresented: $isShowingArtistStudio) {
            if let user {
                ArtistStudioSheet(
                    user: user,
                    tracks: tracks,
                    language: language,
                    onUploadTrack: { isShowingUploadSheet = true },
                    onOpenSubscriptions: { isShowingSubscriptions = true }
                )
            }
        }
        .sheet(isPresented: $isShowingSubscriptions) {
            SubscriptionsSheet(language: language)
        }
        .sheet(item: $messageRecipient) { recipient in
            DirectMessageSheet(recipient: recipient, language: language)
        }
    }

    private var visibleProfileTabs: [ProfileSectionTab] {
        ProfileSectionTab.allCases.filter { tab in
            switch tab {
            case .likes: return !likedTracks.isEmpty
            case .reposts: return !repostTracks.isEmpty
            case .topTracks: return !topTracks.isEmpty
            case .spotlight: return !spotlightTracks.isEmpty
            case .playlists: return !playlists.isEmpty
            case .tracks: return !tracks.isEmpty
            case .following: return !followings.isEmpty
            case .messages: return !conversations.isEmpty
            }
        }
    }

    private var visibleArtistTabs: [ArtistSectionTab] {
        ArtistSectionTab.allCases.filter { tab in
            switch tab {
            case .tracks: return !tracks.isEmpty
            case .topTracks: return !topTracks.isEmpty
            case .spotlight: return !spotlightTracks.isEmpty
            case .reposts: return !repostTracks.isEmpty
            case .likes: return !likedTracks.isEmpty
            case .albums: return !albums.isEmpty
            case .following: return !followings.isEmpty
            case .followers: return !followers.isEmpty
            }
        }
    }

    private func sectionTitle(_ tab: ProfileSectionTab) -> String {
        switch tab {
        case .likes: return "\(L("Избранное", lang: language)) (\(likedTracks.count))"
        case .reposts: return "\(L("Репосты", lang: language)) (\(repostTracks.count))"
        case .topTracks: return "\(L("Лучшие треки", lang: language)) (\(topTracks.count))"
        case .spotlight: return "Spotlight (\(spotlightTracks.count))"
        case .playlists: return "\(L("Плейлисты", lang: language)) (\(playlists.count))"
        case .tracks: return "\(L("Треки", lang: language)) (\(tracks.count))"
        case .following: return "\(L("Любимые исполнители", lang: language)) (\(followings.count))"
        case .messages: return "\(L("Сообщения", lang: language)) (\(conversations.count))"
        }
    }

    private func artistSectionTitle(_ tab: ArtistSectionTab) -> String {
        switch tab {
        case .tracks: return "\(L("Треки", lang: language)) (\(tracks.count))"
        case .topTracks: return "\(L("Лучшие треки", lang: language)) (\(topTracks.count))"
        case .spotlight: return "Spotlight (\(spotlightTracks.count))"
        case .reposts: return "\(L("Репосты", lang: language)) (\(repostTracks.count))"
        case .likes: return "\(L("Нравится", lang: language)) (\(likedTracks.count))"
        case .albums: return "\(L("Альбомы", lang: language)) (\(albums.count))"
        case .following: return "\(L("Любимые исполнители", lang: language)) (\(followings.count))"
        case .followers: return "\(L("Подписчики", lang: language)) (\(followers.count))"
        }
    }

    private func profileHeader(_ user: SCUser) -> some View {
        HStack(spacing: 20) {
            ZStack {
                if let localAvatarImage {
                    Image(nsImage: localAvatarImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    AsyncImage(url: user.highResAvatarURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        default:
                            Circle()
                                .fill(Color.secondary.opacity(0.2))
                                .overlay {
                                    Image(systemName: "person.fill")
                                        .font(.largeTitle)
                                        .foregroundStyle(.secondary)
                                }
                        }
                    }
                }

                if isOwnProfile && (isHoveringAvatar || isUploadingAvatar) {
                    Circle()
                        .fill(Color.black.opacity(0.45))

                    if isUploadingAvatar {
                        ProgressView()
                            .controlSize(.regular)
                    } else {
                        Image(systemName: "pencil")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(Color.white.opacity(0.18), in: .circle)
                            .help("Изменить аватарку")
                    }
                }
            }
            .frame(width: 110, height: 110)
            .clipShape(Circle())
            .contentShape(Circle())
            .shadow(color: .black.opacity(0.25), radius: 12, y: 4)
            .onTapGesture {
                if isOwnProfile && !isUploadingAvatar {
                    pickAndUploadAvatar()
                }
            }
            .onHover { hovering in
                withAnimation(.easeInOut(duration: 0.15)) {
                    isHoveringAvatar = hovering
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(user.username)
                        .font(.largeTitle.bold())

                    if user.isVerified || isOwnProfile {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.title2)
                            .foregroundStyle(.blue)
                            .help(isOwnProfile ? L("Разработчик", "Developer", lang: language) : "Verified")
                    }

                    if let subscription = user.subscriptionLabel {
                        Label(subscription, systemImage: "crown.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.orange.opacity(0.16), in: .capsule)
                    }

                    Spacer()

                    Button {
                        Task { await loadProfile() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 13, weight: .semibold))
                            .frame(width: 30, height: 30)
                            .adaptiveGlass(in: Circle())
                    }
                    .buttonStyle(.plain)
                    .contentShape(Circle())
                    .disabled(isLoading)
                    .help(L("Обновить", lang: language))
                }

                if let fullName = user.fullName, !fullName.isEmpty, fullName != user.username {
                    Text(fullName)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 14) {
                    if let city = user.city, !city.isEmpty {
                        Label(city, systemImage: "mappin.and.ellipse")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if let followers = user.followersCount {
                        Label("\(followers) \(L("подписчиков", lang: language))", systemImage: "person.2.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if let trackCount = user.trackCount {
                        Label("\(trackCount) \(L("треков", lang: language))", systemImage: "music.note")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if isOwnProfile {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            Button {
                                isEditingProfile = true
                            } label: {
                                Label(L("Редактировать", "Edit Profile", lang: language), systemImage: "pencil")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .adaptiveGlass(in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .contentShape(Capsule())

                            Button {
                                isShowingUploadSheet = true
                            } label: {
                                Label(L("Загрузить трек", "Upload Track", lang: language), systemImage: "arrow.up.circle.fill")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .adaptiveGlass(in: Capsule(), tint: .accentColor.opacity(0.28))
                            }
                            .buttonStyle(.plain)
                            .contentShape(Capsule())

                            Button {
                                isShowingArtistStudio = true
                            } label: {
                                Label("Artist Studio", systemImage: "slider.horizontal.3")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .adaptiveGlass(in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .contentShape(Capsule())

                            Button {
                                isShowingSubscriptions = true
                            } label: {
                                Label(L("Подписки", "Subscriptions", lang: language), systemImage: "crown.fill")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .adaptiveGlass(in: Capsule(), tint: .orange.opacity(0.28))
                            }
                            .buttonStyle(.plain)
                            .contentShape(Capsule())
                        }
                        .padding(.vertical, 2)
                    }
                    .padding(.top, 4)
                } else {
                    HStack(spacing: 10) {
                        Button {
                            Task { await toggleFollow() }
                        } label: {
                            Label(
                                L(isFollowing ? "Вы подписаны" : "Подписаться", lang: language),
                                systemImage: isFollowing ? "person.crop.circle.badge.checkmark" : "person.badge.plus"
                            )
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .adaptiveGlass(
                                in: Capsule(),
                                tint: isFollowing ? .accentColor.opacity(0.32) : nil
                            )
                        }
                        .buttonStyle(.plain)
                        .contentShape(Capsule())
                        .disabled(isUpdatingFollow)

                        Button {
                            messageRecipient = user
                        } label: {
                            Label(L("Написать сообщение", lang: language), systemImage: "paperplane.fill")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .adaptiveGlass(in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .contentShape(Capsule())
                    }
                    .padding(.top, 4)

                    if let followError {
                        Text(followError)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
            }

            Spacer()
        }
    }

    private var radioAction: (SCTrack) -> Void {
        { [player] track in
            Task { await player.startRadio(from: track) }
        }
    }

    private func trackListSection(title: String, emptyText: String, items: [SCTrack]) -> some View {
        let sortedItems = trackSortOrder.sorted(items)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(.title3.bold())
                Spacer()
                if items.count > 1 {
                    Menu {
                        Picker(L("Сортировка", lang: language), selection: $trackSortOrder) {
                            ForEach(TrackSortOrder.allCases) { order in
                                Text(order.title(for: language)).tag(order)
                            }
                        }
                    } label: {
                        Label(trackSortOrder.title(for: language), systemImage: "arrow.up.arrow.down")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .adaptiveGlass(in: Capsule())
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }
            }

            if items.isEmpty {
                Text(emptyText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 20)
            } else if layoutStyle == .visual {
                BentoMosaicGridView(
                    tracks: sortedItems,
                    language: language,
                    currentTrackID: player.currentTrack?.id,
                    isPlaying: player.isPlaying,
                    likedTrackIDs: likedTrackIDs,
                    onTapTrack: { track, list in
                        if player.currentTrack?.id == track.id {
                            player.togglePlayPause()
                        } else {
                            player.play(track: track, in: list)
                        }
                    },
                    onToggleLike: { track in
                        onToggleLike?(track)
                    },
                    onSelectArtist: { userId in
                        onSelectArtist?(userId)
                    }
                )
            } else {
                LazyVStack(spacing: 4) {
                    ForEach(sortedItems) { track in
                        TrackRowView(
                            track: track,
                            language: language,
                            isCurrent: player.currentTrack?.id == track.id,
                            isPlaying: player.currentTrack?.id == track.id && player.isPlaying,
                            isLiked: likedTrackIDs.contains(track.id),
                            isReposted: repostedTrackIDs.contains(track.id),
                            isDownloading: downloadingTrackIDs.contains(track.id),
                            onTap: {
                                if player.currentTrack?.id == track.id {
                                    player.togglePlayPause()
                                } else {
                                    player.play(track: track, in: sortedItems)
                                }
                            },
                            onArtistTap: onSelectArtist,
                            onLikeTap: onToggleLike.map { handler in { handler(track) } },
                            onRepostTap: onToggleRepost.map { handler in { handler(track) } },
                            onDownloadTap: onDownload.map { handler in { handler(track) } },
                            onCommentsTap: onSelectComments,
                            onRadioTap: radioAction
                        )
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func collectionsSection(items: [SCPlaylist], emptyText: String, backLabel: String) -> some View {
        if let selectedPlaylist {
            VStack(alignment: .leading, spacing: 12) {
                Button {
                    self.selectedPlaylist = nil
                    self.selectedPlaylistTracks = []
                } label: {
                    Label(backLabel, systemImage: "chevron.left")
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .adaptiveGlass(in: Capsule(), interactive: true)

                HStack(spacing: 12) {
                    Text(selectedPlaylist.title)
                        .font(.title2.bold())
                    Spacer()
                    if !selectedPlaylistTracks.isEmpty {
                        Button {
                            player.play(track: selectedPlaylistTracks[0], in: selectedPlaylistTracks)
                        } label: {
                            Label(L("Слушать всё", "Play All", lang: language), systemImage: "play.fill")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                        .adaptiveGlass(in: Capsule(), interactive: true)

                        if let onTogglePlaylistLike {
                            let isPlaylistLiked = likedPlaylistIDs.contains(String(selectedPlaylist.id))
                            Button {
                                onTogglePlaylistLike(selectedPlaylist)
                            } label: {
                                Label(
                                    L(isPlaylistLiked ? "Убрать из избранного" : "Добавить в избранное", lang: language),
                                    systemImage: isPlaylistLiked ? "heart.fill" : "heart"
                                )
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(isPlaylistLiked ? Color.pink : Color.primary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .adaptiveGlass(in: Capsule(), tint: isPlaylistLiked ? .pink.opacity(0.24) : nil)
                            }
                            .buttonStyle(.plain)
                            .contentShape(Capsule())
                        }

                        if let shareURL = selectedPlaylist.shareURL {
                            ShareLink(item: shareURL) {
                                Label(L("Поделиться", lang: language), systemImage: "square.and.arrow.up")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .adaptiveGlass(in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .contentShape(Capsule())
                        }

                        if let onDownloadPlaylist {
                            Button {
                                onDownloadPlaylist(selectedPlaylist.title, selectedPlaylistTracks)
                            } label: {
                                Label(
                                    isDownloadingPlaylist
                                        ? L("Скачивание...", "Downloading...", lang: language)
                                        : L("Скачать плейлист", "Download Playlist", lang: language),
                                    systemImage: "arrow.down.circle.fill"
                                )
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                            }
                            .buttonStyle(.plain)
                            .disabled(isDownloadingPlaylist)
                            .adaptiveGlass(in: Capsule(), tint: .accentColor.opacity(0.28), interactive: true)
                        }
                    }
                }

                if isLoadingPlaylistTracks {
                    ProgressView(L("Загрузка треков...", lang: language))
                        .padding(.vertical, 30)
                } else {
                    trackListSection(
                        title: "\(L("Треки", lang: language)) (\(selectedPlaylistTracks.count))",
                        emptyText: L("Здесь пока нет доступных треков.", lang: language),
                        items: selectedPlaylistTracks
                    )
                }
            }
        } else if items.isEmpty {
            Text(emptyText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.vertical, 20)
        } else {
            let sortedPlaylists = playlistSortOrder.sorted(items)
            VStack(alignment: .leading, spacing: 12) {
                if items.count > 1 {
                    HStack {
                        Spacer()
                        Menu {
                            Picker(L("Сортировка", lang: language), selection: $playlistSortOrder) {
                                ForEach(PlaylistSortOrder.allCases) { order in
                                    Text(order.title(for: language)).tag(order)
                                }
                            }
                        } label: {
                            Label(playlistSortOrder.title(for: language), systemImage: "arrow.up.arrow.down")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .adaptiveGlass(in: Capsule())
                        }
                        .menuStyle(.borderlessButton)
                        .fixedSize()
                    }
                }

                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 165, maximum: 200), spacing: 18)],
                    spacing: 20
                ) {
                    ForEach(sortedPlaylists) { playlist in
                    Button {
                        Task { await openPlaylist(playlist) }
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            AsyncImage(url: playlist.highResArtworkURL) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .aspectRatio(1, contentMode: .fill)
                                default:
                                    Rectangle()
                                        .fill(Color.secondary.opacity(0.18))
                                        .aspectRatio(1, contentMode: .fit)
                                        .overlay {
                                            Image(systemName: "music.note.list")
                                                .font(.largeTitle)
                                                .foregroundStyle(.secondary)
                                        }
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .shadow(color: .black.opacity(0.16), radius: 6, y: 4)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(playlist.title)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                Text("\(playlist.trackCount ?? playlist.tracks?.count ?? 0) \(L("треков", lang: language))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            }
        }
    }

    @ViewBuilder
    private var followersSection: some View {
        usersGridSection(items: followers, emptyText: L("Подписчиков пока нет.", lang: language))
    }

    @ViewBuilder
    private func usersGridSection(items: [SCUser], emptyText: String) -> some View {
        if items.isEmpty {
            Text(emptyText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.vertical, 20)
        } else {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 150, maximum: 180), spacing: 16)],
                spacing: 16
            ) {
                ForEach(items) { person in
                    Button {
                        onSelectArtist?(person.id)
                    } label: {
                        VStack(spacing: 8) {
                            AsyncImage(url: person.highResAvatarURL) { phase in
                                switch phase {
                                case .success(let image):
                                    image.resizable().aspectRatio(contentMode: .fill)
                                default:
                                    Circle().fill(Color.secondary.opacity(0.18))
                                        .overlay {
                                            Image(systemName: "person.fill")
                                                .foregroundStyle(.secondary)
                                        }
                                }
                            }
                            .frame(width: 82, height: 82)
                            .clipShape(Circle())

                            HStack(spacing: 4) {
                                Text(person.username)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                if person.isVerified {
                                    Image(systemName: "checkmark.seal.fill")
                                        .font(.caption2)
                                        .foregroundStyle(.blue)
                                }
                            }
                            if let sub = person.subscriptionLabel {
                                Text(sub)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.orange)
                            }
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity)
                        .adaptiveGlass(in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private var messagesInboxSection: some View {
        if conversations.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "envelope.open")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
                Text(L("Сообщений пока нет.", lang: language))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 160)
        } else {
            LazyVStack(spacing: 10) {
                ForEach(conversations) { conv in
                    let otherUser = conv.users?.first(where: { $0.id != userId }) ?? conv.users?.first
                    Button {
                        if let otherUser {
                            messageRecipient = otherUser
                        }
                    } label: {
                        HStack(spacing: 12) {
                            AsyncImage(url: otherUser?.highResAvatarURL) { phase in
                                switch phase {
                                case .success(let image):
                                    image.resizable().aspectRatio(contentMode: .fill)
                                default:
                                    Circle().fill(Color.secondary.opacity(0.18))
                                        .overlay {
                                            Image(systemName: "person.fill")
                                                .foregroundStyle(.secondary)
                                        }
                                }
                            }
                            .frame(width: 44, height: 44)
                            .clipShape(Circle())

                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(otherUser?.username ?? "SoundCloud")
                                        .font(.subheadline.weight(.semibold))
                                    if conv.unread == true {
                                        Circle()
                                            .fill(Color.accentColor)
                                            .frame(width: 7, height: 7)
                                    }
                                }
                                Text(conv.lastMessage?.content ?? "")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(12)
                        .adaptiveGlass(in: RoundedRectangle(cornerRadius: 14, style: .continuous), interactive: true)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func toggleFollow() async {
        guard !isUpdatingFollow else { return }
        isUpdatingFollow = true
        followError = nil
        let targetState = !isFollowing
        isFollowing = targetState
        defer { isUpdatingFollow = false }

        do {
            try await SoundCloudAPI.shared.setFollowing(userId: userId, following: targetState)
        } catch {
            isFollowing = !targetState
            followError = error.localizedDescription
        }
    }

    private func loadProfile() async {
        isLoading = true
        errorMessage = nil
        followError = nil
        selectedPlaylist = nil
        selectedPlaylistTracks = []
        defer { isLoading = false }

        do {
            async let fetchedUser = SoundCloudAPI.shared.fetchUser(id: userId)
            async let fetchedTracks = SoundCloudAPI.shared.fetchUserTracks(userId: userId)
            async let fetchedTop = SoundCloudAPI.shared.fetchUserTopTracks(userId: userId)
            async let fetchedSpotlight = SoundCloudAPI.shared.fetchUserSpotlight(userId: userId)
            async let fetchedReposts = SoundCloudAPI.shared.fetchUserReposts(userId: userId)
            async let fetchedAlbums = SoundCloudAPI.shared.fetchUserAlbums(userId: userId)
            async let fetchedLikes = SoundCloudAPI.shared.fetchMyLikes(userId: userId)
            async let fetchedFollowers = SoundCloudAPI.shared.fetchUserFollowers(userId: userId)
            async let fetchedFollowings = SoundCloudAPI.shared.fetchUserFollowings(userId: userId)

            self.user = try await fetchedUser
            self.tracks = try await fetchedTracks
            self.topTracks = (try? await fetchedTop) ?? []
            self.spotlightTracks = (try? await fetchedSpotlight) ?? []
            self.repostTracks = (try? await fetchedReposts) ?? []
            self.albums = (try? await fetchedAlbums) ?? []
            self.likedTracks = (try? await fetchedLikes) ?? []
            self.followers = (try? await fetchedFollowers) ?? []
            self.followings = (try? await fetchedFollowings) ?? []

            if isOwnProfile {
                async let fetchedPlaylists = SoundCloudAPI.shared.fetchMyPlaylists(userId: userId)
                async let fetchedConversations = SoundCloudAPI.shared.fetchConversations()
                self.playlists = (try? await fetchedPlaylists) ?? []
                self.conversations = (try? await fetchedConversations) ?? []
                if !visibleProfileTabs.contains(activeSection), let firstTab = visibleProfileTabs.first {
                    activeSection = firstTab
                }
            } else {
                if await SoundCloudAPI.shared.isLoggedIn(),
                   let me = try? await SoundCloudAPI.shared.fetchMe(),
                   let myFollowings = try? await SoundCloudAPI.shared.fetchUserFollowings(userId: me.id) {
                    self.isFollowing = myFollowings.contains(where: { $0.id == userId })
                }
                if !visibleArtistTabs.contains(activeArtistSection), let firstTab = visibleArtistTabs.first {
                    activeArtistSection = firstTab
                }
            }
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    private func openPlaylist(_ playlist: SCPlaylist) async {
        selectedPlaylist = playlist
        isLoadingPlaylistTracks = true
        defer { isLoadingPlaylistTracks = false }

        do {
            selectedPlaylistTracks = try await SoundCloudAPI.shared.fetchPlaylistTracks(id: playlist.id)
        } catch {
            selectedPlaylistTracks = playlist.fullTracks
        }
    }

    private func pickAndUploadAvatar() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .webP, .heic]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.title = "Выберите новую аватарку"

        let handleSelection: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .OK, let url = panel.url,
                  let nsImage = NSImage(contentsOf: url),
                  let jpegData = self.convertToJPEG(nsImage) else {
                return
            }

            self.localAvatarImage = nsImage
            self.isUploadingAvatar = true
            self.avatarError = nil

            Task {
                defer { self.isUploadingAvatar = false }
                do {
                    let updated = try await SoundCloudAPI.shared.updateAvatar(jpegData: jpegData)
                    self.user = updated
                } catch {
                    self.avatarError = "Не удалось загрузить аватарку: \(error.localizedDescription)"
                }
            }
        }

        NSApp.activate(ignoringOtherApps: true)
        if let window = NSApp.keyWindow ?? NSApp.mainWindow {
            panel.beginSheetModal(for: window, completionHandler: handleSelection)
        } else {
            handleSelection(panel.runModal())
        }
    }

    private func convertToJPEG(_ image: NSImage) -> Data? {
        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData) else {
            return nil
        }
        return bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.85])
    }
}

struct EditProfileSheet: View {
    let user: SCUser
    var language: AppLanguage = .ru
    let onSaved: (SCUser) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var username: String
    @State private var fullName: String
    @State private var city: String
    @State private var bio: String
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(user: SCUser, language: AppLanguage = .ru, onSaved: @escaping (SCUser) -> Void) {
        self.user = user
        self.language = language
        self.onSaved = onSaved
        _username = State(initialValue: user.username)
        _fullName = State(initialValue: user.fullName ?? "")
        _city = State(initialValue: user.city ?? "")
        _bio = State(initialValue: user.description ?? "")
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(L("Редактировать профиль", lang: language))
                    .font(.headline)
                Spacer()
                Button(L("Отмена", lang: language)) {
                    dismiss()
                }
                Button(L("Сохранить", lang: language)) {
                    Task { await save() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isSaving || username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
            .background(.bar)

            Divider()

            Form {
                TextField(L("Никнейм (username)", lang: language), text: $username)
                TextField(L("Имя (full name)", lang: language), text: $fullName)
                TextField(L("Город", lang: language), text: $city)
                Section(L("О себе", lang: language)) {
                    TextEditor(text: $bio)
                        .frame(minHeight: 100)
                }
                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
            .formStyle(.grouped)
        }
        .frame(width: 440, height: 420)
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            let updated = try await SoundCloudAPI.shared.updateMe(
                username: username.trimmingCharacters(in: .whitespacesAndNewlines),
                fullName: fullName.trimmingCharacters(in: .whitespacesAndNewlines),
                city: city.trimmingCharacters(in: .whitespacesAndNewlines),
                description: bio
            )
            onSaved(updated)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct UploadTrackSheet: View {
    var language: AppLanguage = .ru
    let onUploaded: (SCTrack) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var genre = ""
    @State private var description = ""
    @State private var isPublic = true
    @State private var audioURL: URL?
    @State private var artworkJPEGData: Data?
    @State private var artworkPreview: NSImage?
    @State private var isUploading = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(L("Загрузить трек", lang: language))
                    .font(.headline)
                Spacer()
                Button(L("Отмена", lang: language)) {
                    dismiss()
                }
                Button(isUploading ? L("Загрузка...", lang: language) : L("Опубликовать", lang: language)) {
                    Task { await upload() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isUploading || audioURL == nil || title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
            .background(.bar)

            Divider()

            Form {
                Section(L("Аудиофайл", lang: language)) {
                    HStack {
                        Text(audioURL?.lastPathComponent ?? L("Файл не выбран", lang: language))
                            .foregroundStyle(audioURL == nil ? .secondary : .primary)
                            .lineLimit(1)
                        Spacer()
                        Button(L("Выбрать аудио...", lang: language)) {
                            pickAudioFile()
                        }
                    }
                }

                Section(L("Информация о треке", lang: language)) {
                    TextField(L("Название трека", lang: language), text: $title)
                    TextField(L("Жанр (например, Electronic)", lang: language), text: $genre)
                    Toggle(L("Публичный доступ", lang: language), isOn: $isPublic)
                }

                Section(L("Обложка (необязательно)", lang: language)) {
                    HStack(spacing: 12) {
                        if let artworkPreview {
                            Image(nsImage: artworkPreview)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 48, height: 48)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        Button(L("Выбрать обложку...", lang: language)) {
                            pickArtwork()
                        }
                    }
                }

                Section(L("Описание", lang: language)) {
                    TextEditor(text: $description)
                        .frame(minHeight: 70)
                }

                if let errorMessage {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                        Button(L("Открыть загрузку на soundcloud.com", lang: language)) {
                            if let url = URL(string: "https://soundcloud.com/upload") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                        .font(.caption)
                    }
                }
            }
            .formStyle(.grouped)
        }
        .frame(width: 480, height: 520)
    }

    private func pickAudioFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.mp3, .wav, .aiff, .mpeg4Audio, .audio]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.title = "Выберите аудиофайл"

        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK, let url = panel.url {
            audioURL = url
            if title.isEmpty {
                title = url.deletingPathExtension().lastPathComponent
            }
        }
    }

    private func pickArtwork() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .webP, .heic]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.title = "Выберите обложку трека"

        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK, let url = panel.url,
           let nsImage = NSImage(contentsOf: url),
           let tiff = nsImage.tiffRepresentation,
           let bitmap = NSBitmapImageRep(data: tiff),
           let jpeg = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.85]) {
            artworkPreview = nsImage
            artworkJPEGData = jpeg
        }
    }

    private func upload() async {
        guard let audioURL else { return }
        isUploading = true
        errorMessage = nil
        defer { isUploading = false }

        do {
            let uploaded = try await SoundCloudAPI.shared.uploadTrack(
                title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                genre: genre.trimmingCharacters(in: .whitespacesAndNewlines),
                description: description,
                isPublic: isPublic,
                audioFileURL: audioURL,
                artworkJPEGData: artworkJPEGData
            )
            onUploaded(uploaded)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct DirectMessageSheet: View {
    let recipient: SCUser
    var language: AppLanguage = .ru

    @Environment(\.dismiss) private var dismiss
    @State private var messages: [SCMessage] = []
    @State private var draft = ""
    @State private var isLoading = true
    @State private var isSending = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                AsyncImage(url: recipient.highResAvatarURL) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: .fill)
                    default:
                        Circle().fill(Color.secondary.opacity(0.2))
                    }
                }
                .frame(width: 34, height: 34)
                .clipShape(Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(recipient.username)
                        .font(.headline)
                    if let sub = recipient.subscriptionLabel {
                        Text(sub)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.orange)
                    }
                }

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .adaptiveGlass(in: Circle(), interactive: true)
            }
            .padding(16)

            Divider()

            ScrollView {
                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 180)
                } else if messages.isEmpty {
                    Text(L("Сообщений пока нет.", lang: language))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 180)
                } else {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(messages) { msg in
                            let isFromRecipient = msg.sender?.id == recipient.id || msg.senderId == recipient.id
                            HStack {
                                if !isFromRecipient { Spacer(minLength: 40) }
                                VStack(alignment: isFromRecipient ? .leading : .trailing, spacing: 3) {
                                    Text(msg.content ?? "")
                                        .font(.callout)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(
                                            isFromRecipient ? Color.secondary.opacity(0.18) : Color.accentColor.opacity(0.28),
                                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        )
                                }
                                if isFromRecipient { Spacer(minLength: 40) }
                            }
                        }
                    }
                    .padding(16)
                }
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 6)
            }

            Divider()

            HStack(spacing: 10) {
                TextField(L("Введите сообщение...", lang: language), text: $draft)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.secondary.opacity(0.12), in: .capsule)
                    .onSubmit {
                        Task { await send() }
                    }

                Button {
                    Task { await send() }
                } label: {
                    Text(L("Отправить", lang: language))
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
                .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending)
                .adaptiveGlass(in: Capsule(), tint: .accentColor.opacity(0.32), interactive: true)
            }
            .padding(14)
        }
        .frame(width: 440, height: 480)
        .task {
            await loadMessages()
        }
    }

    private func loadMessages() async {
        isLoading = true
        defer { isLoading = false }
        messages = (try? await SoundCloudAPI.shared.fetchConversationMessages(otherUserId: recipient.id)) ?? []
    }

    private func send() async {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isSending else { return }
        isSending = true
        errorMessage = nil
        defer { isSending = false }

        do {
            try await SoundCloudAPI.shared.sendDirectMessage(to: recipient.id, content: trimmed)
            draft = ""
            await loadMessages()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
