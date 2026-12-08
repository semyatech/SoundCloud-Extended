import Foundation

struct SCTrack: Identifiable, Codable, Hashable, Sendable {
    let id: Int
    let title: String
    let duration: Int
    let artworkURL: String?
    let permalinkURL: String?
    let playbackCount: Int?
    let likesCount: Int?
    let user: SCUser
    let media: SCMedia?
    let waveformURL: String?

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case duration
        case artworkURL = "artwork_url"
        case permalinkURL = "permalink_url"
        case playbackCount = "playback_count"
        case likesCount = "likes_count"
        case user
        case media
        case waveformURL = "waveform_url"
    }

    var durationSeconds: TimeInterval {
        TimeInterval(duration) / 1000.0
    }

    var highResArtworkURL: URL? {
        let raw = artworkURL ?? user.avatarURL
        guard let raw else { return nil }
        let upgraded = raw.replacingOccurrences(of: "-large.", with: "-t500x500.")
        return URL(string: upgraded)
    }

    var smallArtworkURL: URL? {
        let raw = artworkURL ?? user.avatarURL
        guard let raw else { return nil }
        return URL(string: raw)
    }
}

struct SCUserBadges: Codable, Hashable, Sendable {
    let pro: Bool?
    let proUnlimited: Bool?
    let verified: Bool?

    enum CodingKeys: String, CodingKey {
        case pro
        case proUnlimited = "pro_unlimited"
        case verified
    }
}

struct SCSubscriptionProduct: Codable, Hashable, Sendable {
    let id: String?
    let name: String?
}

struct SCCreatorSubscription: Codable, Hashable, Sendable {
    let product: SCSubscriptionProduct?
}

struct SCUser: Identifiable, Codable, Hashable, Sendable {
    let id: Int
    let username: String
    let avatarURL: String?
    let fullName: String?
    let city: String?
    let countryCode: String?
    let description: String?
    let followersCount: Int?
    let followingsCount: Int?
    let trackCount: Int?
    let permalinkURL: String?
    var verified: Bool? = nil
    var badges: SCUserBadges? = nil
    var creatorSubscription: SCCreatorSubscription? = nil
    var creatorSubscriptions: [SCCreatorSubscription]? = nil

    enum CodingKeys: String, CodingKey {
        case id
        case username
        case avatarURL = "avatar_url"
        case fullName = "full_name"
        case city
        case countryCode = "country_code"
        case description
        case followersCount = "followers_count"
        case followingsCount = "followings_count"
        case trackCount = "track_count"
        case permalinkURL = "permalink_url"
        case verified
        case badges
        case creatorSubscription = "creator_subscription"
        case creatorSubscriptions = "creator_subscriptions"
    }

    var highResAvatarURL: URL? {
        guard let avatarURL else { return nil }
        let upgraded = avatarURL.replacingOccurrences(of: "-large.", with: "-t500x500.")
        return URL(string: upgraded)
    }

    var isVerified: Bool {
        (verified ?? false) || (badges?.verified ?? false)
    }

    var subscriptionLabel: String? {
        if let name = creatorSubscription?.product?.name, !name.isEmpty, name.lowercased() != "free" {
            return name
        }
        if let name = creatorSubscriptions?.first(where: { ($0.product?.name ?? "").lowercased() != "free" })?.product?.name,
           !name.isEmpty {
            return name
        }
        if badges?.proUnlimited == true {
            return "Artist Pro"
        }
        if badges?.pro == true {
            return "Artist"
        }
        return nil
    }
}

struct SCMedia: Codable, Hashable, Sendable {
    let transcodings: [SCTranscoding]
}

struct SCTranscoding: Codable, Hashable, Sendable {
    let url: String
    let preset: String?
    let format: SCFormat
}

struct SCFormat: Codable, Hashable, Sendable {
    let `protocol`: String
    let mimeType: String?

    enum CodingKeys: String, CodingKey {
        case `protocol`
        case mimeType = "mime_type"
    }
}

struct SCSearchResponse: Codable, Sendable {
    let collection: [SCTrack]
    let nextHref: String?

    enum CodingKeys: String, CodingKey {
        case collection
        case nextHref = "next_href"
    }
}

struct SCStreamURLResponse: Codable, Sendable {
    let url: String
}

struct SCComment: Identifiable, Codable, Hashable, Sendable {
    let id: Int
    let body: String
    let createdAt: String
    let timestamp: Int?
    let user: SCUser

    enum CodingKeys: String, CodingKey {
        case id
        case body
        case createdAt = "created_at"
        case timestamp
        case user
    }

    var timestampSeconds: TimeInterval? {
        guard let timestamp else { return nil }
        return TimeInterval(timestamp) / 1000.0
    }
}

struct SCCommentsResponse: Codable, Sendable {
    let collection: [SCComment]
}

struct SCLikesResponse: Codable, Sendable {
    let collection: [SCLikeItem]
}

struct SCLikeItem: Codable, Sendable {
    let track: SCTrack?
    let playlist: SCPlaylist?
}

struct SCPlaylist: Identifiable, Codable, Hashable, Sendable {
    let id: Int
    let title: String
    let artworkURL: String?
    let trackCount: Int?
    let permalinkURL: String?
    let user: SCUser?
    let tracks: [SCPlaylistTrackStub]?

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case artworkURL = "artwork_url"
        case trackCount = "track_count"
        case permalinkURL = "permalink_url"
        case user
        case tracks
    }

    var shareURL: URL? {
        if let permalinkURL, let url = URL(string: permalinkURL) {
            return url
        }
        return URL(string: "https://soundcloud.com")
    }

    var fullTracks: [SCTrack] {
        (tracks ?? []).compactMap { $0.asFullTrack() }
    }

    var highResArtworkURL: URL? {
        let raw = artworkURL ?? tracks?.first?.artworkURL ?? user?.avatarURL
        guard let raw else { return nil }
        let upgraded = raw.replacingOccurrences(of: "-large.", with: "-t500x500.")
        return URL(string: upgraded)
    }
}

struct SCPlaylistsLikedResponse: Codable, Sendable {
    let collection: [SCPlaylistLikedEntry]
}

struct SCPlaylistLikedEntry: Codable, Sendable {
    let playlist: SCPlaylist?
}

struct SCPlaylistCollectionResponse: Codable, Sendable {
    let collection: [SCPlaylist]

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        var unkeyed = try container.nestedUnkeyedContainer(forKey: .collection)
        var items: [SCPlaylist] = []
        while !unkeyed.isAtEnd {
            if let item = try? unkeyed.decode(SCPlaylist.self) {
                items.append(item)
            } else {
                _ = try? unkeyed.decode(AnyCodableSkip.self)
            }
        }
        self.collection = items
    }

    enum CodingKeys: String, CodingKey {
        case collection
    }
}

struct SCPlaylistDetail: Codable, Sendable {
    let id: String
    let title: String?
    let artworkURL: String?
    let trackCount: Int?
    let user: SCUser?
    let tracks: [SCPlaylistTrackStub]?

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case artworkURL = "artwork_url"
        case trackCount = "track_count"
        case user
        case tracks
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let intId = try? container.decode(Int.self, forKey: .id) {
            self.id = String(intId)
        } else {
            self.id = (try? container.decode(String.self, forKey: .id)) ?? ""
        }
        self.title = try container.decodeIfPresent(String.self, forKey: .title)
        self.artworkURL = try container.decodeIfPresent(String.self, forKey: .artworkURL)
        self.trackCount = try container.decodeIfPresent(Int.self, forKey: .trackCount)
        self.user = try container.decodeIfPresent(SCUser.self, forKey: .user)
        self.tracks = try container.decodeIfPresent([SCPlaylistTrackStub].self, forKey: .tracks)
    }
}

struct SCPlaylistTrackStub: Codable, Hashable, Sendable {
    let id: Int
    let title: String?
    let duration: Int?
    let artworkURL: String?
    let permalinkURL: String?
    let playbackCount: Int?
    let likesCount: Int?
    let user: SCUser?
    let media: SCMedia?
    let waveformURL: String?

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case duration
        case artworkURL = "artwork_url"
        case permalinkURL = "permalink_url"
        case playbackCount = "playback_count"
        case likesCount = "likes_count"
        case user
        case media
        case waveformURL = "waveform_url"
    }

    func asFullTrack() -> SCTrack? {
        guard let title, let duration, let user else { return nil }
        return SCTrack(
            id: id,
            title: title,
            duration: duration,
            artworkURL: artworkURL,
            permalinkURL: permalinkURL,
            playbackCount: playbackCount,
            likesCount: likesCount,
            user: user,
            media: media,
            waveformURL: waveformURL
        )
    }
}

struct SCMixedSelectionsResponse: Codable, Sendable {
    let collection: [SCSelectionSection]
}

struct SCSelectionSection: Identifiable, Codable, Sendable {
    let id: String
    let title: String?
    let description: String?
    let items: SCSelectionItems?
}

struct SCSelectionItems: Codable, Sendable {
    let collection: [SCSelectionCard]

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        var unkeyed = try container.nestedUnkeyedContainer(forKey: .collection)
        var items: [SCSelectionCard] = []
        while !unkeyed.isAtEnd {
            if let item = try? unkeyed.decode(SCSelectionCard.self) {
                items.append(item)
            } else {
                _ = try? unkeyed.decode(AnyCodableSkip.self)
            }
        }
        self.collection = items
    }

    enum CodingKeys: String, CodingKey {
        case collection
    }
}

private struct AnyCodableSkip: Decodable {}

struct SCSelectionCard: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let kind: String?
    let urn: String?
    let title: String
    let artworkURL: String?
    let calculatedArtworkURL: String?
    let trackCount: Int?
    let permalinkURL: String?
    let user: SCUser?

    enum CodingKeys: String, CodingKey {
        case id
        case kind
        case urn
        case title
        case username
        case artworkURL = "artwork_url"
        case calculatedArtworkURL = "calculated_artwork_url"
        case avatarURL = "avatar_url"
        case trackCount = "track_count"
        case permalinkURL = "permalink_url"
        case user
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let intId = try? container.decode(Int.self, forKey: .id) {
            self.id = String(intId)
        } else if let strId = try? container.decode(String.self, forKey: .id) {
            self.id = strId
        } else {
            self.id = try container.decode(String.self, forKey: .urn)
        }
        self.kind = try container.decodeIfPresent(String.self, forKey: .kind)
        self.urn = try container.decodeIfPresent(String.self, forKey: .urn)
        let decodedTitle = try container.decodeIfPresent(String.self, forKey: .title)
        let decodedUsername = try container.decodeIfPresent(String.self, forKey: .username)
        self.user = try container.decodeIfPresent(SCUser.self, forKey: .user)
        self.title = decodedTitle ?? decodedUsername ?? self.user?.username ?? "Подборка"
        let art = try container.decodeIfPresent(String.self, forKey: .artworkURL)
        let avatar = try container.decodeIfPresent(String.self, forKey: .avatarURL)
        self.artworkURL = art ?? avatar
        self.calculatedArtworkURL = try container.decodeIfPresent(String.self, forKey: .calculatedArtworkURL)
        self.trackCount = try container.decodeIfPresent(Int.self, forKey: .trackCount)
        self.permalinkURL = try container.decodeIfPresent(String.self, forKey: .permalinkURL)
    }

    init(album: SCPlaylist) {
        self.id = String(album.id)
        self.kind = "playlist"
        self.urn = nil
        self.title = album.title
        self.permalinkURL = album.permalinkURL
        self.artworkURL = album.artworkURL ?? album.tracks?.first?.artworkURL
        self.calculatedArtworkURL = nil
        self.trackCount = album.trackCount
        self.user = album.user
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encodeIfPresent(kind, forKey: .kind)
        try container.encodeIfPresent(urn, forKey: .urn)
        try container.encode(title, forKey: .title)
        try container.encodeIfPresent(artworkURL, forKey: .artworkURL)
        try container.encodeIfPresent(calculatedArtworkURL, forKey: .calculatedArtworkURL)
        try container.encodeIfPresent(trackCount, forKey: .trackCount)
        try container.encodeIfPresent(user, forKey: .user)
    }

    var isSystemPlaylist: Bool {
        kind == "system-playlist" || (urn?.contains("system-playlists") == true) || id.contains("system-playlists")
    }

    var highResArtworkURL: URL? {
        let raw = artworkURL ?? calculatedArtworkURL ?? user?.avatarURL
        guard let raw else { return nil }
        let upgraded = raw.replacingOccurrences(of: "-large.", with: "-t500x500.")
        return URL(string: upgraded)
    }
}

struct SCStreamResponse: Codable, Sendable {
    let collection: [SCStreamEntry]
}

struct SCStreamEntry: Codable, Sendable {
    let track: SCTrack?
}

struct SCUsersResponse: Codable, Sendable {
    let collection: [SCUser]
}

struct SCPlayHistoryResponse: Codable, Sendable {
    let collection: [SCPlayHistoryItem]
}

struct SCPlayHistoryItem: Codable, Sendable {
    let track: SCTrack?
}


struct SCWaveformResponse: Codable, Sendable {
    let width: Int
    let height: Int
    let samples: [Int]
}

struct SCSpotlightResponse: Codable, Sendable {
    let collection: [SCSpotlightEntry]
}

struct SCSpotlightEntry: Codable, Sendable {
    let track: SCTrack?
    let kind: String?
    let id: Int?
    let title: String?
}

struct SCMessage: Identifiable, Codable, Hashable, Sendable {
    let id: Int
    let content: String?
    let createdAt: String?
    let sender: SCUser?
    let senderId: Int?

    enum CodingKeys: String, CodingKey {
        case id
        case content
        case createdAt = "created_at"
        case sender
        case senderId = "sender_id"
    }
}

struct SCConversation: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let lastMessage: SCMessage?
    let users: [SCUser]?
    let unread: Bool?

    enum CodingKeys: String, CodingKey {
        case id
        case lastMessage = "last_message"
        case users
        case unread
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let strId = try? container.decode(String.self, forKey: .id) {
            self.id = strId
        } else if let intId = try? container.decode(Int.self, forKey: .id) {
            self.id = String(intId)
        } else {
            self.id = UUID().uuidString
        }
        self.lastMessage = try? container.decodeIfPresent(SCMessage.self, forKey: .lastMessage)
        self.users = try? container.decodeIfPresent([SCUser].self, forKey: .users)
        self.unread = try? container.decodeIfPresent(Bool.self, forKey: .unread)
    }
}

struct SCConversationsResponse: Codable, Sendable {
    let collection: [SCConversation]
}

struct SCMessagesResponse: Codable, Sendable {
    let collection: [SCMessage]
}

struct SCSearchSuggestion: Codable, Sendable {
    let output: String?
    let query: String?
}

struct SCSearchSuggestionsResponse: Codable, Sendable {
    let collection: [SCSearchSuggestion]
}
