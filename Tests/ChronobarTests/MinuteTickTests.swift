import AppKit
import SwiftUI
import Testing
@testable import Chronobar

private let minuteTickEnabled = ProcessInfo.processInfo.environment["MINUTE_TICK"] == "1"

/// Shows the panel moving on at a minute boundary, by drawing it in a window that is really on
/// screen (a TimelineView does not update in a window that is not), once just before a minute
/// boundary and once just after. It waits for a real boundary, so it takes up to a minute and runs
/// only when MINUTE_TICK=1. The two PNGs go to SNAPSHOT_DIR, or to `docs/screenshots` as SnapshotTests does.
///
///   MINUTE_TICK=1 SNAPSHOT_DIR=/some/folder scripts/test.sh --filter MinuteTickTests
@Suite("Panel moves on at the minute", .serialized)
@MainActor
struct MinuteTickTests {
    @Test("the time in the panel changes at the next minute boundary, with no input", .enabled(if: minuteTickEnabled))
    func panelTicks() throws {
        _ = NSApplication.shared
        NSApplication.shared.setActivationPolicy(.accessory)

        // The real clock, on its own store, so what the panel shows is the time now.
        let live = AppState(persistence: PersistenceService(store: TestSupport.InMemoryStore()))

        // Light appearance and an opaque background, as SnapshotTests draws, so the text can be read.
        let appearance = NSAppearance(named: .aqua)
        let host = NSHostingView(rootView: MenuBarContentView().environmentObject(live)
            .background(Color(nsColor: .windowBackgroundColor))
            .environment(\.colorScheme, .light))
        host.appearance = appearance
        let size = host.fittingSize
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = appearance
        window.contentView = host
        host.frame = NSRect(origin: .zero, size: size)
        window.orderFrontRegardless()

        // Runs the main run loop, where SwiftUI's timeline timers fire, for this long.
        func settle(_ seconds: Double) {
            let end = Date().addingTimeInterval(seconds)
            while Date() < end {
                RunLoop.current.run(until: Date().addingTimeInterval(0.05))
            }
        }
        func times() -> [String] { live.conversionResults.map { "\($0.zone.label) \($0.formattedTime)" } }

        settle(1)
        let boundary = RefreshSchedule.nextMinute(after: Date())
        // If the boundary is under 3 seconds away, take the one after, so the first picture is clearly before it.
        let target = boundary.timeIntervalSinceNow < 3 ? RefreshSchedule.nextMinute(after: boundary) : boundary
        host.layoutSubtreeIfNeeded()
        host.displayIfNeeded()
        let beforeTimes = times()
        let before = try SnapshotTests.pngData(of: host, name: "before")
        print("MINUTE_TICK before \(Date()): \(beforeTimes); next boundary \(target)")

        settle(target.timeIntervalSinceNow + 2)
        host.displayIfNeeded()
        let afterTimes = times()
        let after = try SnapshotTests.pngData(of: host, name: "after")
        print("MINUTE_TICK after  \(Date()): \(afterTimes)")
        window.orderOut(nil)

        let directory = SnapshotTests.outputDirectory
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try before.write(to: directory.appendingPathComponent("panel-minute-before.png"))
        try after.write(to: directory.appendingPathComponent("panel-minute-after.png"))

        #expect(beforeTimes != afterTimes, "the clock itself moved on")
        #expect(before != after, "the panel was redrawn with the new minute, with nobody touching it")
    }
}
