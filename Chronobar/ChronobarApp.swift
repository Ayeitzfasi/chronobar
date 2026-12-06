import SwiftUI
import AppKit

@main
struct ChronobarApp: App {
    @StateObject private var appState = AppState()

    init() {
        // Run from `swift run`, there is no app bundle and so no LSUIElement. Behave as a
        // menu bar app anyway: no Dock icon.
        if Bundle.main.bundleURL.pathExtension != "app" {
            NSApplication.shared.setActivationPolicy(.accessory)
        }
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarContentView()
                .environmentObject(appState)
        } label: {
            Label(appState.menuBarTitle, systemImage: "clock.fill")
        }
        .menuBarExtraStyle(.window)
    }
}
