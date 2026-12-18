import AppKit
import SwiftUI
import Testing
@testable import Chronobar

private let snapshotsEnabled = ProcessInfo.processInfo.environment["SNAPSHOTS"] == "1"

/// Renders the screens to PNGs in `docs/screenshots/`, at 2x, in light and dark, from fixed sample data
/// and a fixed date. This needs no screen recording permission. It runs only when SNAPSHOTS=1
/// (see scripts/snapshots.sh).
/// Set SNAPSHOT_DIR to write somewhere else.
@Suite("Screenshots", .serialized)
@MainActor
struct SnapshotTests {
    /// 21:30 UTC on Monday 15 March 2027: Dubai is already on the 16th, London and Toronto on the 15th.
    static let sampleDate = Date(timeIntervalSince1970: 1_805_146_200)

    static var outputDirectory: URL {
        if let custom = ProcessInfo.processInfo.environment["SNAPSHOT_DIR"], !custom.isEmpty {
            return URL(fileURLWithPath: custom, isDirectory: true)
        }
        return TestSupport.repositoryRoot.appendingPathComponent("docs/screenshots", isDirectory: true)
    }

    /// An AppState with the default zones, or with `zones` when given (an empty list, for the empty panel), at the sample date.
    private func makeState(zones: [SavedTimeZone]?) -> AppState {
        let state = TestSupport.makeState(store: TestSupport.InMemoryStore(), now: Self.sampleDate)
        // Set after loading: saving an empty list would be read back as "no zones" and bring the defaults back.
        if let zones { state.savedZones = zones }
        return state
    }

    /// Draws the view in an NSHostingView inside an offscreen window and caches its display, so
    /// AppKit-backed controls (text fields, date picker, slider, lists) draw as they do on screen.
    /// SwiftUI's ImageRenderer draws those as yellow "no entry" placeholders, which is no use for
    /// judging a screen. Nothing is shown on screen and no screen recording permission is needed.
    private func write<V: View>(_ view: V, name: String, scheme: ColorScheme) throws {
        let appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
        let host = NSHostingView(rootView: view
            .background(Color(nsColor: .windowBackgroundColor))
            .environment(\.colorScheme, scheme))
        host.appearance = appearance
        let size = host.fittingSize
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = appearance
        window.backgroundColor = .windowBackgroundColor
        window.contentView = host
        host.frame = NSRect(origin: .zero, size: size)
        host.layoutSubtreeIfNeeded()
        // A list fills in its rows on a later pass of the run loop; give it one before drawing.
        TestSupport.runMainLoop(for: 0.2)
        host.layoutSubtreeIfNeeded()
        host.displayIfNeeded()

        let png = try Self.pngData(of: host, name: name)
        try FileManager.default.createDirectory(at: Self.outputDirectory, withIntermediateDirectories: true)
        let file = Self.outputDirectory.appendingPathComponent("\(name)-\(scheme == .dark ? "dark" : "light").png")
        try png.write(to: file)
    }

    /// The view as it draws now, as PNG data at 2x: a bitmap with twice the pixels of the view's size.
    static func pngData(of host: NSView, name: String) throws -> Data {
        let size = host.bounds.size
        let scale = 2
        let rep = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(size.width) * scale, pixelsHigh: Int(size.height) * scale,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ), "\(name): no bitmap")
        rep.size = size
        host.cacheDisplay(in: host.bounds, to: rep)
        return try #require(rep.representation(using: .png, properties: [:]))
    }

    /// Six made-up places for the Chronobar window: a base (Dubai), a half-hour zone (Hyderabad, UTC+5:30),
    /// one on the day before (Los Angeles), and two with daylight saving on at the sample date (Toronto, Sydney).
    static func sampleLocations() -> [SavedTimeZone] {
        locations(["Dubai", "Hyderabad", "London", "Toronto", "Sydney", "Los Angeles"])
    }

    /// Saved places for the list's cities with these names, in order, the first as the base, each with its
    /// country and coordinates, as adding them in the window saves them. `labels` renames any by city name.
    static func locations(_ cities: [String], labels: [String: String] = [:]) -> [SavedTimeZone] {
        cities.enumerated().map { index, name in
            let city = CityTimeZoneMap.all.first { $0.label == name }!
            return SavedTimeZone(label: labels[name] ?? city.label, identifier: city.identifier, sortOrder: index,
                                 isBaseZone: index == 0, country: city.country,
                                 latitude: city.latitude, longitude: city.longitude)
        }
    }

    /// 00:00 UTC on Monday 1 March 2027, the date the daylight-saving screenshots are taken at: US clocks have
    /// not changed yet, Sydney is still on daylight saving, so the next 12 months show every kind of line.
    static let comingChangesDate = TestSupport.utc("2027-03-01T00:00:00Z")

    /// Four made-up places for the Coming changes screenshots: London as the base, Toronto and Sydney
    /// (both change, in opposite seasons) and Hyderabad (a half-hour zone with no daylight saving).
    static func comingChangesLocations() -> [SavedTimeZone] {
        locations(["London", "Toronto", "Sydney", "Hyderabad"])
    }

    /// 10:30 UTC on Monday 15 March 2027, the date the prayer times screenshots are taken at: afternoon in
    /// Dubai and Makkah, late morning in London, early morning in Toronto, so each place has a different next prayer.
    static let prayerDate = TestSupport.utc("2027-03-15T10:30:00Z")
    static let prayerEveningDate = TestSupport.utc("2027-03-15T21:30:00Z")

    /// Four places for the prayer times screenshots, from the city list with their coordinates. The list
    /// calls Makkah "Mecca"; the screenshot names it Makkah, as the brief does.
    static func prayerLocations() -> [SavedTimeZone] {
        locations(["Dubai", "Mecca", "London", "Toronto"], labels: ["Mecca": "Makkah"])
    }

    @Test("render the window, the panel and the settings with the prayer times layer on", .enabled(if: snapshotsEnabled))
    func renderPrayerTimes() throws {
        for scheme in [ColorScheme.light, .dark] {
            let state = TestSupport.makeState(store: TestSupport.InMemoryStore(), now: Self.prayerDate)
            state.savedZones = Self.prayerLocations()
            state.prayerSettings.isEnabled = true

            try write(MenuBarContentView().environmentObject(state), name: "menu-bar-panel-prayer", scheme: scheme)
            // Tall enough for all four cards: with the layer on, each card is about 70 points taller.
            try write(WorldClockWindowView().environmentObject(state).frame(width: 560, height: 860),
                      name: "window-prayer", scheme: scheme)
            // The window at its smallest width, where the six times are tightest.
            try write(WorldClockWindowView().environmentObject(state).frame(width: 460, height: 860),
                      name: "window-prayer-narrow", scheme: scheme)
            try write(SettingsView().environmentObject(state), name: "settings-prayer", scheme: scheme)

            // 21:30 UTC the same day: after midnight in Dubai and Makkah (their next is that day's Fajr), after
            // Isha in London (its next is tomorrow's Fajr), and before Maghrib in Toronto.
            let evening = TestSupport.makeState(store: TestSupport.InMemoryStore(), now: Self.prayerEveningDate)
            evening.savedZones = Self.prayerLocations()
            evening.prayerSettings.isEnabled = true
            try write(WorldClockWindowView().environmentObject(evening).frame(width: 560, height: 860),
                      name: "window-prayer-evening", scheme: scheme)
            // The same at the smallest width: London's line is the longest a card has ("Fajr in … · tomorrow …"
            // then "Moonsighting Committee"), so this shows where the method name is cut off (CB-18).
            try write(WorldClockWindowView().environmentObject(evening).frame(width: 460, height: 860),
                      name: "window-prayer-evening-narrow", scheme: scheme)
        }
    }

    @Test("render the window just after a remove, with the Undo control in the action bar", .enabled(if: snapshotsEnabled))
    func renderUndo() throws {
        for scheme in [ColorScheme.light, .dark] {
            try write(windowAfterRemovingLondon(refused: false).frame(width: 560, height: 680),
                      name: "window-undo", scheme: scheme)
        }
    }

    @Test("render the window after an Undo click that undid nothing, at the smallest window width", .enabled(if: snapshotsEnabled))
    func renderUndoRefused() throws {
        for scheme in [ColorScheme.light, .dark] {
            // The message wraps most at the narrowest window, so it is drawn there.
            try write(windowAfterRemovingLondon(refused: true).frame(width: 460, height: 680),
                      name: "window-undo-refused", scheme: scheme)
        }
    }

    /// The window just after London is removed, as the window removes it, with its neighbour (Toronto) selected
    /// and the Undo control's offer: as it stands, or `refused`, as after an Undo click that undid nothing.
    private func windowAfterRemovingLondon(refused: Bool) -> some View {
        let state = makeState(zones: Self.sampleLocations())
        let london = state.orderedZones[2]
        state.removeZones(at: IndexSet(integer: 2))
        let offer = WorldClockWindowView.UndoOffer(zone: london, listAfterRemove: state.savedZones, actionName: "Remove London")
        return WorldClockWindowView(selection: state.orderedZones[2].id,
                                    undoOffer: WorldClockWindowView.offerAfterUndoClick(offer, canUndo: !refused))
            .environmentObject(state)
    }

    @Test("render the window after a launch that could not read the saved places, with one kept copy and with two", .enabled(if: snapshotsEnabled))
    func renderUnreadableSaveNotice() throws {
        for scheme in [ColorScheme.light, .dark] {
            // One launch that could not read the save: the default places, and the notice for one copy.
            let store = TestSupport.InMemoryStore()
            let one = AppStateTests.failedLaunch(store, saved: AppStateTests.unreadable).state
            try write(WorldClockWindowView().environmentObject(one).frame(width: 560, height: 680),
                      name: "window-unreadable-notice", scheme: scheme)
            // The notice alone after Copy to Clipboard, at the window's width: only the icon changes, so the Copy
            // button and Dismiss keep the places they have in the screenshot above.
            let notice = try #require(one.unreadableSaveNotice)
            try write(UnreadableSaveNoticeView(notice: notice, didCopy: true) {}.frame(width: 560),
                      name: "window-unreadable-notice-copied", scheme: scheme)
            // A later launch with a different save that could not be read either: two copies.
            let two = AppStateTests.failedLaunch(store, saved: AppStateTests.otherUnreadable).state
            try write(WorldClockWindowView().environmentObject(two).frame(width: 560, height: 680),
                      name: "window-unreadable-notice-two", scheme: scheme)
            // The longer message at the smallest window width, where it wraps most.
            try write(WorldClockWindowView().environmentObject(two).frame(width: 460, height: 680),
                      name: "window-unreadable-notice-two-narrow", scheme: scheme)
        }
    }

    @Test("render the Coming changes section, at a normal and at the smallest window width", .enabled(if: snapshotsEnabled))
    func renderComingChanges() throws {
        for scheme in [ColorScheme.light, .dark] {
            let state = TestSupport.makeState(store: TestSupport.InMemoryStore(), now: Self.comingChangesDate)
            state.savedZones = Self.comingChangesLocations()
            // Tall enough to show every line without scrolling.
            try write(WorldClockWindowView().environmentObject(state).frame(width: 560, height: 1_150),
                      name: "window-coming-changes", scheme: scheme)
            try write(WorldClockWindowView().environmentObject(state).frame(width: 460, height: 1_300),
                      name: "window-coming-changes-narrow", scheme: scheme)
        }
    }

    @Test("render the menu bar panel, the Chronobar window and the settings view", .enabled(if: snapshotsEnabled))
    func renderScreens() throws {
        for scheme in [ColorScheme.light, .dark] {
            let state = makeState(zones: nil)

            try write(MenuBarContentView().environmentObject(state), name: "menu-bar-panel", scheme: scheme)

            let empty = makeState(zones: [])
            try write(MenuBarContentView().environmentObject(empty), name: "menu-bar-panel-empty", scheme: scheme)

            try write(SettingsView().environmentObject(state), name: "settings", scheme: scheme)

            // The Chronobar window, with six places and the second one selected, so the action bar is live.
            let places = makeState(zones: Self.sampleLocations())
            try write(
                WorldClockWindowView(selection: places.savedZones[1].id)
                    .environmentObject(places)
                    .frame(width: 560, height: 680),
                name: "window", scheme: scheme
            )

            // The window with no locations.
            try write(
                WorldClockWindowView().environmentObject(empty).frame(width: 560, height: 420),
                name: "window-empty", scheme: scheme
            )

            // The add sheet, part way through a search.
            try write(
                AddLocationView(initialQuery: "india") { _ in }
                    .environmentObject(places),
                name: "window-add-location", scheme: scheme
            )
        }
    }
}
