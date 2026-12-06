import AppKit

/// A window that exists at most once: asking for it again brings the one that exists forward, even
/// when it is minimised or hidden, and never makes a second. Closing it releases the window and its
/// views. Kept alive, they would hold the screen's memory for as long as the app runs, and they would
/// hold the AppState they were built with (a retain cycle).
///
/// AppState keeps one of these for the settings window and one for the Chronobar window.
final class SingleWindow {
    private(set) var window: NSWindow?
    private var closeObserver: NSObjectProtocol?
    private let present: (NSWindow) -> Void

    /// `present` puts a window in front of the person. Tests pass their own, so no window appears on screen.
    init(present: @escaping (NSWindow) -> Void = SingleWindow.bringForward) {
        self.present = present
    }

    /// Opens the window, or brings the one that is open forward.
    /// `makeWindow` runs only when there is no window yet.
    @discardableResult
    func show(makeWindow: () -> NSWindow) -> NSWindow {
        if window == nil {
            adopt(makeWindow())
        }
        guard let window else { preconditionFailure("adopt sets the window") }
        present(window)
        return window
    }

    private static func bringForward(_ window: NSWindow) {
        if window.isMiniaturized { window.deminiaturize(nil) }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    /// Takes `window` as the one window and frees it when it closes.
    /// An observer stored from an earlier window is removed first, so a second window (opened while the
    /// first was minimised, say) can never leave an observer behind that outlives its window.
    func adopt(_ window: NSWindow) {
        removeCloseObserver()
        self.window = window
        closeObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification, object: window, queue: .main
        ) { [weak self] _ in
            self?.windowDidClose()
        }
    }

    private func windowDidClose() {
        removeCloseObserver()
        window = nil
    }

    private func removeCloseObserver() {
        if let closeObserver {
            NotificationCenter.default.removeObserver(closeObserver)
        }
        closeObserver = nil
    }

    deinit {
        removeCloseObserver()
    }
}
