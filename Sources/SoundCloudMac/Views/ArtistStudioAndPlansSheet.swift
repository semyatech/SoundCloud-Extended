import AppKit
import SwiftUI
import WebKit

struct ArtistStudioSheet: View {
    let user: SCUser
    let tracks: [SCTrack]
    let language: AppLanguage
    let onUploadTrack: () -> Void
    let onOpenSubscriptions: () -> Void

    @Environment(\.dismiss) private var dismiss

    private var totalPlays: Int {
        tracks.reduce(0) { $0 + ($1.playbackCount ?? 0) }
    }

    private var totalLikes: Int {
        tracks.reduce(0) { $0 + ($1.likesCount ?? 0) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Artist Studio")
                        .font(.title2.bold())
                    Text(L("Инструменты и статистика для \(user.username)", "Creator tools & stats for \(user.username)", lang: language))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button(L("Закрыть", "Close", lang: language)) {
                    dismiss()
                }
                .buttonStyle(.bordered)
            }
            .padding()
            .background(.bar)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    // Stats overview
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 12)], spacing: 12) {
                        statCard(title: L("Прослушивания", "Plays", lang: language), value: "\(totalPlays)", icon: "play.fill")
                        statCard(title: L("Лайки", "Likes", lang: language), value: "\(totalLikes)", icon: "heart.fill")
                        statCard(title: L("Подписчики", "Followers", lang: language), value: "\(user.followersCount ?? 0)", icon: "person.2.fill")
                        statCard(title: L("Треки", "Tracks", lang: language), value: "\(user.trackCount ?? tracks.count)", icon: "waveform")
                    }

                    // Artist tools grid (matching SoundCloud Artist Studio)
                    VStack(alignment: .leading, spacing: 12) {
                        Text(L("Инструменты артиста", "Artist Tools", lang: language))
                            .font(.headline)

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                            toolCard(
                                title: "Amplify",
                                subtitle: L("Продвигайте треки в рекомендациях", "Promote tracks to new listeners", lang: language),
                                icon: "bolt.fill",
                                url: "https://artists.soundcloud.com/amplify"
                            )
                            toolCard(
                                title: "Replace",
                                subtitle: L("Замените аудиофайл без потери статистики", "Swap audio file without losing stats", lang: language),
                                icon: "arrow.triangle.2.circlepath",
                                url: "https://artists.soundcloud.com/"
                            )
                            toolCard(
                                title: "Distribute",
                                subtitle: L("Релиз на Spotify, Apple Music и TikTok", "Release on Spotify, Apple Music & TikTok", lang: language),
                                icon: "globe",
                                url: "https://artists.soundcloud.com/distribute"
                            )
                            toolCard(
                                title: "Master",
                                subtitle: L("Автоматический мастеринг трека", "Instant Dolby-powered mastering", lang: language),
                                icon: "slider.vertical.3",
                                url: "https://artists.soundcloud.com/mastering"
                            )
                        }
                    }

                    // Actions
                    HStack(spacing: 12) {
                        Button {
                            dismiss()
                            onUploadTrack()
                        } label: {
                            Label(L("Загрузить трек", "Upload Track", lang: language), systemImage: "arrow.up.circle.fill")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                        .adaptiveGlass(in: Capsule(), tint: .accentColor.opacity(0.3), interactive: true)

                        Button {
                            dismiss()
                            onOpenSubscriptions()
                        } label: {
                            Label(L("Подписки и Artist Pro", "Subscriptions & Artist Pro", lang: language), systemImage: "crown.fill")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                        .adaptiveGlass(in: Capsule(), tint: .orange.opacity(0.3), interactive: true)
                    }
                }
                .padding(20)
            }
        }
        .frame(width: 620, height: 520)
    }

    private func statCard(title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title2.bold().monospacedDigit())
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .adaptiveGlass(in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func toolCard(title: String, subtitle: String, icon: String, url: String) -> some View {
        Button {
            if let link = URL(string: url) {
                NSWorkspace.shared.open(link)
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(.primary)
                    .frame(width: 36, height: 36)
                    .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Spacer()
            }
            .padding(12)
            .adaptiveGlass(in: RoundedRectangle(cornerRadius: 14, style: .continuous), interactive: true)
        }
        .buttonStyle(.plain)
    }
}

struct SubscriptionsSheet: View {
    let language: AppLanguage
    @Environment(\.dismiss) private var dismiss
    @State private var checkoutURL: URL?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Подписки SoundCloud", "SoundCloud Subscriptions", lang: language))
                        .font(.title2.bold())
                    Text(L("Оформление происходит через официальную страницу SoundCloud", "Checkout opens the official SoundCloud billing page", lang: language))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button(L("Закрыть", "Close", lang: language)) {
                    dismiss()
                }
                .buttonStyle(.bordered)
            }
            .padding()
            .background(.bar)

            Divider()

            HStack(spacing: 16) {
                planCard(
                    title: "SoundCloud Go+",
                    badge: L("Для слушателей", "For Listeners", lang: language),
                    price: "$10.99 / мес",
                    accent: .blue,
                    features: [
                        L("Полный каталог без превью-ограничений", "Full catalog access, no previews", lang: language),
                        L("Никакой рекламы", "Ad-free listening", lang: language),
                        L("Офлайн-сохранение и высокое качество", "Offline listening & high-quality audio", lang: language)
                    ],
                    checkoutLink: "https://checkout.soundcloud.com/go"
                )

                planCard(
                    title: "Artist Pro",
                    badge: L("Для артистов", "For Creators", lang: language),
                    price: "$8.25 / мес",
                    accent: .orange,
                    features: [
                        L("Безлимитная загрузка треков", "Unlimited track uploads", lang: language),
                        L("Дистрибуция на Spotify, Apple Music и др.", "Distribution to Spotify, Apple Music & more", lang: language),
                        L("Мастеринг, замена аудио и аналитика", "Mastering, Replace file & advanced stats", lang: language)
                    ],
                    checkoutLink: "https://checkout.soundcloud.com/pro"
                )
            }
            .padding(20)
        }
        .frame(width: 680, height: 420)
        .sheet(item: $checkoutURL) { url in
            CheckoutWebSheet(url: url, language: language)
        }
    }

    private func planCard(
        title: String,
        badge: String,
        price: String,
        accent: Color,
        features: [String],
        checkoutLink: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(badge)
                .font(.caption.weight(.semibold))
                .foregroundStyle(accent)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(accent.opacity(0.15), in: .capsule)

            Text(title)
                .font(.title2.bold())

            Text(price)
                .font(.headline)
                .foregroundStyle(.secondary)

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                ForEach(features, id: \.self) { feat in
                    Label(feat, systemImage: "checkmark.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                }
            }

            Spacer()

            Button {
                if let url = URL(string: checkoutLink) {
                    checkoutURL = url
                }
            } label: {
                Text(L("Оформить подписку", "Subscribe", lang: language))
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.plain)
            .adaptiveGlass(in: Capsule(), tint: accent.opacity(0.32), interactive: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .adaptiveGlass(in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

extension URL: @retroactive Identifiable {
    public var id: String { absoluteString }
}

struct CheckoutWebSheet: View {
    let url: URL
    let language: AppLanguage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(L("Оформление подписки", "Subscription Checkout", lang: language))
                    .font(.headline)
                Spacer()
                Button(L("Открыть в браузере", "Open in Browser", lang: language)) {
                    NSWorkspace.shared.open(url)
                }
                Button(L("Закрыть", "Close", lang: language)) {
                    dismiss()
                }
                .buttonStyle(.bordered)
            }
            .padding()
            .background(.bar)

            Divider()

            CheckoutWebRepresentable(url: url)
        }
        .frame(width: 820, height: 640)
    }
}

struct CheckoutWebRepresentable: NSViewRepresentable {
    let url: URL

    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}
}
