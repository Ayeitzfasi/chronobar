import Foundation
import Combine
import SwiftUI

class AppState: ObservableObject {
    @Published var savedZones: [SavedTimeZone] = [] {
        didSet { savedZonesDidChange() }
    }
    @Published var selectedDate: Date = Date()
    @Published var isUsingNow: Bool = true
    /// The menu bar label: the base zone's abbreviation. It is stored, and changed only when the text
    /// changes, so the label redraws only then. See `refreshMenuBarTitle()`.
    @Published private(set) var menuBarTitle: String = "TZ"

    private let persistence: PersistenceService
    private let now: () -> Date
    private var settingsWindow: NSWindow?
    private var settingsWindowCloseObserver: NSObjectProtocol?
    /// The one timer, set for the base zone's next daylight-saving change.
    private var titleTimer: Timer?
    private var titleTimerZoneIdentifier: String?
    private var systemObservers: [(center: NotificationCenter, token: NSObjectProtocol)] = []

    var effectiveDate: Date {
        isUsingNow ? now() : selectedDate
    }

    var baseZone: SavedTimeZone? {
        savedZones.first(where: { $0.isBaseZone }) ?? savedZones.first
    }

    var conversionResults: [TimeConversionResult] {
        TimeZoneService.convert(date: effectiveDate, zones: savedZones)
    }

    /// `persistence` and `now` are injectable so tests and screenshots use their own store and a fixed date.
    init(persistence: PersistenceService = PersistenceService(), now: @escaping () -> Date = { Date() }) {
        self.persistence = persistence
        self.now = now
        savedZones = persistence.loadZones()
        if savedZones.isEmpty {
            savedZones = SavedTimeZone.defaults
            persistence.saveZones(savedZones)
        }
        refreshMenuBarTitle()
        observeSystemChanges()
    }

    deinit {
        titleTimer?.invalidate()
        systemObservers.forEach { $0.center.removeObserver($0.token) }
        if let settingsWindowCloseObserver {
            NotificationCenter.default.removeObserver(settingsWindowCloseObserver)
        }
    }

    // MARK: - Menu bar title

    /// Works out the menu bar title again and sets the one timer for the base zone's next daylight-saving change.
    ///
    /// The title is the base zone's abbreviation (GST, BST, EDT ...), which changes only when daylight
    /// saving starts or ends there. So nothing polls: this runs when a zone is added or the base zone
    /// changes, when the Mac's time zone changes, after the Mac wakes (a timer set for months ahead does
    /// not count the time asleep), and when that one timer fires. A zone with no daylight saving
    /// (Dubai) gets no timer at all.
    func refreshMenuBarTitle() {
        updateMenuBarTitle()
        scheduleTitleTimer()
    }

    private func updateMenuBarTitle() {
        let title: String
        if let base = baseZone, let tz = TimeZone(identifier: base.identifier) {
            title = tz.abbreviation(for: now()) ?? String(base.label.prefix(3)).uppercased()
        } else {
            title = "TZ"
        }
        // @Published announces a change even when the value is the same, so only set it when it differs.
        if title != menuBarTitle { menuBarTitle = title }
    }

    private func scheduleTitleTimer() {
        titleTimer?.invalidate()
        titleTimer = nil
        titleTimerZoneIdentifier = baseZone?.identifier
        guard let identifier = titleTimerZoneIdentifier,
              let tz = TimeZone(identifier: identifier),
              let change = tz.nextDaylightSavingTimeTransition(after: now()) else { return }

        // A second after the change, so the new abbreviation is already in force when the timer fires.
        // The delay is taken from the injected clock, so a test with a frozen clock never sets a timer in the past.
        let delay = max(change.timeIntervalSince(now()) + 1, 1)
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            self?.refreshMenuBarTitle()
        }
        timer.tolerance = min(max(delay * 0.1, 1), 60)
        RunLoop.main.add(timer, forMode: .common)
        titleTimer = timer
    }

    private func savedZonesDidChange() {
        if baseZone?.identifier == titleTimerZoneIdentifier {
            updateMenuBarTitle()   // a rename can change the fallback text, and nothing else here can
        } else {
            refreshMenuBarTitle()  // another base zone: another abbreviation and another next change
        }
    }

    private func observeSystemChanges() {
        let refresh: (Notification) -> Void = { [weak self] _ in self?.refreshMenuBarTitle() }
        let center = NotificationCenter.default
        let workspaceCenter = NSWorkspace.shared.notificationCenter
        systemObservers = [
            (center, center.addObserver(forName: .NSSystemTimeZoneDidChange, object: nil, queue: .main, using: refresh)),
            (workspaceCenter, workspaceCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main, using: refresh)),
        ]
    }

    func resetToNow() {
        selectedDate = Date()
        isUsingNow = true
    }

    func openSettings() {
        if let window = settingsWindow, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let view = SettingsView().environmentObject(self)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 460),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Chronobar Settings"
        window.contentView = NSHostingView(rootView: view)
        window.isReleasedWhenClosed = false
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow = window

        // Closing the window releases it and its views. Kept alive, they hold the settings screen's
        // memory for as long as the app runs, and they hold this AppState (a retain cycle).
        settingsWindowCloseObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification, object: window, queue: .main
        ) { [weak self] _ in
            self?.settingsWindowDidClose()
        }
    }

    private func settingsWindowDidClose() {
        if let settingsWindowCloseObserver {
            NotificationCenter.default.removeObserver(settingsWindowCloseObserver)
        }
        settingsWindowCloseObserver = nil
        settingsWindow = nil
    }

    func saveZones() {
        persistence.saveZones(savedZones)
    }

    // MARK: - Zone Management

    func addZone(identifier: String, label: String? = nil) {
        let resolvedLabel = label ?? identifier.components(separatedBy: "/").last?
            .replacingOccurrences(of: "_", with: " ") ?? identifier
        // Allow multiple entries for same identifier with different city labels (e.g. Mumbai + Hyderabad both = Asia/Kolkata)
        guard !savedZones.contains(where: { $0.identifier == identifier && $0.label == resolvedLabel }) else { return }
        let nextOrder = (savedZones.map(\.sortOrder).max() ?? -1) + 1
        savedZones.append(SavedTimeZone(label: resolvedLabel, identifier: identifier, sortOrder: nextOrder))
        saveZones()
    }

    func removeZones(at offsets: IndexSet) {
        let sorted = savedZones.sorted { $0.sortOrder < $1.sortOrder }
        let ids = offsets.map { sorted[$0].id }
        savedZones.removeAll { ids.contains($0.id) }
        reindexZones()
        saveZones()
    }

    func moveZones(from source: IndexSet, to destination: Int) {
        var sorted = savedZones.sorted { $0.sortOrder < $1.sortOrder }
        sorted.move(fromOffsets: source, toOffset: destination)
        for (i, zone) in sorted.enumerated() {
            if let idx = savedZones.firstIndex(where: { $0.id == zone.id }) {
                savedZones[idx].sortOrder = i
            }
        }
        saveZones()
    }

    func setBaseZone(_ zone: SavedTimeZone) {
        for i in savedZones.indices {
            savedZones[i].isBaseZone = savedZones[i].id == zone.id
        }
        saveZones()
    }

    func updateLabel(_ zone: SavedTimeZone, label: String) {
        guard let idx = savedZones.firstIndex(where: { $0.id == zone.id }) else { return }
        savedZones[idx].label = label.isEmpty ? zone.label : label
        saveZones()
    }

    private func reindexZones() {
        let sorted = savedZones.sorted { $0.sortOrder < $1.sortOrder }
        for (i, zone) in sorted.enumerated() {
            if let idx = savedZones.firstIndex(where: { $0.id == zone.id }) {
                savedZones[idx].sortOrder = i
            }
        }
    }
}
