import SwiftUI

struct TrackCommentsView: View {
    let track: SCTrack
    @Bindable var player: AudioPlayer
    var language: AppLanguage = .ru
    let isLoggedIn: Bool
    var onSelectArtist: ((Int) -> Void)? = nil
    var onBack: (() -> Void)? = nil

    @State private var comments: [SCComment] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var newCommentText = ""
    @State private var isPosting = false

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

                trackHeader

                composerSection

                VStack(alignment: .leading, spacing: 12) {
                    Text("\(L("Комментарии", lang: language)) (\(comments.count))")
                        .font(.title3.bold())

                    if isLoading {
                        ProgressView(L("Загрузка комментариев...", lang: language))
                            .frame(maxWidth: .infinity, minHeight: 140)
                    } else if let errorMessage {
                        VStack(spacing: 8) {
                            Text(errorMessage)
                                .foregroundStyle(.secondary)
                            Button(L("Повторить", lang: language)) {
                                Task { await loadComments() }
                            }
                            .buttonStyle(.bordered)
                        }
                        .frame(maxWidth: .infinity, minHeight: 120)
                    } else if comments.isEmpty {
                        Text(L("Комментариев пока нет.", lang: language))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 20)
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(comments) { comment in
                                commentRow(comment)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 52)
            .padding(.bottom, 110)
        }
        .task(id: track.id) {
            await loadComments()
        }
    }

    private var trackHeader: some View {
        HStack(spacing: 16) {
            AsyncImage(url: track.highResArtworkURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                default:
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.secondary.opacity(0.2))
                        .overlay {
                            Image(systemName: "music.note")
                                .font(.title)
                                .foregroundStyle(.secondary)
                        }
                }
            }
            .frame(width: 84, height: 84)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .shadow(color: .black.opacity(0.22), radius: 8, y: 4)

            VStack(alignment: .leading, spacing: 6) {
                Text(track.title)
                    .font(.title2.bold())
                    .lineLimit(2)

                Button {
                    onSelectArtist?(track.user.id)
                } label: {
                    Text(track.user.username)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)

                Button {
                    if player.currentTrack?.id == track.id {
                        player.togglePlayPause()
                    } else {
                        player.play(track: track)
                    }
                } label: {
                    Label(
                        (player.currentTrack?.id == track.id && player.isPlaying) ? L("Пауза", lang: language) : L("Слушать", lang: language),
                        systemImage: (player.currentTrack?.id == track.id && player.isPlaying) ? "pause.fill" : "play.fill"
                    )
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .adaptiveGlass(in: Capsule(), interactive: true)
            }

            Spacer()
        }
    }

    @ViewBuilder
    private var composerSection: some View {
        if isLoggedIn {
            HStack(spacing: 10) {
                TextField(L("Написать комментарий...", lang: language), text: $newCommentText)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit {
                        Task { await submitComment() }
                    }

                Button(L("Отправить", lang: language)) {
                    Task { await submitComment() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(newCommentText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isPosting)
            }
            .padding(12)
            .adaptiveGlass(in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        } else {
            Text(L("Войдите в аккаунт SoundCloud, чтобы оставлять комментарии.", lang: language))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func commentRow(_ comment: SCComment) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                onSelectArtist?(comment.user.id)
            } label: {
                AsyncImage(url: URL(string: comment.user.avatarURL ?? "")) { phase in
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
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                    }
                }
                .frame(width: 34, height: 34)
                .clipShape(Circle())
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Button {
                        onSelectArtist?(comment.user.id)
                    } label: {
                        Text(comment.user.username)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.accentColor)
                    }
                    .buttonStyle(.plain)

                    if let ts = comment.timestampSeconds {
                        Button {
                            if player.currentTrack?.id != track.id {
                                player.play(track: track)
                            }
                            player.seek(to: ts)
                        } label: {
                            Text(formatTimestamp(ts))
                                .font(.caption2.monospacedDigit())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.secondary.opacity(0.18), in: .capsule)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text(comment.body)
                    .font(.body)
                    .textSelection(.enabled)
            }

            Spacer()
        }
        .padding(12)
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func loadComments() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            comments = try await SoundCloudAPI.shared.fetchComments(trackId: track.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func submitComment() async {
        let text = newCommentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        isPosting = true
        defer { isPosting = false }

        let tsMs = (player.currentTrack?.id == track.id) ? Int(player.currentTime * 1000) : 0
        do {
            let posted = try await SoundCloudAPI.shared.postComment(trackId: track.id, body: text, timestampMs: tsMs)
            comments.insert(posted, at: 0)
            newCommentText = ""
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func formatTimestamp(_ seconds: TimeInterval) -> String {
        let total = Int(max(0, seconds))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
