import AVFoundation
import Foundation

enum SoundCloudAPIError: LocalizedError, Sendable {
    case invalidURL
    case clientIDNotFound
    case noPlayableStream
    case notAuthenticated
    case httpError(Int)
    case decodingError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Некорректный URL."
        case .clientIDNotFound:
            return "Не удалось автоматически получить client_id SoundCloud. Укажите его вручную в Настройках."
        case .noPlayableStream:
            return "Для этого трека нет доступного аудиопотока (возможно, он ограничен по региону или требует Go+)."
        case .notAuthenticated:
            return "Необходимо войти в аккаунт SoundCloud."
        case .httpError(let code):
            return "Ошибка сервера SoundCloud (HTTP \(code))."
        case .decodingError(let message):
            return "Ошибка разбора ответа: \(message)"
        }
    }
}

actor SoundCloudAPI {
    static let shared = SoundCloudAPI()

    private static let oauthDefaultsKey = "sc_oauth_token"

    private let session: URLSession
    private var cachedClientID: String?
    private var customClientID: String?
    private var oauthToken: String?
    private var appVersion: String?

    init() {
        let config = URLSessionConfiguration.default
        config.httpAdditionalHeaders = [
            "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15",
            "Origin": "https://soundcloud.com",
            "Referer": "https://soundcloud.com/",
            "Accept": "application/json, text/javascript, */*; q=0.01",
            "Accept-Language": "ru-RU,ru;q=0.9,en-US;q=0.8,en;q=0.7"
        ]
        self.session = URLSession(configuration: config)
        self.oauthToken = UserDefaults.standard.string(forKey: Self.oauthDefaultsKey)
    }

    func setCustomClientID(_ id: String?) {
        let trimmed = id?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.customClientID = (trimmed?.isEmpty == false) ? trimmed : nil
    }

    func currentClientID() -> String? {
        customClientID ?? cachedClientID
    }

    func setOAuthToken(_ token: String?) {
        let trimmed = token?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let trimmed, !trimmed.isEmpty {
            self.oauthToken = trimmed
            UserDefaults.standard.set(trimmed, forKey: Self.oauthDefaultsKey)
        } else {
            self.oauthToken = nil
            UserDefaults.standard.removeObject(forKey: Self.oauthDefaultsKey)
        }
    }

    func currentOAuthToken() -> String? {
        oauthToken
    }

    func isLoggedIn() -> Bool {
        guard let oauthToken else { return false }
        return !oauthToken.isEmpty
    }

    func ensureClientID() async throws -> String {
        if let customClientID, !customClientID.isEmpty {
            return customClientID
        }
        if let cachedClientID, !cachedClientID.isEmpty {
            return cachedClientID
        }

        let extracted = try await fetchClientIDFromWeb()
        self.cachedClientID = extracted
        return extracted
    }

    func refreshClientID() async throws -> String {
        cachedClientID = nil
        return try await ensureClientID()
    }

    // MARK: - Search & Discovery

    func fetchSearchSuggestions(query: String, limit: Int = 8) async -> [String] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let clientID = try? await ensureClientID() else {
            return []
        }
        var components = URLComponents(string: "https://api-v2.soundcloud.com/search/queries")
        components?.queryItems = [
            URLQueryItem(name: "q", value: trimmed),
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url,
              let data = try? await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: false),
              let decoded = try? JSONDecoder().decode(SCSearchSuggestionsResponse.self, from: data) else {
            return []
        }
        var seen = Set<String>()
        return decoded.collection.compactMap { item -> String? in
            let text = (item.output ?? item.query ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty, seen.insert(text.lowercased()).inserted else { return nil }
            return text
        }
    }

    func searchTracks(query: String, limit: Int = 25) async throws -> [SCTrack] {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/search/tracks")
        components?.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url else {
            throw SoundCloudAPIError.invalidURL
        }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        do {
            let response = try JSONDecoder().decode(SCSearchResponse.self, from: data)
            return response.collection
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func searchAlbums(query: String, limit: Int = 12) async throws -> [SCPlaylist] {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/search/albums")
        components?.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        do {
            return try JSONDecoder().decode(SCPlaylistCollectionResponse.self, from: data).collection
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    /// Track station ("Start station"): the official site builds it from /tracks/{id}/related.
    func fetchRelatedTracks(for track: SCTrack, limit: Int = 40) async throws -> [SCTrack] {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/tracks/\(track.id)/related")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        do {
            return try JSONDecoder().decode(SCSearchResponse.self, from: data).collection
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func fetchCharts(genreQuery: String = "electronic", limit: Int = 24) async throws -> [SCTrack] {
        try await searchTracks(query: genreQuery, limit: limit)
    }

    func resolveTrackURL(_ pageURL: String) async throws -> SCTrack {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/resolve")
        components?.queryItems = [
            URLQueryItem(name: "url", value: pageURL),
            URLQueryItem(name: "client_id", value: clientID)
        ]
        guard let url = components?.url else {
            throw SoundCloudAPIError.invalidURL
        }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        do {
            return try JSONDecoder().decode(SCTrack.self, from: data)
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    /// Downloads SoundCloud waveform samples and normalizes them to 0...1.
    func fetchWaveform(for track: SCTrack) async -> [Float] {
        guard let raw = track.waveformURL else { return [] }
        // SoundCloud serves the same data as JSON next to the PNG: replace ".png" with ".json"
        let jsonString = raw.replacingOccurrences(of: ".png", with: ".json")
        guard let url = URL(string: jsonString) else { return [] }
        do {
            let (data, _) = try await session.data(from: url)
            let decoded = try JSONDecoder().decode(SCWaveformResponse.self, from: data)
            let maxValue = Float(max(decoded.height, decoded.samples.max() ?? 1, 1))
            return decoded.samples.map { min(1, max(0, Float($0) / maxValue)) }
        } catch {
            return []
        }
    }

    func fetchTrack(id: Int) async throws -> SCTrack {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/tracks/\(id)")
        components?.queryItems = [URLQueryItem(name: "client_id", value: clientID)]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        do {
            return try JSONDecoder().decode(SCTrack.self, from: data)
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func resolveStreamURL(for track: SCTrack) async throws -> URL {
        var transcodings = track.media?.transcodings ?? []
        if transcodings.isEmpty {
            if let refreshed = try? await fetchTrack(id: track.id) {
                transcodings = refreshed.media?.transcodings ?? []
            }
        }
        guard !transcodings.isEmpty else {
            throw SoundCloudAPIError.noPlayableStream
        }

        // AVPlayer supports MP3 and AAC (mp4a), but cannot play Ogg/Opus natively.
        let isOpus: (SCTranscoding) -> Bool = { t in
            let mime = (t.format.mimeType ?? "").lowercased()
            let preset = (t.preset ?? "").lowercased()
            return mime.contains("ogg") || mime.contains("opus") || preset.contains("opus")
        }

        let progressiveCompatible = transcodings.filter { $0.format.protocol == "progressive" && !isOpus($0) }
        let hlsMPEGOrAAC = transcodings.filter { $0.format.protocol == "hls" && !isOpus($0) }
        let orderedCandidates = prioritizeTranscodings(progressive: progressiveCompatible, hls: hlsMPEGOrAAC) + transcodings.filter { isOpus($0) }

        let clientID = try await ensureClientID()
        var lastError: Error = SoundCloudAPIError.noPlayableStream

        for candidate in orderedCandidates {
            guard var components = URLComponents(string: candidate.url) else { continue }
            var items = components.queryItems ?? []
            items.append(URLQueryItem(name: "client_id", value: clientID))
            components.queryItems = items
            guard let requestURL = components.url else { continue }

            do {
                let data = try await performRequest(url: requestURL, method: "GET", body: nil, retryOnUnauthorized: true)
                let streamResponse = try JSONDecoder().decode(SCStreamURLResponse.self, from: data)
                if let finalURL = URL(string: streamResponse.url) {
                    return finalURL
                }
            } catch {
                lastError = error
            }
        }

        throw lastError
    }

    private func prioritizeTranscodings(progressive: [SCTranscoding], hls: [SCTranscoding]) -> [SCTranscoding] {
        let quality = UserDefaults.standard.string(forKey: "sc_audio_quality") ?? "auto"
        let isHQ: (SCTranscoding) -> Bool = { t in
            let preset = (t.preset ?? "").lowercased()
            let mime = (t.format.mimeType ?? "").lowercased()
            return preset.contains("aac") || preset.contains("hq") || mime.contains("mp4a")
        }
        let all = progressive + hls
        switch quality {
        case "high":
            let hq = all.filter(isHQ)
            let rest = all.filter { !isHQ($0) }
            return hq + rest
        case "standard":
            return progressive + hls
        case "dataSaver":
            return (hls.filter { !isHQ($0) } + progressive + hls)
                .reduce(into: [SCTranscoding]()) { acc, item in
                    if !acc.contains(item) { acc.append(item) }
                }
        default: // auto
            let progHQ = progressive.filter(isHQ)
            let hlsHQ = hls.filter(isHQ)
            let progRest = progressive.filter { !isHQ($0) }
            let hlsRest = hls.filter { !isHQ($0) }
            return progHQ + progRest + hlsHQ + hlsRest
        }
    }

    func cachePlayableAudioFile(for track: SCTrack) async throws -> URL {
        let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
            .appendingPathComponent("AudioStreamCache", isDirectory: true)
            ?? FileManager.default.temporaryDirectory.appendingPathComponent("AudioStreamCache", isDirectory: true)
        try? FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)

        let cachedURL = cacheDir.appendingPathComponent("\(track.id).mp3")
        let cachedM4AURL = cacheDir.appendingPathComponent("\(track.id).m4a")
        let cachedCAFURL = cacheDir.appendingPathComponent("\(track.id).caf")
        for existing in [cachedURL, cachedM4AURL, cachedCAFURL] {
            if FileManager.default.fileExists(atPath: existing.path),
               let attrs = try? FileManager.default.attributesOfItem(atPath: existing.path),
               let size = attrs[.size] as? Int64, size > 1024,
               (try? AVAudioFile(forReading: existing)) != nil {
                return existing
            }
        }

        var workingTrack = track
        if workingTrack.media?.transcodings.isEmpty ?? true {
            if let full = try? await fetchTrack(id: track.id) {
                workingTrack = full
            }
        }
        guard let transcodings = workingTrack.media?.transcodings, !transcodings.isEmpty else {
            throw SoundCloudAPIError.noPlayableStream
        }

        let isOpus: (SCTranscoding) -> Bool = { t in
            let mime = (t.format.mimeType ?? "").lowercased()
            let preset = (t.preset ?? "").lowercased()
            return mime.contains("ogg") || mime.contains("opus") || preset.contains("opus")
        }

        let progressiveMP3 = transcodings.filter { $0.format.protocol == "progressive" && !isOpus($0) }
        let hlsCompatible = transcodings.filter { $0.format.protocol == "hls" && !isOpus($0) }
        let candidates = prioritizeTranscodings(progressive: progressiveMP3, hls: hlsCompatible)

        let clientID = try await ensureClientID()
        var lastError: Error = SoundCloudAPIError.noPlayableStream

        for chosen in candidates {
            guard var components = URLComponents(string: chosen.url) else { continue }
            var items = components.queryItems ?? []
            items.append(URLQueryItem(name: "client_id", value: clientID))
            components.queryItems = items
            guard let requestURL = components.url else { continue }

            do {
                let data = try await performRequest(url: requestURL, method: "GET", body: nil, retryOnUnauthorized: true)
                let streamResponse = try JSONDecoder().decode(SCStreamURLResponse.self, from: data)
                guard let streamURL = URL(string: streamResponse.url) else { continue }

                if chosen.format.protocol == "progressive" {
                    let (tempURL, response) = try await session.download(from: streamURL)
                    if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                        throw SoundCloudAPIError.httpError(http.statusCode)
                    }
                    try? FileManager.default.removeItem(at: cachedURL)
                    try FileManager.default.moveItem(at: tempURL, to: cachedURL)
                    return cachedURL
                } else {
                    let (m3u8Data, _) = try await session.data(from: streamURL)
                    guard let m3u8Text = String(data: m3u8Data, encoding: .utf8) else { continue }
                    var initURL: URL?
                    for rawLine in m3u8Text.components(separatedBy: .newlines) {
                        let trimmed = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
                        if trimmed.hasPrefix("#EXT-X-MAP:"),
                           let uriRange = trimmed.range(of: "URI=\""),
                           let endRange = trimmed[uriRange.upperBound...].range(of: "\"") {
                            let uriStr = String(trimmed[uriRange.upperBound..<endRange.lowerBound])
                            initURL = (uriStr.hasPrefix("http://") || uriStr.hasPrefix("https://"))
                                ? URL(string: uriStr)
                                : URL(string: uriStr, relativeTo: streamURL)
                            break
                        }
                    }

                    let segmentURLs = m3u8Text
                        .components(separatedBy: .newlines)
                        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                        .filter { !$0.isEmpty && !$0.hasPrefix("#") }
                        .compactMap { line -> URL? in
                            if line.hasPrefix("http://") || line.hasPrefix("https://") {
                                return URL(string: line)
                            }
                            return URL(string: line, relativeTo: streamURL)
                        }
                    guard !segmentURLs.isEmpty else { continue }

                    var combined = Data()
                    if let initURL {
                        let (initData, _) = try await session.data(from: initURL)
                        combined.append(initData)
                    }
                    for segURL in segmentURLs {
                        if Task.isCancelled { throw CancellationError() }
                        let (segData, _) = try await session.data(from: segURL)
                        combined.append(segData)
                    }

                    let rawLocalURL = initURL != nil ? cachedM4AURL : cachedURL
                    try combined.write(to: rawLocalURL, options: .atomic)
                    if (try? AVAudioFile(forReading: rawLocalURL)) != nil {
                        return rawLocalURL
                    }

                    // Fallback: decode local fMP4/HLS container into standard PCM CAF for AVAudioEngine
                    if await convertLocalAudioToCAF(sourceURL: rawLocalURL, destinationURL: cachedCAFURL) {
                        try? FileManager.default.removeItem(at: rawLocalURL)
                        return cachedCAFURL
                    }
                }
            } catch {
                lastError = error
            }
        }

        throw lastError
    }

    private func convertLocalAudioToCAF(sourceURL: URL, destinationURL: URL) async -> Bool {
        let asset = AVURLAsset(url: sourceURL)
        guard let exporter = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
            return false
        }
        let tempM4A = destinationURL.deletingPathExtension().appendingPathExtension("export.m4a")
        try? FileManager.default.removeItem(at: tempM4A)
        try? FileManager.default.removeItem(at: destinationURL)
        do {
            try await exporter.export(to: tempM4A, as: .m4a)
            if (try? AVAudioFile(forReading: tempM4A)) != nil {
                try? FileManager.default.moveItem(at: tempM4A, to: destinationURL)
                return true
            }
        } catch {
            try? FileManager.default.removeItem(at: tempM4A)
        }
        return false
    }

    func downloadTrackToDownloads(_ track: SCTrack, into customDirectory: URL? = nil, prefixIndex: Int? = nil) async throws -> URL {
        guard let transcodings = track.media?.transcodings, !transcodings.isEmpty else {
            throw SoundCloudAPIError.noPlayableStream
        }

        let progressive = transcodings.first(where: { $0.format.protocol == "progressive" })
        let chosen = progressive ?? transcodings.first(where: { $0.format.protocol == "hls" }) ?? transcodings.first
        guard let chosen else {
            throw SoundCloudAPIError.noPlayableStream
        }

        let clientID = try await ensureClientID()
        guard var components = URLComponents(string: chosen.url) else {
            throw SoundCloudAPIError.invalidURL
        }
        var items = components.queryItems ?? []
        items.append(URLQueryItem(name: "client_id", value: clientID))
        components.queryItems = items

        guard let requestURL = components.url else {
            throw SoundCloudAPIError.invalidURL
        }

        let data = try await performRequest(url: requestURL, method: "GET", body: nil, retryOnUnauthorized: true)
        let streamResponse = try JSONDecoder().decode(SCStreamURLResponse.self, from: data)
        guard let streamURL = URL(string: streamResponse.url) else {
            throw SoundCloudAPIError.invalidURL
        }

        let targetDir: URL
        if let customDirectory {
            targetDir = customDirectory
        } else {
            targetDir = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
                ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Downloads")
        }
        let destinationURL = uniqueMP3Destination(in: targetDir, track: track, prefixIndex: prefixIndex)

        if chosen.format.protocol == "progressive" {
            let (tempURL, response) = try await session.download(from: streamURL)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                throw SoundCloudAPIError.httpError(http.statusCode)
            }
            try FileManager.default.moveItem(at: tempURL, to: destinationURL)
            await ID3Tagger.embedMetadata(into: destinationURL, track: track, session: session)
            return destinationURL
        } else {
            // HLS (.m3u8): fetch playlist and concatenate audio segments
            let (m3u8Data, _) = try await session.data(from: streamURL)
            guard let m3u8Text = String(data: m3u8Data, encoding: .utf8) else {
                throw SoundCloudAPIError.noPlayableStream
            }
            let segmentURLs = m3u8Text
                .components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty && !$0.hasPrefix("#") }
                .compactMap { line -> URL? in
                    if line.hasPrefix("http://") || line.hasPrefix("https://") {
                        return URL(string: line)
                    }
                    return URL(string: line, relativeTo: streamURL)
                }

            guard !segmentURLs.isEmpty else {
                throw SoundCloudAPIError.noPlayableStream
            }

            var combined = Data()
            for segURL in segmentURLs {
                let (segData, _) = try await session.data(from: segURL)
                combined.append(segData)
            }
            try combined.write(to: destinationURL, options: .atomic)
            await ID3Tagger.embedMetadata(into: destinationURL, track: track, session: session)
            return destinationURL
        }
    }

    func createPlaylistDownloadFolder(title: String) throws -> URL {
        let downloadsDir = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Downloads")
        let invalidChars = CharacterSet(charactersIn: "/:\\?%*|\"<>")
        let safeTitle = title.components(separatedBy: invalidChars).joined(separator: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let baseName = safeTitle.isEmpty ? "Playlist" : safeTitle

        var candidate = downloadsDir.appendingPathComponent(baseName, isDirectory: true)
        var counter = 1
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = downloadsDir.appendingPathComponent("\(baseName) (\(counter))", isDirectory: true)
            counter += 1
        }
        try FileManager.default.createDirectory(at: candidate, withIntermediateDirectories: true)
        return candidate
    }

    private func uniqueMP3Destination(in directory: URL, track: SCTrack, prefixIndex: Int? = nil) -> URL {
        let prefix = prefixIndex.map { String(format: "%02d - ", $0) } ?? ""
        let rawName = "\(prefix)\(track.user.username) - \(track.title)"
        let invalidChars = CharacterSet(charactersIn: "/:\\?%*|\"<>")
        let safeName = rawName.components(separatedBy: invalidChars).joined(separator: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let baseName = safeName.isEmpty ? "track_\(track.id)" : safeName

        var candidate = directory.appendingPathComponent("\(baseName).mp3")
        var counter = 1
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = directory.appendingPathComponent("\(baseName) (\(counter)).mp3")
            counter += 1
        }
        return candidate
    }

    // MARK: - Users & Profiles

    func fetchUser(id: Int) async throws -> SCUser {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/users/\(id)")
        components?.queryItems = [URLQueryItem(name: "client_id", value: clientID)]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        do {
            return try JSONDecoder().decode(SCUser.self, from: data)
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func fetchUserTracks(userId: Int, limit: Int = 30) async throws -> [SCTrack] {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/users/\(userId)/tracks")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        do {
            return try JSONDecoder().decode(SCSearchResponse.self, from: data).collection
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func fetchUserAlbums(userId: Int, limit: Int = 30) async throws -> [SCPlaylist] {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/users/\(userId)/albums")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        do {
            return try JSONDecoder().decode(SCPlaylistCollectionResponse.self, from: data).collection
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func fetchUserTopTracks(userId: Int, limit: Int = 30) async throws -> [SCTrack] {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/users/\(userId)/toptracks")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        return (try? JSONDecoder().decode(SCSearchResponse.self, from: data).collection) ?? []
    }

    func fetchUserSpotlight(userId: Int, limit: Int = 30) async throws -> [SCTrack] {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/users/\(userId)/spotlight")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        if let direct = try? JSONDecoder().decode(SCSearchResponse.self, from: data), !direct.collection.isEmpty {
            return direct.collection
        }
        if let wrapped = try? JSONDecoder().decode(SCSpotlightResponse.self, from: data) {
            return wrapped.collection.compactMap(\.track)
        }
        return []
    }

    func fetchUserReposts(userId: Int, limit: Int = 30) async throws -> [SCTrack] {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/stream/users/\(userId)/reposts")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        return (try? JSONDecoder().decode(SCStreamResponse.self, from: data).collection.compactMap(\.track)) ?? []
    }

    func fetchUserFollowers(userId: Int, limit: Int = 40) async throws -> [SCUser] {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/users/\(userId)/followers")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        return (try? JSONDecoder().decode(SCUsersResponse.self, from: data).collection) ?? []
    }

    func fetchUserFollowings(userId: Int, limit: Int = 100) async throws -> [SCUser] {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/users/\(userId)/followings")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        return (try? JSONDecoder().decode(SCUsersResponse.self, from: data).collection) ?? []
    }

    // MARK: - Direct Messages

    func fetchConversations(limit: Int = 30) async throws -> [SCConversation] {
        guard isLoggedIn() else { throw SoundCloudAPIError.notAuthenticated }
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/me/conversations")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        return try JSONDecoder().decode(SCConversationsResponse.self, from: data).collection
    }

    func fetchConversationMessages(otherUserId: Int, limit: Int = 40) async throws -> [SCMessage] {
        guard isLoggedIn() else { throw SoundCloudAPIError.notAuthenticated }
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/me/conversations/\(otherUserId)/messages")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        return try JSONDecoder().decode(SCMessagesResponse.self, from: data).collection
    }

    func sendDirectMessage(to userId: Int, content: String) async throws {
        guard isLoggedIn() else { throw SoundCloudAPIError.notAuthenticated }
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/me/conversations/\(userId)/messages")
        components?.queryItems = [URLQueryItem(name: "client_id", value: clientID)]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let payload = ["contents": content]
        let body = try JSONSerialization.data(withJSONObject: payload)
        _ = try await performRequest(url: url, method: "POST", body: body, retryOnUnauthorized: true)
    }

    // MARK: - Comments

    func fetchComments(trackId: Int, limit: Int = 50) async throws -> [SCComment] {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/tracks/\(trackId)/comments")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "threaded", value: "1"),
            URLQueryItem(name: "filter_replies", value: "0"),
            URLQueryItem(name: "limit", value: String(limit))
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        do {
            return try JSONDecoder().decode(SCCommentsResponse.self, from: data).collection
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func postComment(trackId: Int, body: String, timestampMs: Int) async throws -> SCComment {
        guard isLoggedIn() else { throw SoundCloudAPIError.notAuthenticated }
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/tracks/\(trackId)/comments")
        components?.queryItems = [URLQueryItem(name: "client_id", value: clientID)]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let payload: [String: Any] = [
            "comment": [
                "body": body,
                "timestamp": timestampMs
            ]
        ]
        let jsonData = try JSONSerialization.data(withJSONObject: payload)
        let data = try await performRequest(url: url, method: "POST", body: jsonData, retryOnUnauthorized: false)
        do {
            return try JSONDecoder().decode(SCComment.self, from: data)
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    // MARK: - Authenticated Account (/me, Likes, Edit Profile)

    func fetchMe() async throws -> SCUser {
        guard isLoggedIn() else { throw SoundCloudAPIError.notAuthenticated }
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/me")
        components?.queryItems = [URLQueryItem(name: "client_id", value: clientID)]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: false)
        do {
            return try JSONDecoder().decode(SCUser.self, from: data)
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func updateMe(username: String, fullName: String, city: String, description: String) async throws -> SCUser {
        guard isLoggedIn() else { throw SoundCloudAPIError.notAuthenticated }
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/me")
        components?.queryItems = [URLQueryItem(name: "client_id", value: clientID)]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let payload: [String: Any] = [
            "user": [
                "username": username,
                "full_name": fullName,
                "city": city,
                "description": description
            ]
        ]
        let jsonData = try JSONSerialization.data(withJSONObject: payload)
        let data = try await performRequest(url: url, method: "PUT", body: jsonData, retryOnUnauthorized: false)
        do {
            return try JSONDecoder().decode(SCUser.self, from: data)
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func fetchMyLikes(userId: Int? = nil, limit: Int = 50) async throws -> [SCTrack] {
        guard isLoggedIn() else { throw SoundCloudAPIError.notAuthenticated }
        let resolvedUserId: Int
        if let userId {
            resolvedUserId = userId
        } else {
            resolvedUserId = try await fetchMe().id
        }

        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/users/\(resolvedUserId)/track_likes")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: false)
        do {
            let response = try JSONDecoder().decode(SCLikesResponse.self, from: data)
            return response.collection.compactMap(\.track)
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func fetchMyPlaylists(userId: Int, limit: Int = 50) async throws -> [SCPlaylist] {
        guard isLoggedIn() else { throw SoundCloudAPIError.notAuthenticated }
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/users/\(userId)/playlists/liked_and_owned")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: false)
        do {
            let response = try JSONDecoder().decode(SCPlaylistsLikedResponse.self, from: data)
            return response.collection.compactMap(\.playlist)
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func fetchSelectionCardTracks(_ card: SCSelectionCard) async throws -> [SCTrack] {
        if card.isSystemPlaylist {
            let clientID = try await ensureClientID()
            let urn = card.urn ?? card.id
            let encoded = urn.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? urn
            var components = URLComponents(string: "https://api-v2.soundcloud.com/system-playlists/\(encoded)")
            components?.queryItems = [URLQueryItem(name: "client_id", value: clientID)]
            guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

            let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
            let detail = try JSONDecoder().decode(SCPlaylistDetail.self, from: data)
            return try await resolvePlaylistStubs(detail.tracks ?? [], clientID: clientID)
        } else if let intID = Int(card.id) {
            return try await fetchPlaylistTracks(id: intID)
        } else {
            return []
        }
    }

    func fetchPlaylistTracks(id: Int) async throws -> [SCTrack] {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/playlists/\(id)")
        components?.queryItems = [URLQueryItem(name: "client_id", value: clientID)]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        let detail: SCPlaylistDetail
        do {
            detail = try JSONDecoder().decode(SCPlaylistDetail.self, from: data)
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
        return try await resolvePlaylistStubs(detail.tracks ?? [], clientID: clientID)
    }

    private func resolvePlaylistStubs(_ stubs: [SCPlaylistTrackStub], clientID: String) async throws -> [SCTrack] {
        var tracksByID: [Int: SCTrack] = [:]
        var missingIDs: [Int] = []

        for stub in stubs {
            if let full = stub.asFullTrack() {
                tracksByID[stub.id] = full
            } else {
                missingIDs.append(stub.id)
            }
        }

        if !missingIDs.isEmpty {
            for start in stride(from: 0, to: missingIDs.count, by: 50) {
                let end = min(start + 50, missingIDs.count)
                let chunk = missingIDs[start..<end].map(String.init).joined(separator: ",")
                var comps = URLComponents(string: "https://api-v2.soundcloud.com/tracks")
                comps?.queryItems = [
                    URLQueryItem(name: "ids", value: chunk),
                    URLQueryItem(name: "client_id", value: clientID)
                ]
                if let batchURL = comps?.url,
                   let batchData = try? await performRequest(url: batchURL, method: "GET", body: nil, retryOnUnauthorized: true),
                   let fetched = try? JSONDecoder().decode([SCTrack].self, from: batchData) {
                    for track in fetched {
                        tracksByID[track.id] = track
                    }
                }
            }
        }

        return stubs.compactMap { tracksByID[$0.id] }
    }

    func fetchMixedSelections(limit: Int = 25) async throws -> [SCSelectionSection] {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/mixed-selections")
        components?.queryItems = [
            URLQueryItem(name: "variant_ids", value: ""),
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0"),
            URLQueryItem(name: "linked_partitioning", value: "1")
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        do {
            return try JSONDecoder().decode(SCMixedSelectionsResponse.self, from: data).collection
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func fetchStream(limit: Int = 25) async throws -> [SCTrack] {
        guard isLoggedIn() else { throw SoundCloudAPIError.notAuthenticated }
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/stream")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit))
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: false)
        do {
            return try JSONDecoder().decode(SCStreamResponse.self, from: data).collection.compactMap(\.track)
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func fetchPlayHistory(limit: Int = 15) async throws -> [SCTrack] {
        guard isLoggedIn() else { throw SoundCloudAPIError.notAuthenticated }
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/me/play-history/tracks")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit))
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: false)
        do {
            return try JSONDecoder().decode(SCPlayHistoryResponse.self, from: data).collection.compactMap(\.track)
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func fetchSuggestedArtists(query: String, limit: Int = 12) async throws -> [SCUser] {
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/search/users")
        components?.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: "0")
        ]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let data = try await performRequest(url: url, method: "GET", body: nil, retryOnUnauthorized: true)
        do {
            return try JSONDecoder().decode(SCUsersResponse.self, from: data).collection
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func setFollowing(userId: Int, following: Bool) async throws {
        guard isLoggedIn() else { throw SoundCloudAPIError.notAuthenticated }
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/me/followings/\(userId)")
        components?.queryItems = [URLQueryItem(name: "client_id", value: clientID)]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        _ = try await performRequest(
            url: url,
            method: following ? "PUT" : "DELETE",
            body: nil,
            retryOnUnauthorized: false
        )
    }

    func updateAvatar(jpegData: Data) async throws -> SCUser {
        guard isLoggedIn() else { throw SoundCloudAPIError.notAuthenticated }
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/me")
        components?.queryItems = [URLQueryItem(name: "client_id", value: clientID)]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let base64 = jpegData.base64EncodedString()
        let payload: [String: Any] = [
            "user": [
                "avatar_data": "data:image/jpeg;base64,\(base64)"
            ]
        ]
        let jsonData = try JSONSerialization.data(withJSONObject: payload)
        let data = try await performRequest(url: url, method: "PUT", body: jsonData, retryOnUnauthorized: false)
        do {
            return try JSONDecoder().decode(SCUser.self, from: data)
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func uploadTrack(
        title: String,
        genre: String,
        description: String,
        isPublic: Bool,
        audioFileURL: URL,
        artworkJPEGData: Data?
    ) async throws -> SCTrack {
        guard let oauthToken, !oauthToken.isEmpty else {
            throw SoundCloudAPIError.notAuthenticated
        }
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api.soundcloud.com/tracks")
        components?.queryItems = [URLQueryItem(name: "client_id", value: clientID)]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        let audioData = try Data(contentsOf: audioFileURL)
        let boundary = "Boundary-\(UUID().uuidString)"
        var body = Data()

        func appendField(_ name: String, _ value: String) {
            body.append(Data("--\(boundary)\r\n".utf8))
            body.append(Data("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n".utf8))
            body.append(Data("\(value)\r\n".utf8))
        }

        appendField("track[title]", title)
        appendField("track[sharing]", isPublic ? "public" : "private")
        if !genre.isEmpty {
            appendField("track[genre]", genre)
        }
        if !description.isEmpty {
            appendField("track[description]", description)
        }

        let filename = audioFileURL.lastPathComponent
        body.append(Data("--\(boundary)\r\n".utf8))
        body.append(Data("Content-Disposition: form-data; name=\"track[asset_data]\"; filename=\"\(filename)\"\r\n".utf8))
        body.append(Data("Content-Type: application/octet-stream\r\n\r\n".utf8))
        body.append(audioData)
        body.append(Data("\r\n".utf8))

        if let artworkJPEGData {
            body.append(Data("--\(boundary)\r\n".utf8))
            body.append(Data("Content-Disposition: form-data; name=\"track[artwork_data]\"; filename=\"cover.jpg\"\r\n".utf8))
            body.append(Data("Content-Type: image/jpeg\r\n\r\n".utf8))
            body.append(artworkJPEGData)
            body.append(Data("\r\n".utf8))
        }

        body.append(Data("--\(boundary)--\r\n".utf8))

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = body
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.setValue("OAuth \(oauthToken)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw SoundCloudAPIError.httpError(-1)
        }
        guard (200...299).contains(http.statusCode) else {
            let serverMsg = String(data: data, encoding: .utf8) ?? ""
            throw SoundCloudAPIError.decodingError("HTTP \(http.statusCode) \(serverMsg)")
        }

        do {
            return try JSONDecoder().decode(SCTrack.self, from: data)
        } catch {
            throw SoundCloudAPIError.decodingError(error.localizedDescription)
        }
    }

    func setTrackLiked(userId: Int, trackId: Int, liked: Bool) async throws {
        guard isLoggedIn() else { throw SoundCloudAPIError.notAuthenticated }
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/users/\(userId)/track_likes/\(trackId)")
        components?.queryItems = [URLQueryItem(name: "client_id", value: clientID)]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        _ = try await performRequest(
            url: url,
            method: liked ? "PUT" : "DELETE",
            body: nil,
            retryOnUnauthorized: false
        )
    }

    func setPlaylistLiked(userId: Int, playlistId: String, liked: Bool) async throws {
        guard isLoggedIn() else { throw SoundCloudAPIError.notAuthenticated }
        let clientID = try await ensureClientID()
        let encoded = playlistId.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? playlistId
        var components = URLComponents(string: "https://api-v2.soundcloud.com/users/\(userId)/playlist_likes/\(encoded)")
        components?.queryItems = [URLQueryItem(name: "client_id", value: clientID)]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        _ = try await performRequest(
            url: url,
            method: liked ? "PUT" : "DELETE",
            body: nil,
            retryOnUnauthorized: false
        )
    }

    func fetchLikedPlaylistIDs(userId: Int) async -> Set<String> {
        guard let playlists = try? await fetchMyPlaylists(userId: userId, limit: 100) else {
            return []
        }
        return Set(playlists.map { String($0.id) })
    }

    func setTrackReposted(trackId: Int, reposted: Bool) async throws {
        guard isLoggedIn() else { throw SoundCloudAPIError.notAuthenticated }
        let clientID = try await ensureClientID()
        var components = URLComponents(string: "https://api-v2.soundcloud.com/me/track_reposts/\(trackId)")
        components?.queryItems = [URLQueryItem(name: "client_id", value: clientID)]
        guard let url = components?.url else { throw SoundCloudAPIError.invalidURL }

        _ = try await performRequest(
            url: url,
            method: reposted ? "PUT" : "DELETE",
            body: nil,
            retryOnUnauthorized: false
        )
    }

    // MARK: - Private

    private func performRequest(
        url: URL,
        method: String,
        body: Data?,
        retryOnUnauthorized: Bool
    ) async throws -> Data {
        var targetURL = url
        if url.host == "api-v2.soundcloud.com",
           var comps = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            var items = comps.queryItems ?? []
            if !items.contains(where: { $0.name == "app_version" }) {
                items.append(URLQueryItem(name: "app_version", value: appVersion ?? "1764855642"))
            }
            if !items.contains(where: { $0.name == "app_locale" }) {
                items.append(URLQueryItem(name: "app_locale", value: "en"))
            }
            comps.queryItems = items
            if let enriched = comps.url {
                targetURL = enriched
            }
        }

        var request = URLRequest(url: targetURL)
        request.httpMethod = method
        request.setValue("https://soundcloud.com", forHTTPHeaderField: "Origin")
        request.setValue("https://soundcloud.com/", forHTTPHeaderField: "Referer")
        if let datadome = HTTPCookieStorage.shared.cookies(for: URL(string: "https://soundcloud.com")!)?
            .first(where: { $0.name == "datadome" })?.value {
            request.setValue(datadome, forHTTPHeaderField: "x-datadome-clientid")
        }
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if let oauthToken, !oauthToken.isEmpty {
            request.setValue("OAuth \(oauthToken)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw SoundCloudAPIError.httpError(-1)
        }

        if (http.statusCode == 401 || http.statusCode == 403), retryOnUnauthorized, customClientID == nil {
            let newID = try await refreshClientID()
            if var comps = URLComponents(url: url, resolvingAgainstBaseURL: false) {
                var items = (comps.queryItems ?? []).filter { $0.name != "client_id" }
                items.append(URLQueryItem(name: "client_id", value: newID))
                comps.queryItems = items
                if let retriedURL = comps.url {
                    return try await performRequest(url: retriedURL, method: method, body: body, retryOnUnauthorized: false)
                }
            }
        }

        guard (200...299).contains(http.statusCode) else {
            throw SoundCloudAPIError.httpError(http.statusCode)
        }
        return data
    }

    private func fetchClientIDFromWeb() async throws -> String {
        guard let homeURL = URL(string: "https://soundcloud.com") else {
            throw SoundCloudAPIError.invalidURL
        }

        let (homeData, _) = try await session.data(from: homeURL)
        guard let html = String(data: homeData, encoding: .utf8) else {
            throw SoundCloudAPIError.clientIDNotFound
        }

        let nsHTML = html as NSString
        if let versionRegex = try? NSRegularExpression(pattern: #"window\.__sc_version\s*=\s*"(\d+)""#),
           let verMatch = versionRegex.firstMatch(in: html, range: NSRange(location: 0, length: nsHTML.length)),
           verMatch.numberOfRanges > 1 {
            self.appVersion = nsHTML.substring(with: verMatch.range(at: 1))
        }

        let scriptRegex = try NSRegularExpression(pattern: #"https://a-v2\.sndcdn\.com/assets/[^\s"']+\.js"#)
        let matches = scriptRegex.matches(in: html, range: NSRange(location: 0, length: nsHTML.length))
        let scriptURLs = matches.compactMap { URL(string: nsHTML.substring(with: $0.range)) }

        let clientIDRegex = try NSRegularExpression(pattern: #"client_id\s*:\s*"([a-zA-Z0-9]{20,40})""#)

        for scriptURL in scriptURLs.reversed() {
            guard let (jsData, _) = try? await session.data(from: scriptURL),
                  let jsText = String(data: jsData, encoding: .utf8) else {
                continue
            }
            let nsJS = jsText as NSString
            if let match = clientIDRegex.firstMatch(in: jsText, range: NSRange(location: 0, length: nsJS.length)),
               match.numberOfRanges > 1 {
                return nsJS.substring(with: match.range(at: 1))
            }
        }

        throw SoundCloudAPIError.clientIDNotFound
    }
}
