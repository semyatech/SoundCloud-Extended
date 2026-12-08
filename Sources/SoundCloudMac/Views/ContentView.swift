import SwiftUI

enum SidebarTab: String, CaseIterable, Identifiable {
    case profile = "Профиль"
    case home = "Главная"
    case search = "Поиск"
    case library = "Библиотека"
    case settings = "Настройки"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .profile: return "person.crop.circle"
        case .home: return "house.fill"
        case .search: return "magnifyingglass"
        case .library: return "heart.fill"
        case .settings: return "gearshape"
        }
    }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .profile: return L("Профиль", "Profile", lang: lang)
        case .home: return L("Главная", "Home", lang: lang)
        case .search: return L("Поиск", "Search", lang: lang)
        case .library: return L("Библиотека", "Library", lang: lang)
        case .settings: return L("Настройки", "Settings", lang: lang)
        }
    }
}

enum DetailRoute: Equatable {
    case search
    case queue
    case myMix
    case artist(userId: Int)
    case comments(track: SCTrack)
    case selection(card: SCSelectionCard)
}

struct NavHistoryState: Equatable {
    let tab: SidebarTab
    let route: DetailRoute?
}

enum AppTheme: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "Системная"
        case .light: return "Светлая"
        case .dark: return "Тёмная"
        }
    }

    func title(for lang: AppLanguage) -> String {
        L(title, lang: lang)
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    @MainActor
    var nsAppearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }
}

enum AppLayoutStyle: String, CaseIterable, Identifiable {
    case classic
    case visual

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .classic: return L("Классический", lang: lang)
        case .visual: return L("Мозаика", lang: lang)
        }
    }
}

enum AudioQualityPreference: String, CaseIterable, Identifiable {
    case auto
    case high
    case standard
    case dataSaver

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .auto: return L("Авто (максимальное)", lang: lang)
        case .high: return L("Высокое (HQ / AAC)", lang: lang)
        case .standard: return L("Стандартное (MP3 128 kbps)", lang: lang)
        case .dataSaver: return L("Экономия трафика", lang: lang)
        }
    }
}

enum LibrarySectionTab: String, CaseIterable, Identifiable {
    case tracks
    case playlists
    case following

    var id: String { rawValue }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .tracks: return L("Треки", lang: lang)
        case .playlists: return L("Плейлисты", lang: lang)
        case .following: return L("Любимые исполнители", lang: lang)
        }
    }
}

enum ChartGenre: String, CaseIterable, Identifiable {
    case all = "top hits"
    case electronic = "electronic"
    case hiphop = "hip hop"
    case ambient = "ambient"
    case house = "house"
    case rock = "rock"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "Популярное"
        case .electronic: return "Electronic"
        case .hiphop: return "Hip-Hop"
        case .ambient: return "Ambient"
        case .house: return "House"
        case .rock: return "Rock"
        }
    }
}

struct ContentView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Namespace private var navTabNamespace
    @State private var hoveredTab: SidebarTab?

    @State private var player = AudioPlayer.shared
    @State private var equalizer = EqualizerManager.shared
    @State private var keybindManager = KeybindManager.shared
    @State private var librarySortOrder: TrackSortOrder = .default
    @State private var selectionSortOrder: TrackSortOrder = .default
    @State private var previousVolume: Float = 0.8
    @State private var selectedTab: SidebarTab = .home
    @State private var activeRoute: DetailRoute?
    @State private var navHistoryBack: [NavHistoryState] = []
    @State private var navHistoryForward: [NavHistoryState] = []
    @State private var isNavigatingHistory = false
    @State private var lastNavState: NavHistoryState = NavHistoryState(tab: .home, route: nil)
    @State private var swipeAccumDX: CGFloat = 0
    @State private var swipeAccumDY: CGFloat = 0
    @State private var swipeHandledInGesture = false
    @State private var lastSwipeTime: TimeInterval = 0

    @State private var homeSelections: [SCSelectionSection] = []
    @State private var myMixTracks: [SCTrack] = []
    @State private var streamTracks: [SCTrack] = []
    @State private var playHistoryTracks: [SCTrack] = []
    @State private var suggestedArtists: [SCUser] = []
    @State private var followedUserIDs: Set<Int> = []
    @State private var selectedGenre: ChartGenre = .all
    @State private var chartTracks: [SCTrack] = []
    @State private var isLoadingCharts = false
    @State private var chartError: String?
    @State private var homeMainColumnHeight: CGFloat = 0
    @State private var sidebarTopHeight: CGFloat = 0

    @State private var activePlaylistTracks: [SCTrack] = []
    @State private var isLoadingActivePlaylist = false

    @State private var searchQuery = ""
    @State private var searchSuggestions: [String] = []
    @State private var suggestionTask: Task<Void, Never>?
    @State private var searchTracks: [SCTrack] = []
    @State private var searchArtists: [SCUser] = []
    @State private var searchAlbums: [SCPlaylist] = []
    @State private var isSearching = false
    @State private var searchError: String?
    @State private var isSearchInputVisible = true
    @State private var tabBeforeSearch: SidebarTab = .home
    @FocusState private var isSearchFocused: Bool

    @State private var myUser: SCUser?
    @State private var myLikes: [SCTrack] = []
    @State private var myPlaylists: [SCPlaylist] = []
    @State private var myFollowings: [SCUser] = []
    @State private var librarySection: LibrarySectionTab = .tracks
    @State private var libraryPlaylistSortOrder: PlaylistSortOrder = .default
    @State private var likedTrackIDs: Set<Int> = []
    @State private var likedPlaylistIDs: Set<String> = []
    @State private var repostedTrackIDs: Set<Int> = []
    @State private var downloadingTrackIDs: Set<Int> = []
    @State private var isDownloadingPlaylist = false
    @State private var downloadBannerMessage: String?
    @State private var isPlayerExpanded = false
    @State private var escMonitor: Any?
    @State private var isLoadingLibrary = false
    @State private var libraryError: String?
    @State private var isShowingLoginSheet = false
    @State private var manualOAuthInput = ""

    @AppStorage("sc_app_theme") private var selectedTheme: AppTheme = .system
    @AppStorage("sc_my_mix_favorite") private var isMyMixFavorite: Bool = false
    @AppStorage("sc_audio_quality") private var audioQuality: AudioQualityPreference = .auto
    @AppStorage("sc_layout_style") private var layoutStyle: AppLayoutStyle = .classic
    @AppStorage("sc_liquid_glass_amount") private var glassAmount: Double = 0.0
    @AppStorage("sc_app_language") private var selectedLanguage: AppLanguage = .ru
    @AppStorage("sc_app_icon") private var selectedIcon: AppIconStyle = .orange
    @AppStorage("sc_app_icon_tint") private var selectedIconTint: AppIconTint = .original
    @AppStorage("sc_app_icon_glass") private var isIconLiquidGlass: Bool = false
    @AppStorage("sc_menubar_enabled") private var isMenuBarEnabled: Bool = true
    @AppStorage("sc_menubar_label_style") private var menuBarLabelStyle: MenuBarLabelStyle = .trackTitle
    @AppStorage("sc_menubar_max_chars") private var menuBarMaxChars: Int = 24
    @AppStorage("sc_menubar_hide_when_idle") private var hideMenuBarWhenIdle: Bool = false
    @AppStorage("sc_menubar_show_artwork") private var menuBarShowArtwork: Bool = true
    @AppStorage("sc_menubar_show_progress") private var menuBarShowProgress: Bool = true
    @AppStorage("sc_menubar_show_volume") private var menuBarShowVolume: Bool = true
    @AppStorage("sc_menubar_keep_alive") private var menuBarKeepAlive: Bool = false
    @State private var isShowingSubscriptionsSheet = false
    @State private var customClientIDInput = ""
    @State private var activeClientID = "Автоопределение..."
    @State private var buildTapCount = 0

    private var hasActiveTrack: Bool {
        player.currentTrack != nil
    }

    private var bottomScrollPadding: CGFloat {
        hasActiveTrack ? 110 : 24
    }

    var body: some View {
        let isFullscreen = isPlayerExpanded && hasActiveTrack
        ZStack {
            ZStack(alignment: .top) {
                detailContent
                    .contentMargins(.top, 58, for: .scrollContent)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .animation(.spring(response: 0.32, dampingFraction: 0.86), value: selectedTab)

                topCapsuleNavBar
                    .padding(.top, 12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                ambientArtworkBackdrop
                    .ignoresSafeArea(.all)
            }
                .overlay(alignment: .bottom) {
                    VStack(spacing: 8) {
                        if let downloadBannerMessage {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                                Text(downloadBannerMessage)
                                    .font(.caption)
                                Spacer()
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .adaptiveGlass(in: Capsule())
                        }

                        if let playerError = player.errorMessage {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.yellow)
                                Text(playerError)
                                    .font(.caption)
                                Spacer()
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .adaptiveGlass(in: Capsule())
                        }

                        if hasActiveTrack {
                            PlayerBarView(
                                player: player,
                                language: selectedLanguage,
                                isQueueActive: activeRoute == .queue,
                                isLiked: player.currentTrack.map { likedTrackIDs.contains($0.id) } ?? false,
                                isReposted: player.currentTrack.map { repostedTrackIDs.contains($0.id) } ?? false,
                                isLoggedIn: myUser != nil,
                                isDownloading: player.currentTrack.map { downloadingTrackIDs.contains($0.id) } ?? false,
                                onToggleLike: { track in
                                    Task { await toggleLike(track: track) }
                                },
                                onToggleRepost: { track in
                                    Task { await toggleRepost(track: track) }
                                },
                                onDownload: { track in
                                    Task { await downloadTrack(track) }
                                },
                                onExpandPlayer: {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                        isPlayerExpanded = true
                                    }
                                },
                                onToggleQueue: {
                                    activeRoute = (activeRoute == .queue) ? nil : .queue
                                },
                                onOpenComments: { track in
                                    activeRoute = .comments(track: track)
                                },
                                onSelectArtist: { userId in
                                    activeRoute = .artist(userId: userId)
                                },
                                onStartRadio: { track in
                                    Task { await player.startRadio(from: track) }
                                }
                            )
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .animation(.spring(response: 0.32, dampingFraction: 0.86), value: hasActiveTrack)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 14)
                }
                .opacity(isFullscreen ? 0 : 1)
                .allowsHitTesting(!isFullscreen)

            if isFullscreen {
                NowPlayingFullView(
                    player: player,
                    language: selectedLanguage,
                    isLiked: player.currentTrack.map { likedTrackIDs.contains($0.id) } ?? false,
                    isReposted: player.currentTrack.map { repostedTrackIDs.contains($0.id) } ?? false,
                    isLoggedIn: myUser != nil,
                    isDownloading: player.currentTrack.map { downloadingTrackIDs.contains($0.id) } ?? false,
                    onToggleLike: { track in
                        Task { await toggleLike(track: track) }
                    },
                    onToggleRepost: { track in
                        Task { await toggleRepost(track: track) }
                    },
                    onDownload: { track in
                        Task { await downloadTrack(track) }
                    },
                    onSelectArtist: { userId in
                        activeRoute = .artist(userId: userId)
                    },
                    onOpenComments: { track in
                        activeRoute = .comments(track: track)
                    },
                    onClose: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            isPlayerExpanded = false
                        }
                    }
                )
                .toolbar(.hidden, for: .windowToolbar)
                .transition(.opacity)
                .zIndex(1)
            }
        }
        .onChange(of: isPlayerExpanded) { _, expanded in
            NSApp?.keyWindow?.titleVisibility = expanded ? .hidden : .visible
        }
        .onChange(of: selectedTab) { oldTab, newTab in
            if !isNavigatingHistory {
                activeRoute = nil
            }
            if newTab == .search && oldTab != .search {
                tabBeforeSearch = oldTab
                isSearchInputVisible = true
                Task { @MainActor in
                    isSearchFocused = true
                }
            }
            recordNavigationHistory()
        }
        .onChange(of: activeRoute) { _, _ in
            recordNavigationHistory()
        }
        .onChange(of: selectedTheme) { _, newTheme in
            applyThemeAppearance(newTheme)
        }
        .onChange(of: selectedIcon) { _, _ in
            applyAppIcon()
        }
        .onChange(of: selectedIconTint) { _, _ in
            applyAppIcon()
        }
        .onChange(of: isIconLiquidGlass) { _, _ in
            applyAppIcon()
        }
        .preferredColorScheme(selectedTheme.colorScheme)
        .frame(minWidth: 680, minHeight: 520)
        .onAppear {
            if escMonitor == nil {
                escMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .otherMouseUp, .swipe, .scrollWheel]) { event in
                    switch event.type {
                    case .otherMouseUp:
                        if event.buttonNumber == 3 {
                            goBack()
                            return nil
                        } else if event.buttonNumber == 4 {
                            goForward()
                            return nil
                        }
                        return event

                    case .swipe:
                        if event.deltaX > 0 {
                            goBack()
                            return nil
                        } else if event.deltaX < 0 {
                            goForward()
                            return nil
                        }
                        return event

                    case .scrollWheel:
                        guard event.hasPreciseScrollingDeltas,
                              event.momentumPhase == [],
                              NSApp.keyWindow?.attachedSheet == nil,
                              let window = event.window,
                              !isPointerOverHorizontalScrollView(in: window, at: event.locationInWindow) else {
                            return event
                        }
                        if event.phase == .began || event.phase == .mayBegin {
                            swipeAccumDX = 0
                            swipeAccumDY = 0
                            swipeHandledInGesture = false
                        }
                        swipeAccumDX += event.scrollingDeltaX
                        swipeAccumDY += event.scrollingDeltaY
                        let now = ProcessInfo.processInfo.systemUptime
                        if !swipeHandledInGesture,
                           now - lastSwipeTime > 0.35,
                           abs(swipeAccumDX) > 95,
                           abs(swipeAccumDX) > abs(swipeAccumDY) * 2.0 {
                            swipeHandledInGesture = true
                            lastSwipeTime = now
                            if swipeAccumDX > 0 {
                                goBack()
                            } else {
                                goForward()
                            }
                        }
                        if event.phase == .ended || event.phase == .cancelled {
                            swipeAccumDX = 0
                            swipeAccumDY = 0
                            swipeHandledInGesture = false
                        }
                        return event

                    case .keyDown:
                        if let recording = keybindManager.recordingAction {
                            if event.keyCode == 53 {
                                keybindManager.recordingAction = nil
                                return nil
                            }
                            if let shortcut = KeybindShortcut.from(event: event) {
                                keybindManager.setShortcut(shortcut, for: recording)
                                keybindManager.recordingAction = nil
                                return nil
                            }
                            return event
                        }

                        if event.keyCode == 53 {
                            if NSApp.keyWindow?.attachedSheet != nil { return event }
                            if isPlayerExpanded {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                    isPlayerExpanded = false
                                }
                                return nil
                            }
                            if activeRoute == .search && isSearchInputVisible {
                                dismissSearchBar()
                                return nil
                            }
                            if activeRoute != nil {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.84)) {
                                    activeRoute = nil
                                }
                                return nil
                            }
                            if selectedTab == .search {
                                if isSearchInputVisible {
                                    dismissSearchBar()
                                } else {
                                    withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                                        selectedTab = tabBeforeSearch
                                    }
                                }
                                return nil
                            }
                            if selectedTab != .home {
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                                    selectedTab = .home
                                }
                                return nil
                            }
                            return event
                        }

                        if NSApp.keyWindow?.attachedSheet != nil { return event }
                        if NSApp.keyWindow?.firstResponder is NSTextView { return event }

                        if let action = keybindManager.action(for: event) {
                            performKeybindAction(action)
                            return nil
                        }
                        return event

                    default:
                        return event
                    }
                }
            }
        }
        .onDisappear {
            if let escMonitor {
                NSEvent.removeMonitor(escMonitor)
                self.escMonitor = nil
            }
        }
        .task {
            applyThemeAppearance(selectedTheme)
            applyAppIcon()
            await refreshDisplayedClientID()
            await restoreSession()
            await loadHomeData()
        }
        .sheet(isPresented: $isShowingLoginSheet) {
            WebLoginSheet(language: selectedLanguage) { token in
                Task {
                    await SoundCloudAPI.shared.setOAuthToken(token)
                    await restoreSession()
                    await loadHomeData()
                }
            }
        }
        .sheet(isPresented: $isShowingSubscriptionsSheet) {
            SubscriptionsSheet(language: selectedLanguage)
        }
        .onReceive(NotificationCenter.default.publisher(for: .soundCloudAuthCallbackURL)) { note in
            guard let url = note.object as? URL else { return }
            let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
            let token = components?.queryItems?.first(where: { $0.name == "token" || $0.name == "access_token" })?.value
            if let token, !token.isEmpty {
                isShowingLoginSheet = false
                Task {
                    await SoundCloudAPI.shared.setOAuthToken(token)
                    await restoreSession()
                    await loadHomeData()
                }
            }
        }
    }

    @ViewBuilder
    private var ambientArtworkBackdrop: some View {
        if let url = player.currentTrack?.highResArtworkURL {
            GeometryReader { geo in
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .blur(radius: 95)
                            .opacity(0.22)
                            .drawingGroup()
                            .animation(.easeInOut(duration: 0.8), value: url)
                    }
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var detailContent: some View {
        if let activeRoute {
            switch activeRoute {
            case .search:
                searchView
            case .queue:
                queueView
            case .myMix:
                myMixDetailView
            case .artist(let userId):
                ArtistProfileView(
                    userId: userId,
                    player: player,
                    isOwnProfile: myUser?.id == userId,
                    language: selectedLanguage,
                    likedTrackIDs: likedTrackIDs,
                    likedPlaylistIDs: likedPlaylistIDs,
                    repostedTrackIDs: repostedTrackIDs,
                    downloadingTrackIDs: downloadingTrackIDs,
                    isDownloadingPlaylist: isDownloadingPlaylist,
                    onToggleLike: { track in
                        Task { await toggleLike(track: track) }
                    },
                    onTogglePlaylistLike: { playlist in
                        Task { await togglePlaylistLike(playlistId: String(playlist.id), title: playlist.title) }
                    },
                    onToggleRepost: { track in
                        Task { await toggleRepost(track: track) }
                    },
                    onDownload: { track in
                        Task { await downloadTrack(track) }
                    },
                    onDownloadPlaylist: { title, items in
                        Task { await downloadPlaylist(title: title, tracks: items) }
                    },
                    onSelectArtist: { id in
                        self.activeRoute = .artist(userId: id)
                    },
                    onSelectComments: { track in
                        self.activeRoute = .comments(track: track)
                    },
                    onBack: {
                        self.activeRoute = nil
                    }
                )
            case .comments(let track):
                TrackCommentsView(
                    track: track,
                    player: player,
                    language: selectedLanguage,
                    isLoggedIn: myUser != nil,
                    onSelectArtist: { id in
                        self.activeRoute = .artist(userId: id)
                    },
                    onBack: {
                        self.activeRoute = nil
                    }
                )
            case .selection(let card):
                selectionDetailView(card)
            }
        } else {
            switch selectedTab {
            case .home:
                homeView
            case .search:
                searchView
            case .library:
                libraryView
            case .profile:
                ownProfileView
            case .settings:
                settingsView
            }
        }
    }

    // MARK: - Home (like soundcloud.com)

    private var combinedRecentlyPlayed: [SCTrack] {
        var seen = Set<Int>()
        var result: [SCTrack] = []
        for track in player.recentlyPlayed + playHistoryTracks {
            if seen.insert(track.id).inserted {
                result.append(track)
            }
        }
        return result
    }

    private var newTracksArtists: [SCTrack] {
        let source = streamTracks.isEmpty ? chartTracks : streamTracks
        var seenUsers = Set<Int>()
        var unique: [SCTrack] = []
        for track in source {
            if seenUsers.insert(track.user.id).inserted {
                unique.append(track)
            }
            if unique.count >= 6 { break }
        }
        return unique
    }

    private var homeView: some View {
        GeometryReader { geo in
            ScrollView {
                Group {
                    if layoutStyle == .visual {
                        visualHomeContent
                    } else if geo.size.width >= 820 {
                        HStack(alignment: .top, spacing: 24) {
                            homeMainColumn
                                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                                .onGeometryChange(for: CGFloat.self) { proxy in
                                    proxy.size.height
                                } action: { newHeight in
                                    homeMainColumnHeight = newHeight
                                }
                            homeRightSidebar(isSideBySide: true)
                                .frame(width: 260, alignment: .topLeading)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 28) {
                            homeMainColumn
                            homeRightSidebar(isSideBySide: false)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 18)
                .padding(.bottom, bottomScrollPadding)
            }
        }
    }

    private func refreshMyMix() {
        var seen = Set<Int>()
        var pool: [SCTrack] = []
        for track in streamTracks + myLikes + playHistoryTracks + chartTracks {
            if seen.insert(track.id).inserted {
                pool.append(track)
            }
        }
        pool.shuffle()
        myMixTracks = Array(pool.prefix(30))
    }

    private var myMixBannerCard: some View {
        let tracks = myMixTracks
        let previewCovers = Array(tracks.prefix(3))
        return Button {
            activeRoute = .myMix
        } label: {
            ZStack {
                LinearGradient(
                    colors: [
                        Color.orange.opacity(0.45),
                        Color.pink.opacity(0.35),
                        Color.purple.opacity(0.40)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                HStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L("Мой микс", lang: selectedLanguage))
                            .font(.title.bold())
                            .foregroundStyle(.white)

                        Text("\(L("Персональная подборка", lang: selectedLanguage)) • \(tracks.count) \(L("треков", lang: selectedLanguage))")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.82))

                        HStack(spacing: 10) {
                            Button {
                                if let first = tracks.first {
                                    player.play(track: first, in: tracks)
                                }
                            } label: {
                                Label(L("Слушать", lang: selectedLanguage), systemImage: "play.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 7)
                                    .background(Color.white, in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .contentShape(Capsule())

                            Label(L("Открыть", lang: selectedLanguage), systemImage: "chevron.right")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(Color.white.opacity(0.18), in: Capsule())

                            Button {
                                isMyMixFavorite.toggle()
                                showTemporaryBanner(
                                    L(isMyMixFavorite ? "Добавлено в избранное" : "Убрано из избранного", lang: selectedLanguage)
                                )
                            } label: {
                                Image(systemName: isMyMixFavorite ? "heart.fill" : "heart")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(isMyMixFavorite ? Color.pink : Color.white)
                                    .frame(width: 34, height: 34)
                                    .background(
                                        isMyMixFavorite ? Color.pink.opacity(0.28) : Color.white.opacity(0.18),
                                        in: Circle()
                                    )
                            }
                            .buttonStyle(.plain)
                            .contentShape(Circle())
                            .help(L(isMyMixFavorite ? "Убрать из избранного" : "Добавить в избранное", lang: selectedLanguage))
                        }
                        .padding(.top, 4)
                    }

                    Spacer()

                    ZStack {
                        ForEach(Array(previewCovers.enumerated()), id: \.element.id) { idx, track in
                            CachedAsyncImage(url: track.highResArtworkURL) {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color.white.opacity(0.15))
                            }
                            .frame(width: 84, height: 84)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .shadow(color: .black.opacity(0.35), radius: 8, y: 4)
                            .rotationEffect(.degrees(Double(idx - 1) * 7))
                            .offset(x: CGFloat(idx - 1) * 24, y: CGFloat(abs(idx - 1)) * 4)
                        }
                    }
                    .frame(width: 150, height: 100)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
            }
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .adaptiveGlass(in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var myMixDetailView: some View {
        let tracks = myMixTracks
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Button {
                    activeRoute = nil
                } label: {
                    Label(L("Назад", lang: selectedLanguage), systemImage: "chevron.left")
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .adaptiveGlass(in: Capsule(), interactive: true)
                .padding(.top, 44)

                HStack(spacing: 18) {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [.orange, .pink, .purple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 110, height: 110)
                        .overlay {
                            Image(systemName: "sparkles")
                                .font(.system(size: 40, weight: .bold))
                                .foregroundStyle(.white)
                        }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(L("Мой микс", lang: selectedLanguage))
                            .font(.title.bold())
                        Text("\(L("Персональная подборка", lang: selectedLanguage)) • \(tracks.count) \(L("треков", lang: selectedLanguage))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        if !tracks.isEmpty {
                            HStack(spacing: 10) {
                                Button {
                                    player.play(track: tracks[0], in: tracks)
                                } label: {
                                    Label(L("Слушать всё", "Play All", lang: selectedLanguage), systemImage: "play.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 6)
                                }
                                .buttonStyle(.plain)
                                .adaptiveGlass(in: Capsule(), interactive: true)

                                Button {
                                    isMyMixFavorite.toggle()
                                    showTemporaryBanner(
                                        L(isMyMixFavorite ? "Добавлено в избранное" : "Убрано из избранного", lang: selectedLanguage)
                                    )
                                } label: {
                                    Label(
                                        L(isMyMixFavorite ? "Убрать из избранного" : "Добавить в избранное", lang: selectedLanguage),
                                        systemImage: isMyMixFavorite ? "heart.fill" : "heart"
                                    )
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(isMyMixFavorite ? Color.pink : Color.primary)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 6)
                                    .adaptiveGlass(in: Capsule(), tint: isMyMixFavorite ? .pink.opacity(0.24) : nil)
                                }
                                .buttonStyle(.plain)
                                .contentShape(Capsule())

                                Button {
                                    Task { await downloadPlaylist(title: L("Мой микс", lang: selectedLanguage), tracks: tracks) }
                                } label: {
                                    Label(
                                        isDownloadingPlaylist
                                            ? L("Скачивание...", "Downloading...", lang: selectedLanguage)
                                            : L("Скачать плейлист", "Download Playlist", lang: selectedLanguage),
                                        systemImage: "arrow.down.circle.fill"
                                    )
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 6)
                                }
                                .buttonStyle(.plain)
                                .disabled(isDownloadingPlaylist)
                                .adaptiveGlass(in: Capsule(), tint: .accentColor.opacity(0.28), interactive: true)
                            }
                            .padding(.top, 4)
                        }
                    }
                }

                if layoutStyle == .visual {
                    visualMosaicGrid(tracks: tracks)
                } else {
                    LazyVStack(spacing: 4) {
                        ForEach(tracks) { track in
                            TrackRowView(
                                track: track,
                                language: selectedLanguage,
                                isCurrent: player.currentTrack?.id == track.id,
                                isPlaying: player.currentTrack?.id == track.id && player.isPlaying,
                                isLiked: likedTrackIDs.contains(track.id),
                                isReposted: repostedTrackIDs.contains(track.id),
                                isDownloading: downloadingTrackIDs.contains(track.id),
                                onTap: {
                                    if player.currentTrack?.id == track.id {
                                        player.togglePlayPause()
                                    } else {
                                        player.play(track: track, in: tracks)
                                    }
                                },
                                onArtistTap: { userId in
                                    activeRoute = .artist(userId: userId)
                                },
                                onLikeTap: {
                                    Task { await toggleLike(track: track) }
                                },
                                onRepostTap: {
                                    Task { await toggleRepost(track: track) }
                                },
                                onDownloadTap: {
                                    Task { await downloadTrack(track) }
                                },
                                onCommentsTap: { selectedTrack in
                                    activeRoute = .comments(track: selectedTrack)
                                },
                                onRadioTap: radioAction
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 18)
            .padding(.bottom, bottomScrollPadding)
        }
    }

    private var visualHomeContent: some View {
        var seen = Set<Int>()
        var allMosaicTracks: [SCTrack] = []
        for track in chartTracks + streamTracks + combinedRecentlyPlayed {
            if seen.insert(track.id).inserted {
                allMosaicTracks.append(track)
            }
        }
        var seenSel = Set<String>()
        let allSelections = homeSelections
            .compactMap(\.items?.collection)
            .flatMap { $0 }
            .filter { seenSel.insert($0.id).inserted }

        return VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 10) {
                if !suggestedArtists.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: 10) {
                            ForEach(suggestedArtists) { artist in
                                Button {
                                    activeRoute = .artist(userId: artist.id)
                                } label: {
                                    HStack(spacing: 8) {
                                        CachedAsyncImage(url: artist.highResAvatarURL) {
                                            Circle().fill(Color.secondary.opacity(0.25))
                                        }
                                        .frame(width: 24, height: 24)
                                        .clipShape(Circle())

                                        Text(artist.username)
                                            .font(.caption.weight(.semibold))
                                            .lineLimit(1)
                                    }
                                    .padding(.leading, 5)
                                    .padding(.trailing, 12)
                                    .padding(.vertical, 5)
                                    .adaptiveGlass(in: Capsule())
                                }
                                .buttonStyle(.plain)
                                .contentShape(Capsule())
                            }
                        }
                        .padding(.vertical, 2)
                        .horizontalMouseScroll()
                    }
                } else {
                    Spacer()
                }

                Button {
                    Task {
                        await restoreSession()
                        await loadHomeData()
                    }
                } label: {
                    if isLoadingCharts {
                        ProgressView()
                            .controlSize(.small)
                            .frame(width: 30, height: 30)
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 13, weight: .semibold))
                            .frame(width: 30, height: 30)
                            .adaptiveGlass(in: Circle())
                    }
                }
                .buttonStyle(.plain)
                .contentShape(Circle())
                .disabled(isLoadingCharts)
                .help(L("Обновить", lang: selectedLanguage))
            }

            if !myMixTracks.isEmpty {
                myMixBannerCard
            }

            if !allMosaicTracks.isEmpty {
                visualMosaicGrid(tracks: allMosaicTracks)
            }

            if !allSelections.isEmpty {
                Text(L("Подборки", lang: selectedLanguage))
                    .font(.title2.bold())
                    .padding(.top, 8)

                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 165, maximum: 210), spacing: 12)],
                    spacing: 12
                ) {
                    ForEach(allSelections) { playlist in
                        Button {
                            if playlist.kind == "user", let uid = Int(playlist.id) {
                                activeRoute = .artist(userId: uid)
                            } else {
                                activeRoute = .selection(card: playlist)
                            }
                        } label: {
                            ZStack(alignment: .bottomLeading) {
                                Color.clear
                                    .aspectRatio(1, contentMode: .fit)
                                    .overlay {
                                        CachedAsyncImage(url: playlist.highResArtworkURL) {
                                            Rectangle().fill(Color.secondary.opacity(0.18))
                                        }
                                    }
                                    .clipped()
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                                LinearGradient(
                                    colors: [.clear, Color.black.opacity(0.72)],
                                    startPoint: .center,
                                    endPoint: .bottom
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                                Text(playlist.title)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                                    .lineLimit(2)
                                    .padding(10)
                            }
                        }
                        .buttonStyle(.plain)
                        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }
        }
    }

    private var homeMainColumn: some View {
        VStack(alignment: .leading, spacing: 30) {
                    if !myMixTracks.isEmpty {
                        myMixBannerCard
                    }

                    // 2. Recently Played
                    if !combinedRecentlyPlayed.isEmpty {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Recently Played")
                                .font(.title2.bold())

                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(spacing: 16) {
                                    ForEach(combinedRecentlyPlayed.prefix(10)) { track in
                                        TrackCardView(
                                            track: track,
                                            isCurrent: player.currentTrack?.id == track.id,
                                            isPlaying: player.currentTrack?.id == track.id && player.isPlaying,
                                            onTap: {
                                                if player.currentTrack?.id == track.id {
                                                    player.togglePlayPause()
                                                } else {
                                                    player.play(track: track, in: combinedRecentlyPlayed)
                                                }
                                            },
                                            onArtistTap: { userId in
                                                activeRoute = .artist(userId: userId)
                                            }
                                        )
                                        .frame(width: 158)
                                    }
                                }
                                .padding(.vertical, 4)
                                .horizontalMouseScroll()
                            }
                        }
                    }

                    // 3. Curated Mixed Selections
                    ForEach(homeSelections) { section in
                        if let items = section.items?.collection, !items.isEmpty {
                            VStack(alignment: .leading, spacing: 14) {
                                Text(section.title ?? "Подборка")
                                    .font(.title2.bold())

                                ScrollView(.horizontal, showsIndicators: false) {
                                    LazyHStack(spacing: 16) {
                                        ForEach(items) { playlist in
                                            Button {
                                                if playlist.kind == "user", let uid = Int(playlist.id) {
                                                    activeRoute = .artist(userId: uid)
                                                } else {
                                                    activeRoute = .selection(card: playlist)
                                                }
                                            } label: {
                                                VStack(alignment: .leading, spacing: 8) {
                                                    CachedAsyncImage(url: playlist.highResArtworkURL) {
                                                        Rectangle()
                                                            .fill(Color.secondary.opacity(0.18))
                                                            .overlay {
                                                                Image(systemName: "music.note.list")
                                                                    .font(.largeTitle)
                                                                    .foregroundStyle(.secondary)
                                                            }
                                                    }
                                                    .frame(width: 158, height: 158)
                                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                                                    VStack(alignment: .leading, spacing: 2) {
                                                        Text(playlist.title)
                                                            .font(.subheadline.weight(.semibold))
                                                            .lineLimit(1)
                                                        Text(playlist.user?.username ?? "\(playlist.trackCount ?? 0) треков")
                                                            .font(.caption)
                                                            .foregroundStyle(.secondary)
                                                            .lineLimit(1)
                                                    }
                                                    .frame(width: 158, alignment: .leading)
                                                }
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                    .padding(.vertical, 4)
                                    .horizontalMouseScroll()
                                }
                            }
                        }
                    }
        }
    }

    private func homeRightSidebar(isSideBySide: Bool) -> some View {
        let sourceTracks = myLikes.isEmpty ? chartTracks : myLikes
        let maxLikesCount: Int = {
            guard isSideBySide, homeMainColumnHeight > 0 else { return 10 }
            let availableForRows = max(250, homeMainColumnHeight - sidebarTopHeight - 58)
            let rowStep: CGFloat = 50
            return max(5, Int((availableForRows / rowStep).rounded(.down)))
        }()
        let sidebarTracks = Array(sourceTracks.prefix(maxLikesCount))

        return VStack(alignment: .leading, spacing: 26) {
            VStack(alignment: .leading, spacing: 26) {
                    if !newTracksArtists.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("NEW TRACKS")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                                .tracking(0.6)

                            HStack(spacing: 14) {
                                ForEach(newTracksArtists.prefix(3)) { track in
                                    Button {
                                        activeRoute = .artist(userId: track.user.id)
                                    } label: {
                                        VStack(spacing: 6) {
                                            ZStack(alignment: .topTrailing) {
                                                AsyncImage(url: track.user.highResAvatarURL ?? track.smallArtworkURL) { phase in
                                                    switch phase {
                                                    case .success(let image):
                                                        image
                                                            .resizable()
                                                            .aspectRatio(contentMode: .fill)
                                                    default:
                                                        Circle()
                                                            .fill(Color.secondary.opacity(0.2))
                                                    }
                                                }
                                                .frame(width: 64, height: 64)
                                                .clipShape(Circle())

                                                Image(systemName: "waveform.circle.fill")
                                                    .font(.system(size: 16))
                                                    .foregroundStyle(Color.primary, Color(nsColor: .windowBackgroundColor))
                                                    .offset(x: 2, y: -2)
                                            }

                                            Text(track.user.username)
                                                .font(.caption)
                                                .lineLimit(1)
                                                .frame(width: 68)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("ARTISTS YOU SHOULD FOLLOW")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                                .tracking(0.6)
                            Spacer()
                            Button("Refresh list") {
                                Task { await refreshSuggestedArtists() }
                            }
                            .buttonStyle(.plain)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }

                        if suggestedArtists.isEmpty {
                            Text("Загрузка рекомендаций...")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            VStack(spacing: 12) {
                                ForEach(suggestedArtists.prefix(4)) { artist in
                                    HStack(spacing: 10) {
                                        Button {
                                            activeRoute = .artist(userId: artist.id)
                                        } label: {
                                            AsyncImage(url: artist.highResAvatarURL) { phase in
                                                switch phase {
                                                case .success(let image):
                                                    image
                                                        .resizable()
                                                        .aspectRatio(contentMode: .fill)
                                                default:
                                                    Circle()
                                                        .fill(Color.secondary.opacity(0.2))
                                                }
                                            }
                                            .frame(width: 42, height: 42)
                                            .clipShape(Circle())
                                        }
                                        .buttonStyle(.plain)

                                        Button {
                                            activeRoute = .artist(userId: artist.id)
                                        } label: {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(artist.username)
                                                    .font(.subheadline.weight(.semibold))
                                                    .lineLimit(1)
                                                HStack(spacing: 8) {
                                                    Label("\(artist.followersCount ?? 0)", systemImage: "person.2.fill")
                                                    Label("\(artist.trackCount ?? 0)", systemImage: "waveform")
                                                }
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                            }
                                        }
                                        .buttonStyle(.plain)

                                        Spacer()

                                        let isFollowing = followedUserIDs.contains(artist.id)
                                        Button {
                                            Task { await toggleFollow(userId: artist.id) }
                                        } label: {
                                            Text(isFollowing ? "Following" : "Follow")
                                                .font(.caption.weight(.semibold))
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 6)
                                        }
                                        .buttonStyle(.plain)
                                        .adaptiveGlass(
                                            in: Capsule(),
                                            tint: isFollowing ? .accentColor.opacity(0.3) : nil,
                                            interactive: true
                                        )
                                    }
                                }
                            }
                        }
                    }

                    // ARTIST TOOLS (compact 2x2 grid)
                    VStack(alignment: .leading, spacing: 10) {
                        Text("ARTIST TOOLS")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            .tracking(0.6)

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                            compactToolButton(title: "Amplify", icon: "bolt.fill", url: "https://artists.soundcloud.com/amplify")
                            compactToolButton(title: "Replace", icon: "arrow.triangle.2.circlepath", url: "https://artists.soundcloud.com/")
                            compactToolButton(title: "Distribute", icon: "globe", url: "https://artists.soundcloud.com/distribute")
                            compactToolButton(title: "Master", icon: "slider.vertical.3", url: "https://artists.soundcloud.com/mastering")
                        }
                    }
            }
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.height
            } action: { newHeight in
                sidebarTopHeight = newHeight
            }

                    // LIKES / QUICK PICKS
                    if !sidebarTracks.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text(myLikes.isEmpty ? "TRENDING NOW" : "LIKES")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.secondary)
                                    .tracking(0.6)
                                Spacer()
                                if !myLikes.isEmpty {
                                    Button("View all") {
                                        selectedTab = .library
                                    }
                                    .buttonStyle(.plain)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                }
                            }

                            VStack(spacing: 10) {
                                ForEach(sidebarTracks) { track in
                                    let isCurrent = (player.currentTrack?.id == track.id)
                                    Button {
                                        if isCurrent {
                                            player.togglePlayPause()
                                        } else {
                                            player.play(track: track, in: sourceTracks)
                                        }
                                    } label: {
                                        HStack(spacing: 10) {
                                            CachedAsyncImage(url: track.smallArtworkURL) {
                                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                    .fill(Color.secondary.opacity(0.2))
                                            }
                                            .frame(width: 40, height: 40)
                                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(track.title)
                                                    .font(.subheadline.weight(.medium))
                                                    .foregroundStyle(isCurrent ? Color.accentColor : Color.primary)
                                                    .lineLimit(1)
                                                Text(track.user.username)
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                                    .lineLimit(1)
                                            }
                                            Spacer()
                                        }
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }

    private func compactToolButton(title: String, icon: String, url: String) -> some View {
        Button {
            if let link = URL(string: url) {
                NSWorkspace.shared.open(link)
            }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                Text(title)
                    .font(.caption2.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .adaptiveGlass(in: RoundedRectangle(cornerRadius: 12, style: .continuous), interactive: true)
        }
        .buttonStyle(.plain)
    }

    private func selectionDetailView(_ card: SCSelectionCard) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Button {
                    activeRoute = nil
                } label: {
                    Label(L("Назад", lang: selectedLanguage), systemImage: "chevron.left")
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .adaptiveGlass(in: Capsule(), interactive: true)
                .padding(.top, 44)

                HStack(spacing: 18) {
                    AsyncImage(url: card.highResArtworkURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        default:
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.secondary.opacity(0.2))
                        }
                    }
                    .frame(width: 110, height: 110)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    VStack(alignment: .leading, spacing: 6) {
                        Text(card.title)
                            .font(.title.bold())
                        if let author = card.user {
                            Button {
                                activeRoute = .artist(userId: author.id)
                            } label: {
                                Text(author.username)
                                    .font(.subheadline)
                                    .foregroundStyle(Color.accentColor)
                            }
                            .buttonStyle(.plain)
                        }
                        if !activePlaylistTracks.isEmpty {
                            HStack(spacing: 10) {
                                Button {
                                    player.play(track: activePlaylistTracks[0], in: activePlaylistTracks)
                                } label: {
                                    Label(L("Слушать всё", "Play All", lang: selectedLanguage), systemImage: "play.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 6)
                                }
                                .buttonStyle(.plain)
                                .adaptiveGlass(in: Capsule(), interactive: true)

                                if !card.isSystemPlaylist {
                                    let isPlaylistLiked = likedPlaylistIDs.contains(card.id)
                                    Button {
                                        Task { await togglePlaylistLike(playlistId: card.id, title: card.title) }
                                    } label: {
                                        Label(
                                            L(isPlaylistLiked ? "Убрать из избранного" : "Добавить в избранное", lang: selectedLanguage),
                                            systemImage: isPlaylistLiked ? "heart.fill" : "heart"
                                        )
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(isPlaylistLiked ? Color.pink : Color.primary)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 6)
                                        .adaptiveGlass(in: Capsule(), tint: isPlaylistLiked ? .pink.opacity(0.24) : nil)
                                    }
                                    .buttonStyle(.plain)
                                    .contentShape(Capsule())
                                }

                                if let shareURL = card.permalinkURL.flatMap(URL.init(string:)) {
                                    ShareLink(item: shareURL) {
                                        Label(L("Поделиться", lang: selectedLanguage), systemImage: "square.and.arrow.up")
                                            .font(.subheadline.weight(.semibold))
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 6)
                                            .adaptiveGlass(in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                    .contentShape(Capsule())
                                }

                                if activePlaylistTracks.count > 1 {
                                    Menu {
                                        Picker(L("Сортировка", lang: selectedLanguage), selection: $selectionSortOrder) {
                                            ForEach(TrackSortOrder.allCases) { order in
                                                Text(order.title(for: selectedLanguage)).tag(order)
                                            }
                                        }
                                    } label: {
                                        Label(selectionSortOrder.title(for: selectedLanguage), systemImage: "arrow.up.arrow.down")
                                            .font(.subheadline.weight(.semibold))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .adaptiveGlass(in: Capsule())
                                    }
                                    .menuStyle(.borderlessButton)
                                    .fixedSize()
                                }

                                Button {
                                    Task { await downloadPlaylist(title: card.title, tracks: activePlaylistTracks) }
                                } label: {
                                    Label(
                                        isDownloadingPlaylist
                                            ? L("Скачивание...", "Downloading...", lang: selectedLanguage)
                                            : L("Скачать плейлист", "Download Playlist", lang: selectedLanguage),
                                        systemImage: "arrow.down.circle.fill"
                                    )
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 6)
                                }
                                .buttonStyle(.plain)
                                .disabled(isDownloadingPlaylist)
                                .adaptiveGlass(in: Capsule(), tint: .accentColor.opacity(0.28), interactive: true)
                            }
                        }
                    }
                }

                if isLoadingActivePlaylist {
                    ProgressView(L("Загрузка треков подборки...", lang: selectedLanguage))
                        .frame(maxWidth: .infinity, minHeight: 160)
                } else if activePlaylistTracks.isEmpty {
                    Text(L("В этой подборке пока нет доступных треков.", lang: selectedLanguage))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 30)
                } else {
                    let sortedPlaylistTracks = selectionSortOrder.sorted(activePlaylistTracks)
                    LazyVStack(spacing: 4) {
                        ForEach(sortedPlaylistTracks) { track in
                            TrackRowView(
                                track: track,
                                language: selectedLanguage,
                                isCurrent: player.currentTrack?.id == track.id,
                                isPlaying: player.currentTrack?.id == track.id && player.isPlaying,
                                isLiked: likedTrackIDs.contains(track.id),
                                isReposted: repostedTrackIDs.contains(track.id),
                                isDownloading: downloadingTrackIDs.contains(track.id),
                                onTap: {
                                    if player.currentTrack?.id == track.id {
                                        player.togglePlayPause()
                                    } else {
                                        player.play(track: track, in: sortedPlaylistTracks)
                                    }
                                },
                                onArtistTap: { userId in
                                    activeRoute = .artist(userId: userId)
                                },
                                onLikeTap: {
                                    Task { await toggleLike(track: track) }
                                },
                                onRepostTap: {
                                    Task { await toggleRepost(track: track) }
                                },
                                onDownloadTap: {
                                    Task { await downloadTrack(track) }
                                },
                                onCommentsTap: { selectedTrack in
                                    activeRoute = .comments(track: selectedTrack)
                                },
                                onRadioTap: radioAction
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 18)
            .padding(.bottom, bottomScrollPadding)
        }
        .task(id: card.id) {
            isLoadingActivePlaylist = true
            defer { isLoadingActivePlaylist = false }
            activePlaylistTracks = (try? await SoundCloudAPI.shared.fetchSelectionCardTracks(card)) ?? []
        }
    }

    // MARK: - Search

    private var searchView: some View {
        VStack(spacing: 10) {
            if isSearchInputVisible {
                VStack(spacing: 6) {
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(.secondary)
                        TextField(
                            L("Артист, трек или ссылка soundcloud.com/...", lang: selectedLanguage),
                            text: $searchQuery
                        )
                        .focused($isSearchFocused)
                        .textFieldStyle(.plain)
                        .font(.body)
                        .onSubmit {
                            searchSuggestions = []
                            isSearchFocused = false
                            NSApp.keyWindow?.makeFirstResponder(nil)
                            Task { await performSearch() }
                        }
                        .onChange(of: searchQuery) { _, newValue in
                            suggestionTask?.cancel()
                            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                            if trimmed.count < 2 || trimmed.contains("soundcloud.com") {
                                searchSuggestions = []
                                return
                            }
                            suggestionTask = Task {
                                try? await Task.sleep(for: .milliseconds(200))
                                guard !Task.isCancelled else { return }
                                let results = await SoundCloudAPI.shared.fetchSearchSuggestions(query: trimmed)
                                if !Task.isCancelled {
                                    searchSuggestions = results
                                }
                            }
                        }

                        if !searchQuery.isEmpty {
                            Button {
                                searchQuery = ""
                                searchSuggestions = []
                                searchTracks = []
                                searchArtists = []
                                searchAlbums = []
                                searchError = nil
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            searchSuggestions = []
                            isSearchFocused = false
                            NSApp.keyWindow?.makeFirstResponder(nil)
                            Task { await performSearch() }
                        } label: {
                            Text(L("Поиск", lang: selectedLanguage))
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                        .adaptiveGlass(in: Capsule(), interactive: true)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .adaptiveGlass(in: Capsule())

                    if !searchSuggestions.isEmpty {
                        VStack(alignment: .leading, spacing: 2) {
                            ForEach(searchSuggestions, id: \.self) { suggestion in
                                Button {
                                    searchQuery = suggestion
                                    searchSuggestions = []
                                    isSearchFocused = false
                                    NSApp.keyWindow?.makeFirstResponder(nil)
                                    Task { await performSearch() }
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: "magnifyingglass")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        Text(suggestion)
                                            .font(.subheadline)
                                            .lineLimit(1)
                                        Spacer()
                                        Image(systemName: "arrow.up.left")
                                            .font(.caption2)
                                            .foregroundStyle(.tertiary)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 6)
                        .adaptiveGlass(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 64)
                .transition(.move(edge: .top).combined(with: .opacity))
            } else {
                HStack {
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                            isSearchInputVisible = true
                        }
                        Task { @MainActor in
                            isSearchFocused = true
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "magnifyingglass")
                                .font(.caption.weight(.semibold))
                            Text(searchQuery.isEmpty ? L("Поиск", lang: selectedLanguage) : searchQuery)
                                .font(.caption.weight(.medium))
                                .lineLimit(1)
                        }
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .adaptiveGlass(in: Capsule(), interactive: true)

                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.top, 60)
                .transition(.opacity)
            }

            Group {
                if isSearching {
                    ProgressView(L("Поиск в SoundCloud...", lang: selectedLanguage))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let searchError {
                    VStack(spacing: 8) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text(searchError)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if searchTracks.isEmpty && searchArtists.isEmpty && searchAlbums.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "waveform.circle")
                            .font(.system(size: 52))
                            .foregroundStyle(.secondary)
                        Text(L("Поиск по SoundCloud", lang: selectedLanguage))
                            .font(.title3.weight(.semibold))
                        Text(L("Введите название трека, артиста или вставьте ссылку soundcloud.com/... в строку поиска сверху", lang: selectedLanguage))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 380)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        if !searchArtists.isEmpty {
                            if layoutStyle == .visual {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    LazyHStack(spacing: 10) {
                                        ForEach(searchArtists) { artist in
                                            Button {
                                                activeRoute = .artist(userId: artist.id)
                                            } label: {
                                                HStack(spacing: 8) {
                                                    CachedAsyncImage(url: artist.highResAvatarURL) {
                                                        Circle().fill(Color.secondary.opacity(0.25))
                                                    }
                                                    .frame(width: 24, height: 24)
                                                    .clipShape(Circle())

                                                    Text(artist.username)
                                                        .font(.caption.weight(.semibold))
                                                        .lineLimit(1)
                                                }
                                                .padding(.leading, 5)
                                                .padding(.trailing, 12)
                                                .padding(.vertical, 5)
                                                .adaptiveGlass(in: Capsule())
                                            }
                                            .buttonStyle(.plain)
                                            .contentShape(Capsule())
                                        }
                                    }
                                    .padding(.vertical, 4)
                                    .horizontalMouseScroll()
                                }
                            } else {
                                Text(L("Исполнители", "Artists", lang: selectedLanguage))
                                    .font(.title3.bold())
                                    .padding(.top, 4)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    LazyHStack(spacing: 18) {
                                        ForEach(searchArtists) { artist in
                                            Button {
                                                activeRoute = .artist(userId: artist.id)
                                            } label: {
                                                VStack(spacing: 8) {
                                                    CachedAsyncImage(url: artist.highResAvatarURL) {
                                                        Circle().fill(Color.secondary.opacity(0.18))
                                                            .overlay {
                                                                Image(systemName: "person.fill")
                                                                    .foregroundStyle(.secondary)
                                                            }
                                                    }
                                                    .frame(width: 96, height: 96)
                                                    .clipShape(Circle())

                                                    Text(artist.username)
                                                        .font(.subheadline.weight(.semibold))
                                                        .lineLimit(1)
                                                        .frame(width: 110)

                                                    Text("\(artist.followersCount ?? 0) " + L("подписчиков", "followers", lang: selectedLanguage))
                                                        .font(.caption2)
                                                        .foregroundStyle(.secondary)
                                                }
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                        }

                        if !searchAlbums.isEmpty {
                            Text(L("Альбомы", "Albums", lang: selectedLanguage))
                                .font(.title3.bold())
                                .padding(.top, 12)

                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(spacing: 16) {
                                    ForEach(searchAlbums) { album in
                                        Button {
                                            activeRoute = .selection(card: SCSelectionCard(album: album))
                                        } label: {
                                            VStack(alignment: .leading, spacing: 6) {
                                                CachedAsyncImage(url: album.highResArtworkURL) {
                                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                        .fill(Color.secondary.opacity(0.18))
                                                        .overlay {
                                                            Image(systemName: "square.stack")
                                                                .foregroundStyle(.secondary)
                                                        }
                                                }
                                                .frame(width: 150, height: 150)
                                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                                                Text(album.title)
                                                    .font(.subheadline.weight(.semibold))
                                                    .lineLimit(1)
                                                    .frame(width: 150, alignment: .leading)

                                                Text(album.user?.username ?? "")
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                                    .lineLimit(1)
                                                    .frame(width: 150, alignment: .leading)
                                            }
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                        }

                        if !searchTracks.isEmpty && (!searchArtists.isEmpty || !searchAlbums.isEmpty) {
                            Text(L("Треки", "Tracks", lang: selectedLanguage))
                                .font(.title3.bold())
                                .padding(.top, 12)
                        }

                        if layoutStyle == .visual {
                            visualMosaicGrid(tracks: searchTracks)
                                .padding(.top, 6)
                        } else {
                            ForEach(searchTracks) { track in
                                TrackRowView(
                                    track: track,
                                    language: selectedLanguage,
                                    isCurrent: player.currentTrack?.id == track.id,
                                    isPlaying: player.currentTrack?.id == track.id && player.isPlaying,
                                    isLiked: likedTrackIDs.contains(track.id),
                                    isReposted: repostedTrackIDs.contains(track.id),
                                    isDownloading: downloadingTrackIDs.contains(track.id),
                                    onTap: {
                                        if player.currentTrack?.id == track.id {
                                            player.togglePlayPause()
                                        } else {
                                            player.play(track: track, in: searchTracks)
                                        }
                                    },
                                    onArtistTap: { userId in
                                        activeRoute = .artist(userId: userId)
                                    },
                                    onLikeTap: {
                                        Task { await toggleLike(track: track) }
                                    },
                                    onRepostTap: {
                                        Task { await toggleRepost(track: track) }
                                    },
                                    onDownloadTap: {
                                        Task { await downloadTrack(track) }
                                    },
                                    onCommentsTap: { selectedTrack in
                                        activeRoute = .comments(track: selectedTrack)
                                    },
                                    onRadioTap: radioAction
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, bottomScrollPadding)
                    .background {
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if isSearchInputVisible || isSearchFocused || !searchSuggestions.isEmpty {
                                    dismissSearchBar()
                                }
                            }
                    }
                }
                .contentMargins(.top, 0, for: .scrollContent)
            }
        }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {
                    if isSearchInputVisible || isSearchFocused || !searchSuggestions.isEmpty {
                        dismissSearchBar()
                    }
                }
        }
        .navigationTitle(L("Поиск", lang: selectedLanguage))
    }

    // MARK: - Library (My Likes)

    private var libraryView: some View {
        Group {
            if myUser == nil {
                signInPromptView(
                    title: L("Ваша библиотека SoundCloud", lang: selectedLanguage),
                    subtitle: L("Войдите в свой аккаунт, чтобы слушать лайкнутые треки и оставлять комментарии.", lang: selectedLanguage)
                )
            } else if isLoadingLibrary {
                ProgressView(L("Загрузка библиотеки...", lang: selectedLanguage))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let libraryError {
                VStack(spacing: 10) {
                    Text(libraryError)
                        .foregroundStyle(.secondary)
                    Button(L("Обновить", lang: selectedLanguage)) {
                        Task { await loadMyLikes() }
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 10) {
                            Text(L("Библиотека", lang: selectedLanguage))
                                .font(.largeTitle.bold())
                            Spacer()
                            if librarySection == .tracks && myLikes.count > 1 {
                                Menu {
                                    Picker(L("Сортировка", lang: selectedLanguage), selection: $librarySortOrder) {
                                        ForEach(TrackSortOrder.allCases) { order in
                                            Text(order.title(for: selectedLanguage)).tag(order)
                                        }
                                    }
                                } label: {
                                    Label(librarySortOrder.title(for: selectedLanguage), systemImage: "arrow.up.arrow.down")
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .adaptiveGlass(in: Capsule())
                                }
                                .menuStyle(.borderlessButton)
                                .fixedSize()
                            } else if librarySection == .playlists && myPlaylists.count > 1 {
                                Menu {
                                    Picker(L("Сортировка", lang: selectedLanguage), selection: $libraryPlaylistSortOrder) {
                                        ForEach(PlaylistSortOrder.allCases) { order in
                                            Text(order.title(for: selectedLanguage)).tag(order)
                                        }
                                    }
                                } label: {
                                    Label(libraryPlaylistSortOrder.title(for: selectedLanguage), systemImage: "arrow.up.arrow.down")
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .adaptiveGlass(in: Capsule())
                                }
                                .menuStyle(.borderlessButton)
                                .fixedSize()
                            }
                            Button {
                                Task { await loadMyLikes() }
                            } label: {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 13, weight: .semibold))
                                    .frame(width: 30, height: 30)
                            }
                            .buttonStyle(.plain)
                            .adaptiveGlass(in: Circle(), interactive: true)
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 18)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(LibrarySectionTab.allCases) { tab in
                                    let count: Int = {
                                        switch tab {
                                        case .tracks: return myLikes.count
                                        case .playlists: return myPlaylists.count + (isMyMixFavorite ? 1 : 0)
                                        case .following: return myFollowings.count
                                        }
                                    }()
                                    Button {
                                        librarySection = tab
                                    } label: {
                                        Text("\(tab.title(for: selectedLanguage)) (\(count))")
                                            .font(.subheadline.weight(librarySection == tab ? .semibold : .regular))
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 7)
                                            .adaptiveGlass(
                                                in: Capsule(),
                                                tint: librarySection == tab ? .accentColor.opacity(0.35) : nil
                                            )
                                    }
                                    .buttonStyle(.plain)
                                    .contentShape(Capsule())
                                }
                            }
                            .padding(.horizontal, 24)
                            .padding(.vertical, 2)
                        }
                        .horizontalMouseScroll()

                        switch librarySection {
                        case .tracks:
                            if myLikes.isEmpty {
                                VStack(spacing: 10) {
                                    Image(systemName: "heart.slash")
                                        .font(.system(size: 48))
                                        .foregroundStyle(.secondary)
                                    Text(L("В библиотеке пока нет лайкнутых треков", lang: selectedLanguage))
                                        .font(.headline)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, minHeight: 240)
                            } else {
                                let sortedLikes = librarySortOrder.sorted(myLikes)
                                if layoutStyle == .visual {
                                    visualMosaicGrid(tracks: sortedLikes)
                                        .padding(.horizontal, 24)
                                        .padding(.bottom, bottomScrollPadding)
                                } else {
                                    LazyVStack(spacing: 4) {
                                        ForEach(sortedLikes) { track in
                                            TrackRowView(
                                                track: track,
                                                isCurrent: player.currentTrack?.id == track.id,
                                                isPlaying: player.currentTrack?.id == track.id && player.isPlaying,
                                                isLiked: likedTrackIDs.contains(track.id),
                                                isDownloading: downloadingTrackIDs.contains(track.id),
                                                onTap: {
                                                    if player.currentTrack?.id == track.id {
                                                        player.togglePlayPause()
                                                    } else {
                                                        player.play(track: track, in: sortedLikes)
                                                    }
                                                },
                                                onArtistTap: { userId in
                                                    activeRoute = .artist(userId: userId)
                                                },
                                                onLikeTap: {
                                                    Task { await toggleLike(track: track) }
                                                },
                                                onDownloadTap: {
                                                    Task { await downloadTrack(track) }
                                                },
                                                onCommentsTap: { selectedTrack in
                                                    activeRoute = .comments(track: selectedTrack)
                                                },
                                                onRadioTap: radioAction
                                            )
                                        }
                                    }
                                    .padding(.horizontal, 20)
                                    .padding(.bottom, bottomScrollPadding)
                                }
                            }

                        case .playlists:
                            if myPlaylists.isEmpty && !isMyMixFavorite {
                                VStack(spacing: 10) {
                                    Image(systemName: "music.note.list")
                                        .font(.system(size: 48))
                                        .foregroundStyle(.secondary)
                                    Text(L("У вас пока нет плейлистов.", lang: selectedLanguage))
                                        .font(.headline)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, minHeight: 240)
                            } else {
                                let sortedPlaylists = libraryPlaylistSortOrder.sorted(myPlaylists)
                                LazyVGrid(
                                    columns: [GridItem(.adaptive(minimum: 165, maximum: 205), spacing: 18)],
                                    spacing: 20
                                ) {
                                    if isMyMixFavorite {
                                        Button {
                                            activeRoute = .myMix
                                        } label: {
                                            VStack(alignment: .leading, spacing: 8) {
                                                Color.clear
                                                    .aspectRatio(1, contentMode: .fit)
                                                    .overlay {
                                                        LinearGradient(
                                                            colors: [.orange, .pink, .purple],
                                                            startPoint: .topLeading,
                                                            endPoint: .bottomTrailing
                                                        )
                                                        .overlay {
                                                            Image(systemName: "sparkles")
                                                                .font(.system(size: 44, weight: .bold))
                                                                .foregroundStyle(.white)
                                                        }
                                                    }
                                                    .clipped()
                                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                                    .shadow(color: .black.opacity(0.16), radius: 6, y: 4)

                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(L("Мой микс", lang: selectedLanguage))
                                                        .font(.subheadline.weight(.semibold))
                                                        .lineLimit(1)
                                                    Text("\(myMixTracks.count) \(L("треков", lang: selectedLanguage))")
                                                        .font(.caption)
                                                        .foregroundStyle(.secondary)
                                                }
                                            }
                                        }
                                        .buttonStyle(.plain)
                                    }

                                    ForEach(sortedPlaylists) { playlist in
                                        Button {
                                            activeRoute = .selection(card: SCSelectionCard(album: playlist))
                                        } label: {
                                            VStack(alignment: .leading, spacing: 8) {
                                                Color.clear
                                                    .aspectRatio(1, contentMode: .fit)
                                                    .overlay {
                                                        CachedAsyncImage(url: playlist.highResArtworkURL) {
                                                            Rectangle()
                                                                .fill(Color.secondary.opacity(0.18))
                                                                .overlay {
                                                                    Image(systemName: "music.note.list")
                                                                        .font(.largeTitle)
                                                                        .foregroundStyle(.secondary)
                                                                }
                                                        }
                                                    }
                                                    .clipped()
                                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                                .shadow(color: .black.opacity(0.16), radius: 6, y: 4)

                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(playlist.title)
                                                        .font(.subheadline.weight(.semibold))
                                                        .lineLimit(1)
                                                    Text("\(playlist.trackCount ?? playlist.tracks?.count ?? 0) \(L("треков", lang: selectedLanguage))")
                                                        .font(.caption)
                                                        .foregroundStyle(.secondary)
                                                }
                                            }
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.horizontal, 24)
                                .padding(.bottom, bottomScrollPadding)
                            }

                        case .following:
                            if myFollowings.isEmpty {
                                VStack(spacing: 10) {
                                    Image(systemName: "person.2")
                                        .font(.system(size: 48))
                                        .foregroundStyle(.secondary)
                                    Text(L("У вас пока нет подписок на исполнителей.", lang: selectedLanguage))
                                        .font(.headline)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, minHeight: 240)
                            } else {
                                LazyVGrid(
                                    columns: [GridItem(.adaptive(minimum: 155, maximum: 190), spacing: 16)],
                                    spacing: 16
                                ) {
                                    ForEach(myFollowings) { artist in
                                        let isFollowing = followedUserIDs.contains(artist.id)
                                        VStack(spacing: 10) {
                                            Button {
                                                activeRoute = .artist(userId: artist.id)
                                            } label: {
                                                VStack(spacing: 8) {
                                                    CachedAsyncImage(url: artist.highResAvatarURL) {
                                                        Circle().fill(Color.secondary.opacity(0.18))
                                                            .overlay {
                                                                Image(systemName: "person.fill")
                                                                    .foregroundStyle(.secondary)
                                                            }
                                                    }
                                                    .frame(width: 86, height: 86)
                                                    .clipShape(Circle())

                                                    HStack(spacing: 4) {
                                                        Text(artist.username)
                                                            .font(.subheadline.weight(.semibold))
                                                            .lineLimit(1)
                                                        if artist.isVerified {
                                                            Image(systemName: "checkmark.seal.fill")
                                                                .font(.caption2)
                                                                .foregroundStyle(.blue)
                                                        }
                                                    }

                                                    if let sub = artist.subscriptionLabel {
                                                        Text(sub)
                                                            .font(.caption2.weight(.semibold))
                                                            .foregroundStyle(.orange)
                                                    } else if let count = artist.followersCount {
                                                        Text("\(count) \(L("подписчиков", lang: selectedLanguage))")
                                                            .font(.caption2)
                                                            .foregroundStyle(.secondary)
                                                    }
                                                }
                                            }
                                            .buttonStyle(.plain)

                                            Button {
                                                Task { await toggleFollow(userId: artist.id) }
                                            } label: {
                                                Text(L(isFollowing ? "Вы подписаны" : "Подписаться", lang: selectedLanguage))
                                                    .font(.caption2.weight(.semibold))
                                                    .padding(.horizontal, 12)
                                                    .padding(.vertical, 5)
                                                    .adaptiveGlass(
                                                        in: Capsule(),
                                                        tint: isFollowing ? .accentColor.opacity(0.3) : nil
                                                    )
                                            }
                                            .buttonStyle(.plain)
                                            .contentShape(Capsule())
                                        }
                                        .padding(12)
                                        .frame(maxWidth: .infinity)
                                        .adaptiveGlass(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    }
                                }
                                .padding(.horizontal, 24)
                                .padding(.bottom, bottomScrollPadding)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(L("Библиотека", lang: selectedLanguage))
    }

    // MARK: - Own Profile

    private var radioAction: (SCTrack) -> Void {
        { [player] track in
            Task { await player.startRadio(from: track) }
        }
    }

    private var ownProfileView: some View {
        Group {
            if let myUser {
                ArtistProfileView(
                    userId: myUser.id,
                    player: player,
                    isOwnProfile: true,
                    language: selectedLanguage,
                    likedTrackIDs: likedTrackIDs,
                    likedPlaylistIDs: likedPlaylistIDs,
                    repostedTrackIDs: repostedTrackIDs,
                    downloadingTrackIDs: downloadingTrackIDs,
                    isDownloadingPlaylist: isDownloadingPlaylist,
                    onToggleLike: { track in
                        Task { await toggleLike(track: track) }
                    },
                    onTogglePlaylistLike: { playlist in
                        Task { await togglePlaylistLike(playlistId: String(playlist.id), title: playlist.title) }
                    },
                    onToggleRepost: { track in
                        Task { await toggleRepost(track: track) }
                    },
                    onDownload: { track in
                        Task { await downloadTrack(track) }
                    },
                    onDownloadPlaylist: { title, items in
                        Task { await downloadPlaylist(title: title, tracks: items) }
                    },
                    onSelectArtist: { id in
                        activeRoute = .artist(userId: id)
                    },
                    onSelectComments: { track in
                        activeRoute = .comments(track: track)
                    }
                )
            } else {
                InlineLoginView(language: selectedLanguage) { token in
                    Task {
                        await SoundCloudAPI.shared.setOAuthToken(token)
                        await restoreSession()
                        await loadHomeData()
                    }
                }
            }
        }
        .navigationTitle(L("Профиль", lang: selectedLanguage))
    }

    // MARK: - Queue

    private var queueView: some View {
        Group {
            if player.queue.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "music.note.list")
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)
                    Text(L("Очередь пуста", lang: selectedLanguage))
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(player.queue) { track in
                            TrackRowView(
                                track: track,
                                language: selectedLanguage,
                                isCurrent: player.currentTrack?.id == track.id,
                                isPlaying: player.currentTrack?.id == track.id && player.isPlaying,
                                isLiked: likedTrackIDs.contains(track.id),
                                isReposted: repostedTrackIDs.contains(track.id),
                                isDownloading: downloadingTrackIDs.contains(track.id),
                                onTap: {
                                    player.play(track: track)
                                },
                                onArtistTap: { userId in
                                    activeRoute = .artist(userId: userId)
                                },
                                onLikeTap: {
                                    Task { await toggleLike(track: track) }
                                },
                                onRepostTap: {
                                    Task { await toggleRepost(track: track) }
                                },
                                onDownloadTap: {
                                    Task { await downloadTrack(track) }
                                },
                                onCommentsTap: { selectedTrack in
                                    activeRoute = .comments(track: selectedTrack)
                                },
                                onRadioTap: radioAction
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, bottomScrollPadding)
                }
            }
        }
        .navigationTitle(L("Очередь", lang: selectedLanguage))
    }

    // MARK: - Settings

    private var settingsView: some View {
        Form {
            Section(L("Внешний вид и язык", "Appearance & Language", lang: selectedLanguage)) {
                Picker(L("Тема оформления", "Theme", lang: selectedLanguage), selection: $selectedTheme) {
                    ForEach(AppTheme.allCases) { theme in
                        Text(theme.title(for: selectedLanguage)).tag(theme)
                    }
                }
                .pickerStyle(.segmented)

                Picker(L("Вид интерфейса", lang: selectedLanguage), selection: $layoutStyle) {
                    ForEach(AppLayoutStyle.allCases) { style in
                        Text(style.title(for: selectedLanguage)).tag(style)
                    }
                }
                .pickerStyle(.segmented)

                VStack(alignment: .leading, spacing: 8) {
                    Text(L("Стиль Liquid Glass", lang: selectedLanguage))
                        .font(.subheadline)

                    HStack(spacing: 10) {
                        Image(systemName: "square.on.square")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        Slider(value: $glassAmount, in: 0...1, step: 0.25)
                            .frame(width: 210)
                        Image(systemName: "square.stack.fill")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)

                Picker(L("Язык интерфейса", "Language", lang: selectedLanguage), selection: $selectedLanguage) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.title).tag(lang)
                    }
                }
                .pickerStyle(.menu)

                VStack(alignment: .leading, spacing: 10) {
                    Text(L("Иконка приложения", "App Icon", lang: selectedLanguage))
                        .font(.subheadline)

                    HStack(spacing: 14) {
                        ForEach(AppIconStyle.allCases) { style in
                            let preview = AppIconRenderer.render(
                                style: style,
                                tint: selectedIconTint,
                                isLiquidGlass: isIconLiquidGlass
                            )
                            Button {
                                selectedIcon = style
                            } label: {
                                VStack(spacing: 6) {
                                    Image(nsImage: preview)
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                        .frame(width: 52, height: 52)
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .stroke(
                                                    selectedIcon == style ? Color.accentColor : Color.clear,
                                                    lineWidth: 2.5
                                                )
                                        }
                                    Text(style.title(for: selectedLanguage))
                                        .font(.caption2.weight(selectedIcon == style ? .semibold : .regular))
                                        .foregroundStyle(selectedIcon == style ? Color.accentColor : Color.secondary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    HStack(spacing: 10) {
                        Text(L("Оттенок:", "Tint:", lang: selectedLanguage))
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        ForEach(AppIconTint.allCases) { tint in
                            Button {
                                selectedIconTint = tint
                            } label: {
                                ZStack {
                                    if tint == .original {
                                        Circle()
                                            .fill(
                                                AngularGradient(
                                                    colors: [.orange, .pink, .purple, .blue, .green, .orange],
                                                    center: .center
                                                )
                                            )
                                    } else {
                                        Circle()
                                            .fill(tint.previewColor)
                                    }

                                    if selectedIconTint == tint {
                                        Circle()
                                            .stroke(Color.primary, lineWidth: 2)
                                            .padding(-3)
                                    }
                                }
                                .frame(width: 20, height: 20)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 4)

                    Toggle(
                        L("Полупрозрачная иконка Liquid Glass", "Translucent Liquid Glass Icon", lang: selectedLanguage),
                        isOn: $isIconLiquidGlass
                    )
                }
                .padding(.vertical, 4)
            }

            Section(L("Мини-плеер в строке меню", "Menu Bar Mini Player", lang: selectedLanguage)) {
                Toggle(
                    L("Показывать мини-плеер в строке меню", "Show mini-player in menu bar", lang: selectedLanguage),
                    isOn: $isMenuBarEnabled
                )

                Picker(
                    L("Отображение в панели", "Menu bar label", lang: selectedLanguage),
                    selection: $menuBarLabelStyle
                ) {
                    ForEach(MenuBarLabelStyle.allCases) { style in
                        Text(style.title(for: selectedLanguage)).tag(style)
                    }
                }
                .pickerStyle(.menu)
                .disabled(!isMenuBarEnabled)

                if menuBarLabelStyle != .iconOnly {
                    HStack(spacing: 12) {
                        Text(L("Макс. длина текста", "Max label length", lang: selectedLanguage))
                        Spacer()
                        Slider(
                            value: Binding(
                                get: { Double(menuBarMaxChars) },
                                set: { menuBarMaxChars = Int($0.rounded()) }
                            ),
                            in: 12...40,
                            step: 2
                        )
                        .frame(width: 150)
                        Text("\(menuBarMaxChars)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 28, alignment: .trailing)
                    }
                    .disabled(!isMenuBarEnabled)
                }

                Toggle(
                    L("Скрывать, когда музыка не играет", "Hide when idle", lang: selectedLanguage),
                    isOn: $hideMenuBarWhenIdle
                )
                .disabled(!isMenuBarEnabled)

                Toggle(
                    L("Показывать обложку трека", "Show track artwork", lang: selectedLanguage),
                    isOn: $menuBarShowArtwork
                )
                .disabled(!isMenuBarEnabled)

                Toggle(
                    L("Показывать полосу перемотки", "Show progress bar", lang: selectedLanguage),
                    isOn: $menuBarShowProgress
                )
                .disabled(!isMenuBarEnabled)

                Toggle(
                    L("Показывать регулятор громкости", "Show volume slider", lang: selectedLanguage),
                    isOn: $menuBarShowVolume
                )
                .disabled(!isMenuBarEnabled)

                Toggle(
                    L("Не закрывать приложение при закрытии окна", "Keep running when window closes", lang: selectedLanguage),
                    isOn: $menuBarKeepAlive
                )
                .disabled(!isMenuBarEnabled)
            }

            Section(L("Эквалайзер", lang: selectedLanguage)) {
                Picker(L("Качество звука", lang: selectedLanguage), selection: $audioQuality) {
                    ForEach(AudioQualityPreference.allCases) { quality in
                        Text(quality.title(for: selectedLanguage)).tag(quality)
                    }
                }
                .pickerStyle(.menu)

                Toggle(L("Включить эквалайзер", lang: selectedLanguage), isOn: $equalizer.isEnabled)

                if player.currentTrack != nil {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(player.isUsingAudioEngineEQ && equalizer.isEnabled ? Color.green : Color.secondary)
                            .frame(width: 8, height: 8)
                        Text(
                            player.isUsingAudioEngineEQ
                                ? "AVAudioEngine EQ"
                                : "AVPlayer"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }

                Picker(L("Пресет", lang: selectedLanguage), selection: $equalizer.preset) {
                    ForEach(EqualizerPreset.allCases) { preset in
                        Text(preset.title(for: selectedLanguage)).tag(preset)
                    }
                }
                .pickerStyle(.menu)
                .disabled(!equalizer.isEnabled)

                VStack(spacing: 10) {
                    ForEach(0..<5, id: \.self) { index in
                        let val = equalizer.gains[index]
                        HStack(spacing: 10) {
                            Text(EqualizerManager.labels[index])
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 52, alignment: .leading)

                            Slider(
                                value: Binding(
                                    get: { equalizer.gains[index] },
                                    set: { equalizer.setBandGain(index, value: $0) }
                                ),
                                in: -12...12,
                                step: 0.5
                            )
                            .disabled(!equalizer.isEnabled)

                            Text(String(format: "%+.1f dB", val))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(abs(val) > 0.1 ? Color.accentColor : Color.secondary)
                                .frame(width: 58, alignment: .trailing)
                        }
                    }
                }
                .padding(.vertical, 4)

                HStack(spacing: 12) {
                    Button(L("Сбросить по умолчанию", lang: selectedLanguage)) {
                        equalizer.reset()
                    }
                    Button(L("Экспорт", lang: selectedLanguage)) {
                        if ConfigBackupManager.exportJSON(equalizer.exportConfig(), defaultFilename: "soundcloud-eq.json") {
                            showTemporaryBanner(L("Конфиг эквалайзера экспортирован", lang: selectedLanguage))
                        }
                    }
                    Button(L("Импорт", lang: selectedLanguage)) {
                        if let imported = ConfigBackupManager.importJSON(EqualizerConfig.self) {
                            equalizer.importConfig(imported)
                            showTemporaryBanner(L("Конфиг эквалайзера импортирован", lang: selectedLanguage))
                        }
                    }
                }
            }

            Section(L("Подписки SoundCloud", "SoundCloud Subscriptions", lang: selectedLanguage)) {
                Button {
                    isShowingSubscriptionsSheet = true
                } label: {
                    Label(L("Оформить SoundCloud Go+ или Artist Pro", "Upgrade to SoundCloud Go+ or Artist Pro", lang: selectedLanguage), systemImage: "crown.fill")
                }
                .buttonStyle(.borderedProminent)
            }

            Section(L("Горячие клавиши", lang: selectedLanguage)) {
                ForEach(KeybindAction.allCases) { action in
                    let isRecording = (keybindManager.recordingAction == action)
                    let shortcut = keybindManager.bindings[action]
                    HStack {
                        Text(action.title(for: selectedLanguage))
                        Spacer()
                        Button {
                            keybindManager.recordingAction = isRecording ? nil : action
                        } label: {
                            Text(
                                isRecording
                                    ? L("Нажмите клавиши...", lang: selectedLanguage)
                                    : (shortcut?.displayString ?? L("Не назначено", lang: selectedLanguage))
                            )
                            .font(.caption.monospaced().weight(.semibold))
                            .foregroundStyle(isRecording ? Color.accentColor : (shortcut != nil ? Color.primary : Color.secondary))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                        }
                        .buttonStyle(.plain)
                        .adaptiveGlass(
                            in: Capsule(),
                            tint: isRecording ? .accentColor.opacity(0.28) : nil,
                            interactive: true
                        )

                        if shortcut != nil {
                            Button {
                                keybindManager.setShortcut(nil, for: action)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                HStack(spacing: 12) {
                    Button(L("Сбросить по умолчанию", lang: selectedLanguage)) {
                        keybindManager.recordingAction = nil
                        keybindManager.resetDefaults()
                    }
                    Button(L("Экспорт", lang: selectedLanguage)) {
                        if ConfigBackupManager.exportJSON(keybindManager.exportBindings(), defaultFilename: "soundcloud-keybinds.json") {
                            showTemporaryBanner(L("Конфиг кейбиндов экспортирован", lang: selectedLanguage))
                        }
                    }
                    Button(L("Импорт", lang: selectedLanguage)) {
                        if let imported = ConfigBackupManager.importJSON([String: KeybindShortcut].self) {
                            keybindManager.importBindings(imported)
                            showTemporaryBanner(L("Конфиг кейбиндов импортирован", lang: selectedLanguage))
                        }
                    }
                }
            }

            Section(L("Резервная копия и перенос", lang: selectedLanguage)) {
                HStack(spacing: 12) {
                    Button {
                        Task { await exportFullSettingsBackup() }
                    } label: {
                        Label(L("Экспорт всех настроек и аккаунта", lang: selectedLanguage), systemImage: "square.and.arrow.up")
                    }

                    Button {
                        Task { await importFullSettingsBackup() }
                    } label: {
                        Label(L("Импорт настроек и аккаунта", lang: selectedLanguage), systemImage: "square.and.arrow.down")
                    }
                }
            }

            Section(L("Аккаунт SoundCloud", lang: selectedLanguage)) {
                if let myUser {
                    LabeledContent(L("Вы вошли как:", lang: selectedLanguage)) {
                        Text(myUser.username)
                            .font(.body.weight(.semibold))
                    }
                    Button(L("Выйти из аккаунта", lang: selectedLanguage), role: .destructive) {
                        Task {
                            await SoundCloudAPI.shared.setOAuthToken(nil)
                            self.myUser = nil
                            self.myLikes = []
                        }
                    }
                } else {
                    Button(L("Войти через SoundCloud", lang: selectedLanguage)) {
                        isShowingLoginSheet = true
                    }
                    .buttonStyle(.borderedProminent)
                }

                TextField(L("OAuth токен вручную (если нужно)", lang: selectedLanguage), text: $manualOAuthInput)
                    .textFieldStyle(.roundedBorder)

                Button(L("Применить OAuth токен", lang: selectedLanguage)) {
                    Task {
                        await SoundCloudAPI.shared.setOAuthToken(manualOAuthInput)
                        manualOAuthInput = ""
                        await restoreSession()
                    }
                }
                .disabled(manualOAuthInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            Section("SoundCloud Web API (client_id)") {
                LabeledContent(L("Текущий client_id:", lang: selectedLanguage)) {
                    Text(activeClientID)
                        .font(.body.monospaced())
                        .textSelection(.enabled)
                }

                TextField(L("Свой client_id (необязательно)", lang: selectedLanguage), text: $customClientIDInput)
                    .textFieldStyle(.roundedBorder)

                HStack {
                    Button(L("Применить свой client_id", lang: selectedLanguage)) {
                        Task {
                            await SoundCloudAPI.shared.setCustomClientID(customClientIDInput)
                            await refreshDisplayedClientID()
                        }
                    }

                    Button(L("Обновить автоматически", lang: selectedLanguage)) {
                        Task {
                            await SoundCloudAPI.shared.setCustomClientID(nil)
                            customClientIDInput = ""
                            _ = try? await SoundCloudAPI.shared.refreshClientID()
                            await refreshDisplayedClientID()
                        }
                    }
                }
            }

            Section(L("Интеграция с macOS", lang: selectedLanguage)) {
                Text(L("Поддерживаются аппаратные медиа-клавиши (Play/Pause, Next, Previous), AirPods и виджет «Сейчас играет» в Пункте управления.", lang: selectedLanguage))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section(L("О приложении", "About", lang: selectedLanguage)) {
                LabeledContent(L("Приложение", "App", lang: selectedLanguage)) {
                    Text("SoundCloud Extended")
                        .font(.body.weight(.semibold))
                }
                LabeledContent(L("Версия", "Version", lang: selectedLanguage)) {
                    Text("0.1.0")
                        .font(.body.monospaced().weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                LabeledContent(L("Разработчик", "Developer", lang: selectedLanguage)) {
                    Text("xdaceo")
                        .font(.body.weight(.semibold))
                }
                Text("© 2026 xdaceo")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                HStack {
                    Spacer()
                    Button {
                        buildTapCount += 1
                        if buildTapCount >= 10 {
                            buildTapCount = 0
                            if let tgURL = URL(string: "tg://resolve?domain=xdaceo"),
                               NSWorkspace.shared.open(tgURL) {
                                return
                            }
                            if let webURL = URL(string: "https://t.me/xdaceo") {
                                NSWorkspace.shared.open(webURL)
                            }
                        }
                    } label: {
                        Text("SoundCloud Extended • Build 0.1.0")
                            .font(.caption2.monospaced())
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
            }
        }
        .formStyle(.grouped)
        .contentMargins(.bottom, hasActiveTrack ? 100 : 16, for: .scrollContent)
        .navigationTitle(L("Настройки", lang: selectedLanguage))
    }

    private func signInPromptView(title: String, subtitle: String) -> some View {
        VStack(spacing: 14) {
            Image(systemName: "person.crop.circle.badge.plus")
                .font(.system(size: 52))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.title2.bold())
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 380)
            Button(L("Войти в SoundCloud", lang: selectedLanguage)) {
                isShowingLoginSheet = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Actions

    private func restoreSession() async {
        guard await SoundCloudAPI.shared.isLoggedIn() else {
            myUser = nil
            streamTracks = []
            playHistoryTracks = []
            return
        }
        do {
            let user = try await SoundCloudAPI.shared.fetchMe()
            myUser = user
            async let likesTask: () = loadMyLikes()
            async let playlistLikesTask = SoundCloudAPI.shared.fetchLikedPlaylistIDs(userId: user.id)
            async let streamTask = SoundCloudAPI.shared.fetchStream()
            async let historyTask = SoundCloudAPI.shared.fetchPlayHistory()
            _ = await likesTask
            likedPlaylistIDs = await playlistLikesTask
            streamTracks = (try? await streamTask) ?? []
            playHistoryTracks = (try? await historyTask) ?? []
            refreshMyMix()
        } catch {
            myUser = nil
        }
    }

    private func loadHomeData() async {
        isLoadingCharts = true
        chartError = nil
        defer { isLoadingCharts = false }

        async let selectionsTask = SoundCloudAPI.shared.fetchMixedSelections()
        async let chartsTask = SoundCloudAPI.shared.fetchCharts(genreQuery: selectedGenre.rawValue)
        async let artistsTask: () = refreshSuggestedArtists()

        homeSelections = (try? await selectionsTask) ?? []
        refreshMyMix()
        _ = await artistsTask
        do {
            chartTracks = try await chartsTask
            refreshMyMix()
            await refreshDisplayedClientID()
        } catch {
            chartError = error.localizedDescription
            refreshMyMix()
        }
    }

    private func refreshSuggestedArtists() async {
        let queries = ["a", "e", "o", "electronic", "rap", "beats", "house", "ambient"]
        let query = queries.randomElement() ?? "a"
        if let users = try? await SoundCloudAPI.shared.fetchSuggestedArtists(query: query, limit: 10) {
            suggestedArtists = users.filter { $0.id != myUser?.id }
        }
    }

    private func toggleFollow(userId: Int) async {
        guard myUser != nil else {
            isShowingLoginSheet = true
            return
        }
        let shouldFollow = !followedUserIDs.contains(userId)
        if shouldFollow {
            followedUserIDs.insert(userId)
        } else {
            followedUserIDs.remove(userId)
        }
        do {
            try await SoundCloudAPI.shared.setFollowing(userId: userId, following: shouldFollow)
        } catch {
            if shouldFollow {
                followedUserIDs.remove(userId)
            } else {
                followedUserIDs.insert(userId)
            }
        }
    }

    private func loadMyLikes() async {
        isLoadingLibrary = true
        libraryError = nil
        defer { isLoadingLibrary = false }

        do {
            let uid = myUser?.id
            async let likesTask = SoundCloudAPI.shared.fetchMyLikes(userId: uid)
            async let playlistsTask: [SCPlaylist] = {
                guard let uid else { return [] }
                return (try? await SoundCloudAPI.shared.fetchMyPlaylists(userId: uid, limit: 100)) ?? []
            }()
            async let followingsTask: [SCUser] = {
                guard let uid else { return [] }
                return (try? await SoundCloudAPI.shared.fetchUserFollowings(userId: uid, limit: 100)) ?? []
            }()

            let likes = try await likesTask
            myLikes = likes
            likedTrackIDs = Set(likes.map(\.id))
            myPlaylists = await playlistsTask
            let followings = await followingsTask
            myFollowings = followings
            followedUserIDs.formUnion(followings.map(\.id))
        } catch {
            libraryError = error.localizedDescription
        }
    }

    private func togglePlaylistLike(playlistId: String, title: String) async {
        guard let myUser else {
            isShowingLoginSheet = true
            return
        }
        let shouldLike = !likedPlaylistIDs.contains(playlistId)
        if shouldLike {
            likedPlaylistIDs.insert(playlistId)
        } else {
            likedPlaylistIDs.remove(playlistId)
        }

        do {
            try await SoundCloudAPI.shared.setPlaylistLiked(userId: myUser.id, playlistId: playlistId, liked: shouldLike)
            downloadBannerMessage = L(shouldLike ? "Добавлено в избранное" : "Убрано из избранного", lang: selectedLanguage)
            try? await Task.sleep(for: .seconds(2))
            downloadBannerMessage = nil
        } catch {
            if shouldLike {
                likedPlaylistIDs.remove(playlistId)
            } else {
                likedPlaylistIDs.insert(playlistId)
            }
        }
    }

    private func toggleLike(track: SCTrack) async {
        guard let myUser else {
            isShowingLoginSheet = true
            return
        }
        let shouldLike = !likedTrackIDs.contains(track.id)

        if shouldLike {
            likedTrackIDs.insert(track.id)
            if !myLikes.contains(where: { $0.id == track.id }) {
                myLikes.insert(track, at: 0)
            }
        } else {
            likedTrackIDs.remove(track.id)
            myLikes.removeAll { $0.id == track.id }
        }

        do {
            try await SoundCloudAPI.shared.setTrackLiked(userId: myUser.id, trackId: track.id, liked: shouldLike)
        } catch {
            if shouldLike {
                likedTrackIDs.remove(track.id)
                myLikes.removeAll { $0.id == track.id }
            } else {
                likedTrackIDs.insert(track.id)
                myLikes.insert(track, at: 0)
            }
        }
    }

    private func toggleRepost(track: SCTrack) async {
        guard myUser != nil else {
            isShowingLoginSheet = true
            return
        }
        let shouldRepost = !repostedTrackIDs.contains(track.id)
        if shouldRepost {
            repostedTrackIDs.insert(track.id)
        } else {
            repostedTrackIDs.remove(track.id)
        }

        do {
            try await SoundCloudAPI.shared.setTrackReposted(trackId: track.id, reposted: shouldRepost)
            downloadBannerMessage = L(shouldRepost ? "Трек репостнут" : "Репост убран", lang: selectedLanguage)
            try? await Task.sleep(for: .seconds(2.5))
            downloadBannerMessage = nil
        } catch {
            if shouldRepost {
                repostedTrackIDs.remove(track.id)
            } else {
                repostedTrackIDs.insert(track.id)
            }
        }
    }

    private func downloadTrack(_ track: SCTrack) async {
        guard !downloadingTrackIDs.contains(track.id) else { return }
        downloadingTrackIDs.insert(track.id)
        defer { downloadingTrackIDs.remove(track.id) }

        do {
            let fileURL = try await SoundCloudAPI.shared.downloadTrackToDownloads(track)
            downloadBannerMessage = "Сохранено в Загрузки: \(fileURL.lastPathComponent)"
            try? await Task.sleep(for: .seconds(3.5))
            if downloadBannerMessage == "Сохранено в Загрузки: \(fileURL.lastPathComponent)" {
                downloadBannerMessage = nil
            }
        } catch {
            downloadBannerMessage = "Ошибка загрузки: \(error.localizedDescription)"
            try? await Task.sleep(for: .seconds(4))
            downloadBannerMessage = nil
        }
    }

    private func downloadPlaylist(title: String, tracks: [SCTrack]) async {
        guard !isDownloadingPlaylist, !tracks.isEmpty else { return }
        isDownloadingPlaylist = true
        defer { isDownloadingPlaylist = false }

        do {
            let folderURL = try await SoundCloudAPI.shared.createPlaylistDownloadFolder(title: title)
            var savedCount = 0
            for (index, track) in tracks.enumerated() {
                downloadBannerMessage = "Скачивание плейлиста (\(index + 1)/\(tracks.count)): \(track.title)"
                if (try? await SoundCloudAPI.shared.downloadTrackToDownloads(track, into: folderURL, prefixIndex: index + 1)) != nil {
                    savedCount += 1
                }
            }
            downloadBannerMessage = "Плейлист сохранён в Загрузки/\(folderURL.lastPathComponent) (\(savedCount)/\(tracks.count))"
            try? await Task.sleep(for: .seconds(4.5))
            downloadBannerMessage = nil
        } catch {
            downloadBannerMessage = "Ошибка загрузки плейлиста: \(error.localizedDescription)"
            try? await Task.sleep(for: .seconds(4))
            downloadBannerMessage = nil
        }
    }

    private func loadCharts() async {
        isLoadingCharts = true
        chartError = nil
        defer { isLoadingCharts = false }

        do {
            chartTracks = try await SoundCloudAPI.shared.fetchCharts(genreQuery: selectedGenre.rawValue)
            await refreshDisplayedClientID()
        } catch {
            chartError = error.localizedDescription
        }
    }

    private var hasSearchResults: Bool {
        !searchTracks.isEmpty || !searchArtists.isEmpty || !searchAlbums.isEmpty
    }

    private func dismissSearchBar() {
        searchSuggestions = []
        isSearchFocused = false
        NSApp.keyWindow?.makeFirstResponder(nil)

        if hasSearchResults {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                isSearchInputVisible = false
            }
        } else if activeRoute == .search {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.84)) {
                activeRoute = nil
            }
        } else if selectedTab == .search {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                selectedTab = tabBeforeSearch
            }
        }
    }

    private func performSearch() async {
        let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        isSearching = true
        searchError = nil
        defer { isSearching = false }

        do {
            if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
                let resolved = try await SoundCloudAPI.shared.resolveTrackURL(trimmed)
                searchTracks = [resolved]
                searchArtists = []
                searchAlbums = []
            } else {
                async let tracksTask = SoundCloudAPI.shared.searchTracks(query: trimmed)
                async let artistsTask = try? await SoundCloudAPI.shared.fetchSuggestedArtists(query: trimmed, limit: 10)
                async let albumsTask = try? await SoundCloudAPI.shared.searchAlbums(query: trimmed, limit: 12)
                searchTracks = try await tracksTask
                searchArtists = (await artistsTask) ?? []
                searchAlbums = (await albumsTask) ?? []
            }
            await refreshDisplayedClientID()
        } catch {
            searchError = error.localizedDescription
        }
    }

    private func refreshDisplayedClientID() async {
        if let id = await SoundCloudAPI.shared.currentClientID() {
            activeClientID = id
        } else {
            activeClientID = "Будет получен при первом запросе"
        }
    }

    private func visualMosaicGrid(tracks: [SCTrack]) -> some View {
        BentoMosaicGridView(
            tracks: tracks,
            language: selectedLanguage,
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
                Task { await toggleLike(track: track) }
            },
            onSelectArtist: { userId in
                activeRoute = .artist(userId: userId)
            }
        )
    }

    private var topCapsuleNavBar: some View {
        ScrollViewReader { proxy in
            ViewThatFits(in: .horizontal) {
                ScrollView(.horizontal, showsIndicators: false) {
                    topCapsuleNavItems(proxy: proxy)
                }
                .fixedSize(horizontal: true, vertical: false)
                .adaptiveGlass(in: Capsule())

                ScrollView(.horizontal, showsIndicators: false) {
                    topCapsuleNavItems(proxy: proxy)
                }
                .adaptiveGlass(in: Capsule())
            }
            .padding(.horizontal, 16)
        }
    }

    private func topCapsuleNavItems(proxy: ScrollViewProxy) -> some View {
        let isDark = colorScheme == .dark
        let activePillColor = isDark ? Color.white : Color.black.opacity(0.86)
        let activeTextColor = isDark ? Color.black : Color.white

        return HStack(spacing: 4) {
            AnimatedAppBadgeView(
                isPlaying: player.isPlaying,
                style: selectedIcon,
                tint: selectedIconTint,
                isGlass: isIconLiquidGlass
            )
            .padding(.trailing, 4)

            ForEach(SidebarTab.allCases) { tab in
                let isSelected = (selectedTab == tab && activeRoute == nil)
                let isHovered = (hoveredTab == tab)
                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                        if tab == .search && selectedTab == .search && activeRoute == nil {
                            isSearchInputVisible = true
                        } else {
                            selectedTab = tab
                            activeRoute = nil
                        }
                        proxy.scrollTo(tab, anchor: .center)
                    }
                    if tab == .search {
                        Task { @MainActor in
                            isSearchFocused = true
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        if tab == .search {
                            Image(systemName: tab.icon)
                                .font(.caption.weight(.semibold))
                        }
                        Text(tab.title(for: selectedLanguage))
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(isSelected ? activeTextColor : (isHovered ? Color.primary : (isDark ? Color.secondary : Color.primary.opacity(0.68))))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 7)
                    .background {
                        if isSelected {
                            Capsule()
                                .fill(activePillColor)
                                .matchedGeometryEffect(id: "activeNavTab", in: navTabNamespace)
                        }
                    }
                    .scaleEffect(isHovered && !isSelected ? 1.05 : 1.0)
                    .offset(y: isHovered && !isSelected ? -1 : 0)
                    .contentShape(Capsule())
                }
                .id(tab)
                .buttonStyle(.plain)
                .contentShape(Capsule())
                .onHover { hovering in
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.78)) {
                        hoveredTab = hovering ? tab : (hoveredTab == tab ? nil : hoveredTab)
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }

    private func recordNavigationHistory() {
        let current = NavHistoryState(tab: selectedTab, route: activeRoute)
        guard !isNavigatingHistory else {
            lastNavState = current
            return
        }
        if current != lastNavState {
            navHistoryBack.append(lastNavState)
            if navHistoryBack.count > 40 {
                navHistoryBack.removeFirst(navHistoryBack.count - 40)
            }
            navHistoryForward.removeAll()
            lastNavState = current
        }
    }

    private func goBack() {
        if isPlayerExpanded {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                isPlayerExpanded = false
            }
            return
        }
        if activeRoute != nil {
            if let prev = navHistoryBack.popLast() {
                let current = NavHistoryState(tab: selectedTab, route: activeRoute)
                navHistoryForward.append(current)
                isNavigatingHistory = true
                withAnimation(.spring(response: 0.3, dampingFraction: 0.84)) {
                    selectedTab = prev.tab
                    activeRoute = prev.route
                }
                lastNavState = prev
                isNavigatingHistory = false
            } else {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.84)) {
                    activeRoute = nil
                }
            }
            return
        }

        let tabs = SidebarTab.allCases
        if let idx = tabs.firstIndex(of: selectedTab), idx > 0 {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                selectedTab = tabs[idx - 1]
            }
        }
    }

    private func goForward() {
        guard !isPlayerExpanded else { return }
        if !navHistoryForward.isEmpty, let next = navHistoryForward.popLast() {
            let current = NavHistoryState(tab: selectedTab, route: activeRoute)
            navHistoryBack.append(current)
            isNavigatingHistory = true
            withAnimation(.spring(response: 0.3, dampingFraction: 0.84)) {
                selectedTab = next.tab
                activeRoute = next.route
            }
            lastNavState = next
            isNavigatingHistory = false
            return
        }

        if activeRoute == nil {
            let tabs = SidebarTab.allCases
            if let idx = tabs.firstIndex(of: selectedTab), idx + 1 < tabs.count {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                    selectedTab = tabs[idx + 1]
                }
            }
        }
    }

    private func isPointerOverHorizontalScrollView(in window: NSWindow, at windowPoint: NSPoint) -> Bool {
        guard let contentView = window.contentView else { return false }
        var view = contentView.hitTest(windowPoint)
        while let current = view {
            if let sv = current as? NSScrollView {
                let docWidth = sv.documentView?.bounds.width ?? 0
                let visWidth = sv.contentView.bounds.width
                if docWidth > visWidth + 2 {
                    return true
                }
            }
            view = current.superview
        }
        return false
    }

    private func performKeybindAction(_ action: KeybindAction) {
        switch action {
        case .playPause:
            if player.currentTrack != nil {
                player.togglePlayPause()
            }
        case .nextTrack:
            if player.canGoNext {
                player.playNext()
            }
        case .previousTrack:
            if player.canGoPrevious {
                player.playPrevious()
            }
        case .toggleLike:
            if let track = player.currentTrack {
                Task { await toggleLike(track: track) }
            }
        case .toggleShuffle:
            player.toggleShuffle()
        case .cycleRepeat:
            player.cycleRepeatMode()
        case .toggleFullPlayer:
            guard player.currentTrack != nil else { return }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                isPlayerExpanded.toggle()
            }
        case .volumeUp:
            player.volume = min(1.0, player.volume + 0.1)
        case .volumeDown:
            player.volume = max(0.0, player.volume - 0.1)
        case .toggleMute:
            if player.volume > 0 {
                previousVolume = player.volume
                player.volume = 0
            } else {
                player.volume = max(0.2, previousVolume)
            }
        case .openHome:
            isPlayerExpanded = false
            activeRoute = nil
            selectedTab = .home
        case .openSearch:
            isPlayerExpanded = false
            activeRoute = nil
            selectedTab = .search
            isSearchInputVisible = true
            Task { @MainActor in
                isSearchFocused = true
            }
        case .openLibrary:
            isPlayerExpanded = false
            activeRoute = nil
            selectedTab = .library
        case .openProfile:
            isPlayerExpanded = false
            activeRoute = nil
            selectedTab = .profile
        case .openQueue:
            isPlayerExpanded = false
            activeRoute = (activeRoute == .queue) ? nil : .queue
        case .openSettings:
            isPlayerExpanded = false
            activeRoute = nil
            selectedTab = .settings
        }
    }

    private func showTemporaryBanner(_ text: String) {
        downloadBannerMessage = text
        Task {
            try? await Task.sleep(for: .seconds(2.5))
            if downloadBannerMessage == text {
                downloadBannerMessage = nil
            }
        }
    }

    private func exportFullSettingsBackup() async {
        let token = await SoundCloudAPI.shared.currentOAuthToken()
        let customID = UserDefaults.standard.string(forKey: "sc_custom_client_id")
        let backup = FullSettingsBackup(
            version: 1,
            theme: selectedTheme.rawValue,
            layoutStyle: layoutStyle.rawValue,
            language: selectedLanguage.rawValue,
            glassAmount: glassAmount,
            iconStyle: selectedIcon.rawValue,
            iconTint: selectedIconTint.rawValue,
            isIconLiquidGlass: isIconLiquidGlass,
            equalizer: equalizer.exportConfig(),
            keybinds: keybindManager.exportBindings(),
            oauthToken: token,
            customClientID: customID
        )
        if ConfigBackupManager.exportJSON(backup, defaultFilename: "soundcloud-extended-backup.json") {
            showTemporaryBanner(L("Полный конфиг настроек экспортирован", lang: selectedLanguage))
        }
    }

    private func importFullSettingsBackup() async {
        guard let backup = ConfigBackupManager.importJSON(FullSettingsBackup.self) else { return }
        if let theme = AppTheme(rawValue: backup.theme) {
            selectedTheme = theme
            applyThemeAppearance(theme)
        }
        if let layout = AppLayoutStyle(rawValue: backup.layoutStyle) {
            layoutStyle = layout
        }
        if let lang = AppLanguage(rawValue: backup.language) {
            selectedLanguage = lang
        }
        glassAmount = backup.glassAmount
        if let icon = AppIconStyle(rawValue: backup.iconStyle) {
            selectedIcon = icon
        }
        if let tint = AppIconTint(rawValue: backup.iconTint) {
            selectedIconTint = tint
        }
        isIconLiquidGlass = backup.isIconLiquidGlass
        applyAppIcon()
        equalizer.importConfig(backup.equalizer)
        keybindManager.importBindings(backup.keybinds)

        if let customID = backup.customClientID {
            await SoundCloudAPI.shared.setCustomClientID(customID)
            await refreshDisplayedClientID()
        }
        if let token = backup.oauthToken {
            await SoundCloudAPI.shared.setOAuthToken(token)
        }
        await restoreSession()
        await loadHomeData()
        showTemporaryBanner(L("Настройки и учётная запись перенесены", lang: selectedLanguage))
    }

    private func applyAppIcon() {
        NSApp?.applicationIconImage = AppIconRenderer.render(
            style: selectedIcon,
            tint: selectedIconTint,
            isLiquidGlass: isIconLiquidGlass
        )
    }

    private func applyThemeAppearance(_ theme: AppTheme) {
        let appearance = theme.nsAppearance
        // Leave NSApp.appearance nil so the status bar adapts automatically to wallpaper changes
        NSApp?.appearance = nil
        for window in NSApp?.windows ?? [] {
            let className = NSStringFromClass(type(of: window))
            guard window.level == .normal, !className.contains("StatusBar") else { continue }
            window.appearance = appearance
        }
    }
}

struct AnimatedAppBadgeView: View {
    let isPlaying: Bool
    let style: AppIconStyle
    let tint: AppIconTint
    let isGlass: Bool

    private let restHeights: [CGFloat] = [5, 10, 14, 9, 6]
    private let phases: [Double] = [0.0, 1.3, 2.5, 0.7, 3.1]
    private let speeds: [Double] = [6.2, 7.8, 5.4, 8.5, 6.9]

    var body: some View {
        ZStack {
            badgeBackground

            TimelineView(.animation(minimumInterval: 1.0 / 15.0, paused: !isPlaying)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                HStack(spacing: 1.8) {
                    ForEach(0..<5, id: \.self) { index in
                        let wave = 0.5 + 0.5 * sin(t * speeds[index] + phases[index])
                        let height = isPlaying
                            ? (4.0 + 11.0 * wave)
                            : restHeights[index]
                        Capsule()
                            .fill(Color.white)
                            .frame(width: 2.2, height: height)
                    }
                }
                .animation(.easeOut(duration: 0.25), value: isPlaying)
            }
            .drawingGroup()
        }
        .frame(width: 26, height: 26)
        .clipShape(Circle())
        .opacity(isGlass ? 0.86 : 1.0)
    }

    @ViewBuilder
    private var badgeBackground: some View {
        if let colors = tint.nsColors {
            LinearGradient(
                colors: [Color(nsColor: colors.0), Color(nsColor: colors.1)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            switch style {
            case .orange:
                LinearGradient(
                    colors: [Color(red: 1.0, green: 0.45, blue: 0.08), Color(red: 0.85, green: 0.18, blue: 0.02)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .obsidian:
                LinearGradient(
                    colors: [Color(white: 0.24), Color(white: 0.10)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .liquid:
                LinearGradient(
                    colors: [Color.cyan.opacity(0.85), Color.blue.opacity(0.85)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .sunset:
                LinearGradient(
                    colors: [Color.orange, Color.pink, Color.purple],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
    }
}

struct TrackCardView: View {
    let track: SCTrack
    let isCurrent: Bool
    let isPlaying: Bool
    let onTap: () -> Void
    var onArtistTap: ((Int) -> Void)? = nil

    @State private var isHovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: onTap) {
                ZStack(alignment: .bottomTrailing) {
                    CachedAsyncImage(url: track.highResArtworkURL) {
                        Rectangle()
                            .fill(Color.secondary.opacity(0.18))
                            .overlay {
                                Image(systemName: "music.note")
                                    .font(.largeTitle)
                                    .foregroundStyle(.secondary)
                            }
                    }
                    .aspectRatio(1, contentMode: .fill)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    if isHovering || isCurrent {
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 14, weight: .bold))
                            .frame(width: 36, height: 36)
                            .adaptiveGlass(in: Circle(), interactive: true)
                            .padding(10)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                withAnimation(.easeInOut(duration: 0.15)) {
                    isHovering = hovering
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isCurrent ? Color.accentColor : Color.primary)
                    .lineLimit(1)

                Button {
                    onArtistTap?(track.user.id)
                } label: {
                    Text(track.user.username)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct TrackRowView: View {
    let track: SCTrack
    var language: AppLanguage = .ru
    let isCurrent: Bool
    let isPlaying: Bool
    var isLiked: Bool = false
    var isReposted: Bool = false
    var isDownloading: Bool = false
    let onTap: () -> Void
    var onArtistTap: ((Int) -> Void)? = nil
    var onLikeTap: (() -> Void)? = nil
    var onRepostTap: (() -> Void)? = nil
    var onDownloadTap: (() -> Void)? = nil
    var onCommentsTap: ((SCTrack) -> Void)? = nil
    var onRadioTap: ((SCTrack) -> Void)? = nil

    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 12) {
            CachedAsyncImage(url: track.smallArtworkURL) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.secondary.opacity(0.2))
                    .overlay {
                        Image(systemName: "music.note")
                            .foregroundStyle(.secondary)
                    }
            }
            .frame(width: 46, height: 46)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.body.weight(isCurrent ? .semibold : .regular))
                    .foregroundStyle(isCurrent ? Color.accentColor : Color.primary)
                    .lineLimit(1)

                Button {
                    onArtistTap?(track.user.id)
                } label: {
                    Text(track.user.username)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
            }

            Spacer()

            if let onLikeTap {
                Button(action: onLikeTap) {
                    Image(systemName: isLiked ? "heart.fill" : "heart")
                        .font(.subheadline)
                        .foregroundStyle(isLiked ? Color.pink : Color.secondary)
                        .frame(width: 28, height: 28)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .help(L(isLiked ? "Убрать из избранного" : "Добавить в избранное", lang: language))
            }

            Menu {
                rowMenuItems
            } label: {
                Group {
                    if isDownloading {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: "ellipsis")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 28, height: 28)
                .contentShape(.circle)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help(L("Действия с треком", lang: language))

            if isCurrent {
                Image(systemName: isPlaying ? "speaker.wave.2.fill" : "pause.fill")
                    .foregroundStyle(Color.accentColor)
            }

            Text(formatDuration(track.durationSeconds))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isHovering || isCurrent ? Color.primary.opacity(0.07) : Color.clear)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            onTap()
        }
        .contextMenu {
            if let onLikeTap {
                Button(action: onLikeTap) {
                    Label(L(isLiked ? "Убрать из избранного" : "Добавить в избранное", lang: language), systemImage: isLiked ? "heart.slash" : "heart")
                }
            }
            rowMenuItems
        }
        .onHover { hovering in
            isHovering = hovering
        }
    }

    @ViewBuilder
    private var rowMenuItems: some View {
        if let onRadioTap {
            Button {
                onRadioTap(track)
            } label: {
                Label(L("Запустить радио по треку", "Start track radio", lang: language), systemImage: "dot.radiowaves.left.and.right")
            }
        }

        if let onRepostTap {
            Button(action: onRepostTap) {
                Label(L(isReposted ? "Убрать репост" : "Репостнуть", lang: language), systemImage: "arrow.2.squarepath")
            }
        }

        if let onCommentsTap {
            Button {
                onCommentsTap(track)
            } label: {
                Label(L("Комментарии", lang: language), systemImage: "bubble.left.and.bubble.right")
            }
        }

        if let onDownloadTap {
            Button(action: onDownloadTap) {
                Label(
                    L(isDownloading ? "Скачивание..." : "Скачать MP3 в Загрузки", lang: language),
                    systemImage: "arrow.down.circle"
                )
            }
            .disabled(isDownloading)
        }

        if let onArtistTap {
            Button {
                onArtistTap(track.user.id)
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
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let total = Int(max(0, seconds))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
