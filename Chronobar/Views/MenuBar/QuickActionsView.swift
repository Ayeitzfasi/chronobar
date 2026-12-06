import SwiftUI
import AppKit

struct QuickActionsView: View {
    @EnvironmentObject var appState: AppState
    var body: some View {
        VStack(spacing: 8) {
            openWindowButton
            quickActions
            versionAndUpdates
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    /// The running version, and "Check for Updates…", which opens the releases page in the browser. The app
    /// itself connects to nothing (`ReleasesService`).
    private var versionAndUpdates: some View {
        HStack {
            Text(ReleasesService.versionText())
                .foregroundStyle(.secondary)
            Spacer()
            Button("Check for Updates\u{2026}") {
                ReleasesService.openReleasesPage()
            }
            .buttonStyle(.link)
            .accessibilityLabel("Check for updates on the releases page")
            .help("Opens Chronobar\u{2019}s releases page in your browser")
        }
        .font(.system(size: 10))
    }

    /// Opens the Chronobar window, where locations are added and managed.
    private var openWindowButton: some View {
        Button {
            appState.openMainWindow()
        } label: {
            Label("Open Chronobar", systemImage: "macwindow")
                .frame(maxWidth: .infinity)
        }
        .controlSize(.large)
        .accessibilityLabel("Open Chronobar")
        .help("Open the Chronobar window")
    }

    private var quickActions: some View {
        HStack {
            actionButton(icon: "doc.on.doc", label: "Copy", spoken: "Copy all times") {
                copyAllTimes()
            }
            .frame(maxWidth: .infinity)

            actionButton(icon: "clock.arrow.circlepath", label: "Now", spoken: "Back to live time") {
                appState.resetToNow()
            }
            .foregroundStyle(appState.isUsingNow ? Color.secondary : Color.orange)
            .frame(maxWidth: .infinity)

            actionButton(icon: "gear", label: "Settings", spoken: "Open settings") {
                appState.openSettings()
            }
            .frame(maxWidth: .infinity)

            actionButton(icon: "power", label: "Quit", spoken: "Quit Chronobar") {
                NSApplication.shared.terminate(nil)
            }
            .frame(maxWidth: .infinity)
        }
    }

    /// A symbol over a word. `spoken` is the button's accessibility label and tooltip, so VoiceOver says what
    /// it does rather than the symbol's name and the word.
    @ViewBuilder
    private func actionButton(icon: String, label: String, spoken: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 13))
                Text(label)
                    .font(.system(size: 10))
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .accessibilityLabel(spoken)
        .help(spoken)
    }

    private func copyAllTimes() {
        let lines = appState.conversionResults.map { result in
            "\(result.zone.label): \(result.formattedTime) (\(result.dayLabel))"
        }.joined(separator: "\n")
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(lines, forType: .string)
    }
}
