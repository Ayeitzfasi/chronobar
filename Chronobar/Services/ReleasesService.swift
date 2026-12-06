import AppKit

/// "Check for Updates…" with no network. The app never asks anything over the network (it has no network
/// entitlement): it opens the releases page in the person's browser, and shows its own version so they can
/// compare. There is no automatic updater (Fasi, 6 December 2026).
enum ReleasesService {
    /// The one place the releases page's address is written.
    static let releasesURL = URL(string: "https://github.com/Ayeitzfasi/chronobar/releases/latest")!

    /// Opens the releases page in the default browser. That is all it does.
    /// `open` is injectable so a test can check the address without opening a browser.
    static func openReleasesPage(using open: (URL) -> Bool = { NSWorkspace.shared.open($0) }) {
        _ = open(releasesURL)
    }

    /// "Version 2.0.0", from the app bundle's `CFBundleShortVersionString` (set by `scripts/build-app.sh`).
    /// Run outside an app bundle (`swift run`, the tests) there is no app version to show, so it says so.
    static func versionText(bundle: Bundle = .main) -> String {
        versionText(info: bundle.infoDictionary, isAppBundle: bundle.isAppBundle)
    }

    static func versionText(info: [String: Any]?, isAppBundle: Bool) -> String {
        guard isAppBundle, let version = info?["CFBundleShortVersionString"] as? String, !version.isEmpty else {
            return "Development build"
        }
        return "Version \(version)"
    }
}

extension Bundle {
    /// True when this runs from an app bundle (`scripts/build-app.sh`'s Chronobar.app), false under
    /// `swift run` and the tests. The one check for it: `ReleasesService` and `ChronobarApp` both ask.
    var isAppBundle: Bool { bundleURL.pathExtension == "app" }
}
