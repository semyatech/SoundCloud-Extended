import AppKit
import SwiftUI

extension Notification.Name {
    static let soundCloudAuthCallbackURL = Notification.Name("soundCloudAuthCallbackURL")
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        let defaults = UserDefaults.standard
        let isMenuBarEnabled = (defaults.object(forKey: "sc_menubar_enabled") as? Bool) ?? true
        let keepAlive = defaults.bool(forKey: "sc_menubar_keep_alive")
        return !(isMenuBarEnabled && keepAlive)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        true
    }
}

@main
struct SoundCloudMacApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    @State private var player = AudioPlayer.shared
    @AppStorage("sc_menubar_enabled") private var isMenuBarEnabled: Bool = true
    @AppStorage("sc_menubar_hide_when_idle") private var hideMenuBarWhenIdle: Bool = false

    private var isMenuBarVisible: Bool {
        isMenuBarEnabled && (!hideMenuBarWhenIdle || player.currentTrack != nil)
    }

    var body: some Scene {
        WindowGroup("SoundCloud Extended", id: "main") {
            ContentView()
                .onOpenURL { url in
                    NSApp.activate(ignoringOtherApps: true)
                    NotificationCenter.default.post(name: .soundCloudAuthCallbackURL, object: url)
                }
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About SoundCloud Extended") {
                    NSApp.orderFrontStandardAboutPanel(
                        options: [
                            .applicationName: "SoundCloud Extended",
                            .applicationVersion: "0.1.0",
                            .credits: NSAttributedString(string: "Developer: xdaceo\n© 2026 xdaceo")
                        ]
                    )
                }
            }
        }

        MenuBarExtra(
            isInserted: Binding(
                get: { isMenuBarVisible },
                set: { _ in }
            )
        ) {
            MenuBarMiniPlayerView(player: player)
        } label: {
            MenuBarLabelView(player: player)
        }
        .menuBarExtraStyle(.window)
    }
}
