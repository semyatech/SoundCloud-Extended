import AppKit
import AVFoundation
import Foundation
import MediaPlayer
import Observation

enum RepeatMode: CaseIterable {
    case off
    case all
    case one
}

@MainActor
@Observable
final class AudioPlayer {
    static let shared = AudioPlayer()

    private(set) var currentTrack: SCTrack?
    private(set) var queue: [SCTrack] = []
    private(set) var recentlyPlayed: [SCTrack] = []
    private(set) var currentIndex: Int = 0
    private(set) var isPlaying: Bool = false
    private(set) var isLoadingTrack: Bool = false
    private(set) var currentTime: TimeInterval = 0
    private(set) var duration: TimeInterval = 0
    private(set) var errorMessage: String?
    private(set) var isShuffleEnabled: Bool = false
    private(set) var repeatMode: RepeatMode = .off
    private(set) var isUsingAudioEngineEQ: Bool = false

    var volume: Float = 0.8 {
        didSet {
            player.volume = volume
            audioEngine.mainMixerNode.outputVolume = volume
        }
    }

    private var originalQueue: [SCTrack] = []
    private let player = AVPlayer()
    private let audioEngine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let eqNode = AVAudioUnitEQ(numberOfBands: 5)
    private var currentAudioFile: AVAudioFile?
    private var useAudioEngine = false
    private var seekOffsetSeconds: TimeInterval = 0
    private var engineScheduleGeneration: Int = 0
    private var engineProgressTimer: Timer?
    private var timeObserverToken: Any?
    private var endObserverToken: NSObjectProtocol?
    private var failedObserverToken: NSObjectProtocol?
    private var artworkTask: Task<Void, Never>?
    private var playTask: Task<Void, Never>?
    private var nowPlayingTick = 0

    private var rateObservation: NSKeyValueObservation?

    init() {
        player.volume = volume
        player.automaticallyWaitsToMinimizeStalling = true
        setupAudioEngine()
        setupTimeObserver()
        setupRemoteCommands()
        rateObservation = player.observe(\.timeControlStatus, options: [.new]) { [weak self] player, _ in
            let status = player.timeControlStatus
            Task { @MainActor in
                guard let self, self.currentTrack != nil, !self.isLoadingTrack else { return }
                switch status {
                case .playing:
                    if !self.isPlaying { self.isPlaying = true }
                case .paused:
                    if self.isPlaying { self.isPlaying = false }
                default:
                    break
                }
                self.updateNowPlayingPlaybackState()
            }
        }
    }

    func play(track: SCTrack, in list: [SCTrack]? = nil) {
        if let list {
            originalQueue = list
            if isShuffleEnabled {
                var rest = list.filter { $0.id != track.id }
                rest.shuffle()
                queue = [track] + rest
                currentIndex = 0
            } else {
                queue = list
                currentIndex = list.firstIndex(of: track) ?? 0
            }
        } else if let existingIndex = queue.firstIndex(of: track) {
            currentIndex = existingIndex
        } else {
            originalQueue = [track]
            queue = [track]
            currentIndex = 0
        }

        startPlaying(track)
    }

    /// Starts a radio station based on a track: the seed track first, then related tracks.
    func startRadio(from track: SCTrack) async {
        do {
            let related = try await SoundCloudAPI.shared.fetchRelatedTracks(for: track)
            let rest = related.filter { $0.id != track.id }
            guard !rest.isEmpty else {
                errorMessage = "Не удалось найти похожие треки для радио."
                return
            }
            if isShuffleEnabled { isShuffleEnabled = false }
            play(track: track, in: [track] + rest)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func toggleShuffle() {
        isShuffleEnabled.toggle()
        guard !queue.isEmpty else { return }

        if isShuffleEnabled {
            originalQueue = queue
            if let current = currentTrack {
                var rest = queue.filter { $0.id != current.id }
                rest.shuffle()
                queue = [current] + rest
                currentIndex = 0
            } else {
                queue.shuffle()
                currentIndex = 0
            }
        } else {
            if !originalQueue.isEmpty {
                queue = originalQueue
            }
            if let current = currentTrack, let idx = queue.firstIndex(of: current) {
                currentIndex = idx
            } else {
                currentIndex = 0
            }
        }
    }

    func cycleRepeatMode() {
        switch repeatMode {
        case .off: repeatMode = .all
        case .all: repeatMode = .one
        case .one: repeatMode = .off
        }
    }

    func togglePlayPause() {
        guard currentTrack != nil else { return }
        if isPlaying {
            pause()
        } else {
            resume()
        }
    }

    func pause() {
        if useAudioEngine {
            playerNode.pause()
        } else {
            player.pause()
        }
        isPlaying = false
        updateNowPlayingPlaybackState()
    }

    func resume() {
        if useAudioEngine {
            if !audioEngine.isRunning {
                try? audioEngine.start()
            }
            playerNode.play()
        } else {
            player.play()
        }
        isPlaying = true
        updateNowPlayingPlaybackState()
    }

    func playNext() {
        guard !queue.isEmpty else { return }
        let nextIndex = currentIndex + 1
        if nextIndex < queue.count {
            currentIndex = nextIndex
            startPlaying(queue[currentIndex])
        } else if repeatMode == .all {
            currentIndex = 0
            startPlaying(queue[0])
        } else {
            pause()
            seek(to: 0)
        }
    }

    func playPrevious() {
        guard !queue.isEmpty else { return }
        if currentTime > 3.0 {
            seek(to: 0)
            return
        }
        let prevIndex = max(0, currentIndex - 1)
        currentIndex = prevIndex
        startPlaying(queue[currentIndex])
    }

    func seek(to seconds: TimeInterval) {
        let clamped = max(0, min(seconds, duration > 0 ? duration : seconds))
        if useAudioEngine, let file = currentAudioFile {
            let wasPlaying = isPlaying
            let sampleRate = file.processingFormat.sampleRate
            let startFrame = AVAudioFramePosition(clamped * sampleRate)
            let remainingFrames = max(AVAudioFrameCount(0), AVAudioFrameCount(max(0, file.length - startFrame)))

            engineScheduleGeneration += 1
            let gen = engineScheduleGeneration
            playerNode.stop()
            seekOffsetSeconds = clamped
            currentTime = clamped

            if remainingFrames > 0 {
                playerNode.scheduleSegment(
                    file,
                    startingFrame: startFrame,
                    frameCount: remainingFrames,
                    at: nil,
                    completionCallbackType: .dataPlayedBack
                ) { [weak self] _ in
                    Task { @MainActor in
                        guard let self, self.engineScheduleGeneration == gen else { return }
                        self.handleEngineTrackEnded()
                    }
                }
                if wasPlaying {
                    if !audioEngine.isRunning {
                        try? audioEngine.start()
                    }
                    playerNode.play()
                }
            } else {
                handleEngineTrackEnded()
            }
            updateNowPlayingPlaybackState()
            return
        }

        let cmTime = CMTime(seconds: clamped, preferredTimescale: 600)
        player.seek(to: cmTime) { [weak self] _ in
            Task { @MainActor in
                self?.currentTime = clamped
                self?.updateNowPlayingPlaybackState()
            }
        }
    }

    var canGoNext: Bool {
        currentIndex + 1 < queue.count || (repeatMode == .all && !queue.isEmpty)
    }

    var canGoPrevious: Bool {
        currentIndex > 0 || currentTime > 3.0
    }

    // MARK: - Private

    private func startPlaying(_ track: SCTrack) {
        playTask?.cancel()
        artworkTask?.cancel()
        engineScheduleGeneration += 1
        playerNode.stop()
        player.pause()
        player.replaceCurrentItem(with: nil)
        currentAudioFile = nil
        seekOffsetSeconds = 0

        currentTrack = track
        recentlyPlayed.removeAll { $0.id == track.id }
        recentlyPlayed.insert(track, at: 0)
        if recentlyPlayed.count > 20 {
            recentlyPlayed.removeLast(recentlyPlayed.count - 20)
        }
        errorMessage = nil
        isLoadingTrack = true
        currentTime = 0
        duration = track.durationSeconds

        updateNowPlayingMetadata(for: track, artworkData: nil)
        loadArtwork(for: track)

        playTask = Task { [weak self] in
            guard let self else { return }
            do {
                if let cachedFileURL = try? await SoundCloudAPI.shared.cachePlayableAudioFile(for: track),
                   !Task.isCancelled,
                   let audioFile = try? AVAudioFile(forReading: cachedFileURL),
                   audioFile.length > 0 {
                    self.startAudioEnginePlayback(with: audioFile)
                    return
                }
                if Task.isCancelled { return }

                self.useAudioEngine = false
                self.isUsingAudioEngineEQ = false
                let streamURL = try await SoundCloudAPI.shared.resolveStreamURL(for: track)
                if Task.isCancelled { return }

                let item = AVPlayerItem(url: streamURL)
                self.observeEndOfItem(item)
                self.player.replaceCurrentItem(with: item)
                self.player.play()
                self.isPlaying = true
                self.isLoadingTrack = false
                self.updateNowPlayingPlaybackState()
            } catch {
                if Task.isCancelled { return }
                self.isLoadingTrack = false
                self.isPlaying = false
                self.errorMessage = error.localizedDescription
                self.updateNowPlayingPlaybackState()
            }
        }
    }

    private func setupAudioEngine() {
        audioEngine.attach(playerNode)
        audioEngine.attach(eqNode)
        audioEngine.connect(playerNode, to: eqNode, format: nil)
        audioEngine.connect(eqNode, to: audioEngine.mainMixerNode, format: nil)
        audioEngine.mainMixerNode.outputVolume = volume
        EqualizerManager.shared.registerAndApply(to: eqNode)
    }

    private func startAudioEnginePlayback(with audioFile: AVAudioFile) {
        useAudioEngine = true
        isUsingAudioEngineEQ = true
        currentAudioFile = audioFile
        seekOffsetSeconds = 0
        let sampleRate = audioFile.processingFormat.sampleRate
        if sampleRate > 0 {
            duration = Double(audioFile.length) / sampleRate
        }

        playerNode.stop()
        audioEngine.disconnectNodeOutput(playerNode)
        audioEngine.connect(playerNode, to: eqNode, format: audioFile.processingFormat)
        audioEngine.mainMixerNode.outputVolume = volume

        if !audioEngine.isRunning {
            audioEngine.prepare()
            do {
                try audioEngine.start()
            } catch {
                errorMessage = error.localizedDescription
                isLoadingTrack = false
                isPlaying = false
                isUsingAudioEngineEQ = false
                return
            }
        }

        EqualizerManager.shared.registerAndApply(to: eqNode)

        engineScheduleGeneration += 1
        let gen = engineScheduleGeneration
        playerNode.stop()
        playerNode.scheduleFile(audioFile, at: nil, completionCallbackType: .dataPlayedBack) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.engineScheduleGeneration == gen else { return }
                self.handleEngineTrackEnded()
            }
        }
        playerNode.play()
        isPlaying = true
        isLoadingTrack = false
        updateNowPlayingPlaybackState()
        startEngineProgressTimer()
    }

    private func startEngineProgressTimer() {
        engineProgressTimer?.invalidate()
        engineProgressTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.useAudioEngine, self.isPlaying,
                      let file = self.currentAudioFile,
                      let nodeTime = self.playerNode.lastRenderTime,
                      let playerTime = self.playerNode.playerTime(forNodeTime: nodeTime) else {
                    return
                }
                let elapsed = Double(playerTime.sampleTime) / file.processingFormat.sampleRate
                let pos = max(0, self.seekOffsetSeconds + elapsed)
                self.currentTime = min(pos, self.duration > 0 ? self.duration : pos)
                self.nowPlayingTick += 1
                if self.nowPlayingTick % 20 == 0 {
                    self.updateNowPlayingPlaybackState()
                }
            }
        }
    }

    private func handleEngineTrackEnded() {
        if repeatMode == .one {
            seek(to: 0)
            resume()
        } else {
            playNext()
        }
    }

    private func setupTimeObserver() {
        let interval = CMTime(seconds: 0.25, preferredTimescale: 600)
        timeObserverToken = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            Task { @MainActor in
                guard let self else { return }
                let seconds = CMTimeGetSeconds(time)
                if seconds.isFinite {
                    self.currentTime = seconds
                    self.nowPlayingTick += 1
                    if self.nowPlayingTick % 20 == 0, self.isPlaying {
                        self.updateNowPlayingPlaybackState()
                    }
                }
                if let itemDuration = self.player.currentItem?.duration {
                    let durSeconds = CMTimeGetSeconds(itemDuration)
                    if durSeconds.isFinite && durSeconds > 0 {
                        let changed = abs(self.duration - durSeconds) > 0.5
                        self.duration = durSeconds
                        if changed {
                            self.updateNowPlayingPlaybackState()
                        }
                    }
                }
            }
        }
    }

    private func observeEndOfItem(_ item: AVPlayerItem) {
        if let endObserverToken {
            NotificationCenter.default.removeObserver(endObserverToken)
        }
        if let failedObserverToken {
            NotificationCenter.default.removeObserver(failedObserverToken)
        }
        endObserverToken = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.repeatMode == .one {
                    self.player.seek(to: .zero) { [weak self] _ in
                        Task { @MainActor in
                            self?.currentTime = 0
                            self?.resume()
                        }
                    }
                } else {
                    self.playNext()
                }
            }
        }
        failedObserverToken = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemFailedToPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] note in
            let errText = (note.userInfo?[AVPlayerItemFailedToPlayToEndTimeErrorKey] as? Error)?.localizedDescription
            Task { @MainActor in
                guard let self else { return }
                self.isPlaying = false
                self.isLoadingTrack = false
                self.errorMessage = errText ?? "Не удалось воспроизвести аудиопоток."
            }
        }
    }

    private func setupRemoteCommands() {
        Self.registerRemoteCommands(player: self)
    }

    nonisolated private static func registerRemoteCommands(player: AudioPlayer) {
        let commandCenter = MPRemoteCommandCenter.shared()

        commandCenter.playCommand.isEnabled = true
        commandCenter.playCommand.addTarget { _ in
            Task { @MainActor in player.resume() }
            return .success
        }

        commandCenter.pauseCommand.isEnabled = true
        commandCenter.pauseCommand.addTarget { _ in
            Task { @MainActor in player.pause() }
            return .success
        }

        commandCenter.togglePlayPauseCommand.isEnabled = true
        commandCenter.togglePlayPauseCommand.addTarget { _ in
            Task { @MainActor in player.togglePlayPause() }
            return .success
        }

        commandCenter.nextTrackCommand.isEnabled = true
        commandCenter.nextTrackCommand.addTarget { _ in
            Task { @MainActor in player.playNext() }
            return .success
        }

        commandCenter.previousTrackCommand.isEnabled = true
        commandCenter.previousTrackCommand.addTarget { _ in
            Task { @MainActor in player.playPrevious() }
            return .success
        }

        commandCenter.stopCommand.isEnabled = false
        commandCenter.skipForwardCommand.isEnabled = false
        commandCenter.skipBackwardCommand.isEnabled = false
        commandCenter.seekForwardCommand.isEnabled = false
        commandCenter.seekBackwardCommand.isEnabled = false

        commandCenter.changePlaybackPositionCommand.isEnabled = true
        commandCenter.changePlaybackPositionCommand.addTarget { event in
            guard let positionEvent = event as? MPChangePlaybackPositionCommandEvent else {
                return .commandFailed
            }
            let targetTime = positionEvent.positionTime
            Task { @MainActor in player.seek(to: targetTime) }
            return .success
        }
    }

    nonisolated private static func makeMediaArtwork(data: Data, size: CGSize) -> MPMediaItemArtwork {
        MPMediaItemArtwork(boundsSize: size) { _ in
            NSImage(data: data) ?? NSImage()
        }
    }

    private func updateNowPlayingMetadata(for track: SCTrack, artworkData: Data?) {
        var info: [String: Any] = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [:]
        info[MPMediaItemPropertyTitle] = track.title
        info[MPMediaItemPropertyArtist] = track.user.username
        info[MPMediaItemPropertyAlbumTitle] = "SoundCloud"
        info[MPMediaItemPropertyPlaybackDuration] = duration > 0 ? duration : track.durationSeconds
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = currentTime
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        info[MPNowPlayingInfoPropertyDefaultPlaybackRate] = 1.0
        info[MPNowPlayingInfoPropertyMediaType] = MPNowPlayingInfoMediaType.audio.rawValue
        info[MPMediaItemPropertyMediaType] = MPMediaType.music.rawValue
        info[MPNowPlayingInfoPropertyIsLiveStream] = false
        info[MPNowPlayingInfoPropertyPlaybackQueueIndex] = currentIndex
        info[MPNowPlayingInfoPropertyPlaybackQueueCount] = max(queue.count, 1)

        if let artworkData, let image = NSImage(data: artworkData) {
            info[MPMediaItemPropertyArtwork] = Self.makeMediaArtwork(data: artworkData, size: image.size)
        }

        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = isLoadingTrack ? .interrupted : (isPlaying ? .playing : .paused)
        refreshRemoteCommandAvailability()
    }

    private func updateNowPlayingPlaybackState() {
        var info = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [:]
        info[MPMediaItemPropertyPlaybackDuration] = duration
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = currentTime
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = isLoadingTrack ? .interrupted : (isPlaying ? .playing : .paused)
        refreshRemoteCommandAvailability()
    }

    /// Keeps next/previous buttons on the lock screen / Control Center in sync with the queue.
    private func refreshRemoteCommandAvailability() {
        let center = MPRemoteCommandCenter.shared()
        center.nextTrackCommand.isEnabled = canGoNext
        center.previousTrackCommand.isEnabled = canGoPrevious || !queue.isEmpty
        center.playCommand.isEnabled = currentTrack != nil
        center.pauseCommand.isEnabled = currentTrack != nil
        center.togglePlayPauseCommand.isEnabled = currentTrack != nil
        center.changePlaybackPositionCommand.isEnabled = currentTrack != nil
    }

    private func loadArtwork(for track: SCTrack) {
        guard let url = track.highResArtworkURL else { return }
        artworkTask = Task { [weak self] in
            guard let (data, _) = try? await URLSession.shared.data(from: url),
                  !Task.isCancelled else { return }
            await MainActor.run {
                guard let self, self.currentTrack?.id == track.id else { return }
                self.updateNowPlayingMetadata(for: track, artworkData: data)
            }
        }
    }
}
