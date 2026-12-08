import AppKit
import AuthenticationServices
import SwiftUI
import WebKit

@MainActor
final class WebAuthSessionCoordinator: NSObject, ASWebAuthenticationPresentationContextProviding {
    static let shared = WebAuthSessionCoordinator()
    private var session: ASWebAuthenticationSession?

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        NSApp.keyWindow ?? NSApp.mainWindow ?? ASPresentationAnchor()
    }

    func start(url: URL, callbackScheme: String, onToken: @escaping @MainActor @Sendable (String) -> Void) {
        let authSession = Self.makeSession(url: url, callbackScheme: callbackScheme, onToken: onToken) {
            Task { @MainActor in
                NSWorkspace.shared.open(url)
            }
        }
        authSession.presentationContextProvider = self
        authSession.prefersEphemeralWebBrowserSession = false
        self.session = authSession
        if !authSession.start() {
            NSWorkspace.shared.open(url)
        }
    }

    nonisolated private static func makeSession(
        url: URL,
        callbackScheme: String,
        onToken: @escaping @MainActor @Sendable (String) -> Void,
        onFallbackOpenBrowser: @escaping @Sendable () -> Void
    ) -> ASWebAuthenticationSession {
        ASWebAuthenticationSession(url: url, callbackURLScheme: callbackScheme) { callbackURL, error in
            if let callbackURL {
                let comps = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)
                if let token = comps?.queryItems?.first(where: { $0.name == "token" || $0.name == "access_token" })?.value,
                   !token.isEmpty {
                    Task { @MainActor in
                        onToken(token)
                    }
                    return
                }
            }
            if let error = error as? ASWebAuthenticationSessionError,
               error.code != .canceledLogin {
                onFallbackOpenBrowser()
            }
        }
    }
}

struct WebLoginSheet: View {
    var language: AppLanguage = .ru
    let onTokenCaptured: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var pastedToken = ""
    @State private var showEmbeddedWebView = false
    @State private var isVerifying = false
    @State private var loginError: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Вход в SoundCloud", lang: language))
                        .font(.headline)
                    Text(L("Войдите в приложении или используйте oauth_token", "Sign in inside the app or use oauth_token", lang: language))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if isVerifying {
                    ProgressView()
                        .controlSize(.small)
                }
                Button(L("Закрыть", lang: language)) {
                    dismiss()
                }
                .buttonStyle(.bordered)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.bar)

            if let loginError {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.yellow)
                    Text(loginError)
                        .font(.caption)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.red.opacity(0.15))
            }

            Divider()

            if showEmbeddedWebView {
                SoundCloudWebLoginRepresentable { token in
                    Task { await verifyAndFinish(rawToken: token) }
                }
            } else {
                VStack(spacing: 22) {
                    Spacer(minLength: 0)

                    Image(systemName: "person.crop.circle.badge.checkmark")
                        .font(.system(size: 46))
                        .foregroundStyle(Color.accentColor)

                    Text(L("Вход в аккаунт SoundCloud", lang: language))
                        .font(.title3.bold())

                    Button {
                        loginError = nil
                        showEmbeddedWebView = true
                    } label: {
                        Label(L("Войти в приложении", lang: language), systemImage: "person.crop.circle.fill")
                            .font(.headline)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                    Divider()
                        .frame(maxWidth: 380)

                    VStack(spacing: 10) {
                        Text(L("Или войдите по токену", lang: language))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 10) {
                            TextField(L("Вставьте oauth_token...", lang: language), text: $pastedToken)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 260)
                                .onSubmit {
                                    Task { await verifyAndFinish(rawToken: pastedToken) }
                                }

                            Button(L("Вставить", lang: language)) {
                                if let clip = NSPasteboard.general.string(forType: .string) {
                                    pastedToken = cleanToken(clip)
                                }
                            }
                            .buttonStyle(.bordered)

                            Button(L(isVerifying ? "Проверка..." : "Войти", lang: language)) {
                                Task { await verifyAndFinish(rawToken: pastedToken) }
                            }
                            .buttonStyle(.bordered)
                            .disabled(isVerifying || cleanToken(pastedToken).isEmpty)
                        }
                    }

                    Spacer(minLength: 0)
                }
                .padding(28)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(
            minWidth: showEmbeddedWebView ? 820 : 560,
            idealWidth: showEmbeddedWebView ? 920 : 580,
            minHeight: showEmbeddedWebView ? 600 : 380,
            idealHeight: showEmbeddedWebView ? 700 : 400
        )
    }

    private func cleanToken(_ raw: String) -> String {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("oauth_token=") {
            value = String(value.dropFirst("oauth_token=".count))
        }
        value = value.removingPercentEncoding ?? value
        value = value.trimmingCharacters(in: CharacterSet(charactersIn: "\"'; "))
        return value
    }

    private func verifyAndFinish(rawToken: String) async {
        let token = cleanToken(rawToken)
        guard !token.isEmpty, !isVerifying else { return }

        isVerifying = true
        loginError = nil
        defer { isVerifying = false }

        await SoundCloudAPI.shared.setOAuthToken(token)
        do {
            _ = try await SoundCloudAPI.shared.fetchMe()
            onTokenCaptured(token)
            dismiss()
        } catch {
            await SoundCloudAPI.shared.setOAuthToken(nil)
            loginError = "Не удалось войти: \(error.localizedDescription)"
        }
    }
}

struct SoundCloudWebLoginRepresentable: NSViewRepresentable {
    let onTokenCaptured: @MainActor (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onTokenCaptured: onTokenCaptured)
    }

    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.preferences.javaScriptCanOpenWindowsAutomatically = true

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        config.websiteDataStore.httpCookieStore.add(context.coordinator)

        if let url = URL(string: "https://soundcloud.com/signin") {
            webView.load(URLRequest(url: url))
        }
        return webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKHTTPCookieStoreObserver {
        private let onTokenCaptured: @MainActor (String) -> Void
        private var didCapture = false
        private var popupWindows: [ObjectIdentifier: NSWindow] = [:]

        init(onTokenCaptured: @escaping @MainActor (String) -> Void) {
            self.onTokenCaptured = onTokenCaptured
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            let popup = WKWebView(frame: NSRect(x: 0, y: 0, width: 520, height: 640), configuration: configuration)
            popup.customUserAgent = webView.customUserAgent
            popup.navigationDelegate = self
            popup.uiDelegate = self

            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 520, height: 640),
                styleMask: [.titled, .closable, .resizable],
                backing: .buffered,
                defer: false
            )
            window.isReleasedWhenClosed = false
            window.title = "Авторизация SoundCloud"
            window.contentView = popup
            window.center()
            window.makeKeyAndOrderFront(nil)
            popupWindows[ObjectIdentifier(popup)] = window
            return popup
        }

        func webViewDidClose(_ webView: WKWebView) {
            webView.navigationDelegate = nil
            webView.uiDelegate = nil
            if let window = popupWindows.removeValue(forKey: ObjectIdentifier(webView)) {
                window.contentView = nil
                window.close()
            }
        }

        func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
            checkCookies(in: webView.configuration.websiteDataStore.httpCookieStore)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            checkCookies(in: webView.configuration.websiteDataStore.httpCookieStore)
        }

        nonisolated func cookiesDidChange(in cookieStore: WKHTTPCookieStore) {
            Task { @MainActor in
                self.checkCookies(in: cookieStore)
            }
        }

        private func checkCookies(in store: WKHTTPCookieStore) {
            guard !didCapture else { return }
            store.getAllCookies { [weak self] cookies in
                Task { @MainActor in
                    guard let self, !self.didCapture else { return }
                    if let cookie = cookies.first(where: {
                        $0.name == "oauth_token" && !$0.value.isEmpty
                    }) {
                        self.didCapture = true
                        for window in self.popupWindows.values {
                            window.contentView = nil
                            window.close()
                        }
                        self.popupWindows.removeAll()
                        self.onTokenCaptured(cookie.value)
                    }
                }
            }
        }
    }
}


/// Открывает страницу входа SoundCloud в отдельном окне macOS.
@MainActor
final class LoginWindowController: NSObject, NSWindowDelegate {
    static let shared = LoginWindowController()

    private var window: NSWindow?
    private var onClosed: (() -> Void)?

    func present(
        title: String,
        onTokenCaptured: @escaping @MainActor (String) -> Void,
        onClosed: @escaping () -> Void
    ) {
        if let window {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        self.onClosed = onClosed

        let root = SoundCloudWebLoginRepresentable { [weak self] token in
            onTokenCaptured(token)
            self?.close()
        }
        let hosting = NSHostingController(rootView: root)

        let window = NSWindow(contentViewController: hosting)
        window.title = title
        window.styleMask = [.titled, .closable, .resizable, .miniaturizable]
        window.setContentSize(NSSize(width: 520, height: 700))
        window.minSize = NSSize(width: 420, height: 520)
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.window = window
    }

    func close() {
        window?.close()
    }

    func windowWillClose(_ notification: Notification) {
        window?.delegate = nil
        window?.contentViewController = nil
        window = nil
        let callback = onClosed
        onClosed = nil
        callback?()
    }
}

/// Форма входа, встраиваемая прямо во вкладку «Профиль».
struct InlineLoginView: View {
    var language: AppLanguage = .ru
    let onTokenCaptured: (String) -> Void

    @State private var pastedToken = ""
    @State private var isLoginWindowOpen = false
    @State private var isVerifying = false
    @State private var loginError: String?

    var body: some View {
        VStack(spacing: 0) {
            if let loginError {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.yellow)
                    Text(loginError)
                        .font(.caption)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.red.opacity(0.15))
            }

            do {
                VStack(spacing: 22) {
                    Spacer(minLength: 0)

                    Image(systemName: "person.crop.circle.badge.checkmark")
                        .font(.system(size: 52))
                        .foregroundStyle(Color.accentColor)

                    Text(L("Вход в аккаунт", lang: language))
                        .font(.title2.bold())

                    Text(L("Войдите, чтобы просматривать свои треки и редактировать профиль.", lang: language))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 380)

                    Button {
                        loginError = nil
                        openLoginWindow()
                    } label: {
                        Label(L("Войти в приложении", lang: language), systemImage: "person.crop.circle.fill")
                            .font(.headline)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(isVerifying)

                    if isLoginWindowOpen || isVerifying {
                        ProgressView()
                            .controlSize(.small)
                    }

                    Divider()
                        .frame(maxWidth: 380)

                    VStack(spacing: 10) {
                        Text(L("Или войдите по токену", lang: language))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 10) {
                            TextField(L("Вставьте oauth_token...", lang: language), text: $pastedToken)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 260)
                                .onSubmit {
                                    Task { await verifyAndFinish(rawToken: pastedToken) }
                                }

                            Button(L("Вставить", lang: language)) {
                                if let clip = NSPasteboard.general.string(forType: .string) {
                                    pastedToken = cleanToken(clip)
                                }
                            }
                            .buttonStyle(.bordered)

                            Button(L(isVerifying ? "Проверка..." : "Войти", lang: language)) {
                                Task { await verifyAndFinish(rawToken: pastedToken) }
                            }
                            .buttonStyle(.bordered)
                            .disabled(isVerifying || cleanToken(pastedToken).isEmpty)
                        }
                    }

                    Spacer(minLength: 0)
                }
                .padding(28)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func openLoginWindow() {
        isLoginWindowOpen = true
        LoginWindowController.shared.present(
            title: L("Вход в SoundCloud", lang: language),
            onTokenCaptured: { token in
                Task { await verifyAndFinish(rawToken: token) }
            },
            onClosed: {
                isLoginWindowOpen = false
            }
        )
    }

    private func cleanToken(_ raw: String) -> String {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("oauth_token=") {
            value = String(value.dropFirst("oauth_token=".count))
        }
        value = value.removingPercentEncoding ?? value
        value = value.trimmingCharacters(in: CharacterSet(charactersIn: "\"'; "))
        return value
    }

    private func verifyAndFinish(rawToken: String) async {
        let token = cleanToken(rawToken)
        guard !token.isEmpty, !isVerifying else { return }

        isVerifying = true
        loginError = nil
        defer { isVerifying = false }

        await SoundCloudAPI.shared.setOAuthToken(token)
        do {
            _ = try await SoundCloudAPI.shared.fetchMe()
            onTokenCaptured(token)
        } catch {
            await SoundCloudAPI.shared.setOAuthToken(nil)
            loginError = "Не удалось войти: \(error.localizedDescription)"
        }
    }
}
