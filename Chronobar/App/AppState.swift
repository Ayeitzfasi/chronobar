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
    /// The prayer times layer's settings, with the organisation's values over the person's. A change to a
    /// setting the profile locks goes straight back; any other change is saved as the person's own (never
    /// the locked values), and a new method or Asr choice drops the times worked out with the old one.
    @Published var prayerSettings = PrayerSettings() {
        didSet { prayerSettingsDidChange(from: oldValue) }
    }
    /// What the organisation's configuration profile sets, read once at launch. Its values are already in
    /// `savedZones` and `prayerSettings`; the views read this to show what is locked.
    let managed: ManagedSettings

    private let persistence: PersistenceService
    private let prayerCache = PrayerTimesCache()
    private let now: () -> Date
    private let settingsWindow = SingleWindow()
    private let mainWindow = SingleWindow()
    /// The one timer, set for the base zone's next daylight-saving change.
    private var titleTimer: Timer?
    private var titleTimerZoneIdentifier: String?
    private var systemObservers: [(center: NotificationCenter, token: NSObjectProtocol)] = []
    /// True only while `init` sets the loaded prayer settings. The published property's `didSet` runs even
    /// there, so `prayerSettingsDidChange` checks this and saves nothing: a launch writes no prayer key (CB-19).
    private var isApplyingLaunchSettings = false

    var effectiveDate: Date {
        isUsingNow ? now() : selectedDate
    }

    var baseZone: SavedTimeZone? {
        savedZones.first(where: { $0.isBaseZone }) ?? savedZones.first
    }

    var conversionResults: [TimeConversionResult] {
        TimeZoneService.convert(date: effectiveDate, zones: savedZones)
    }

    /// The next 12 months of daylight-saving changes and shifting gaps for the saved locations, from the
    /// time shown, measured from the base. Worked out when asked, from Foundation's time zone data.
    var comingChanges: [ComingChange] {
        guard let base = baseZone else { return [] }
        let zones = orderedZones
        let outlook = DaylightSavingService.outlook(base: base, others: zones, from: effectiveDate)
        return DaylightSavingWording.comingChanges(outlook, base: base, others: zones, isLive: isUsingNow)
    }

    /// `persistence` and `now` are injectable so tests and screenshots use their own store and a fixed date.
    init(persistence: PersistenceService = PersistenceService(), now: @escaping () -> Date = { Date() }) {
        self.persistence = persistence
        self.now = now
        managed = persistence.loadManagedSettings()
        let loaded = persistence.loadZones()
        // The organisation's values over the person's.
        let merged = managed.merged(zones: loaded, prayer: persistence.loadPrayerSettings())
        // With no locations left (a first launch, or a profile removed that held them all), the default
        // places. A profile with locations never leaves the list empty.
        savedZones = merged.zones.isEmpty ? SavedTimeZone.defaults : merged.zones
        // Set without saving: the didSet runs here too, and the flag stops it writing the values just loaded.
        isApplyingLaunchSettings = true
        prayerSettings = merged.prayer
        isApplyingLaunchSettings = false
        // Saved only when something changed, so loading never rewrites a save (a 1.0 save stays as it was).
        if savedZones != loaded { persistence.saveZones(savedZones) }
        refreshMenuBarTitle()
        observeSystemChanges()
    }

    deinit {
        titleTimer?.invalidate()
        systemObservers.forEach { $0.center.removeObserver($0.token) }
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

    /// How long after `date` the title timer for the base zone `identifier` fires: a second after the zone's
    /// next daylight-saving change (`DaylightSavingService`), so the new abbreviation is already in force.
    /// Never less than a second, so a frozen test clock never sets a timer in the past. Nil when the zone
    /// has no change coming, or is unknown: then there is no timer.
    static func titleTimerDelay(forZone identifier: String, at date: Date) -> TimeInterval? {
        guard let change = DaylightSavingService.status(forIdentifier: identifier, at: date)?.nextChange else { return nil }
        return max(change.timeIntervalSince(date) + 1, 1)
    }

    /// When the title timer will fire, or nil when none is set. For the tests.
    var titleTimerFireDate: Date? { titleTimer?.fireDate }

    private func scheduleTitleTimer() {
        titleTimer?.invalidate()
        titleTimer = nil
        titleTimerZoneIdentifier = baseZone?.identifier
        // The delay is taken from the injected clock.
        guard let identifier = titleTimerZoneIdentifier,
              let delay = Self.titleTimerDelay(forZone: identifier, at: now()) else { return }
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

    // MARK: - Prayer times

    /// What the prayer layer shows for `zone` at `date` (the time a row shows), or nil while the layer is off.
    /// Each place's times are worked out once per day and settings (`PrayerTimesCache`); the views call this
    /// on their minute redraw, which only looks the times up and counts down. No timer of its own.
    func prayerOutlook(for zone: SavedTimeZone, at date: Date) -> PrayerOutlook? {
        guard prayerSettings.isEnabled else { return nil }
        return prayerCache.outlook(for: zone, at: date, settings: prayerSettings)
    }

    /// The method Automatic picks for `zone`, for its card to name. Nil while the layer is off, or when one
    /// method is set for every location (the settings already say which).
    func automaticPrayerMethod(for zone: SavedTimeZone) -> CalculationMethod? {
        guard prayerSettings.isEnabled, prayerSettings.method == .automatic else { return nil }
        return prayerSettings.calculationMethod(for: zone)
    }

    /// How many times Adhan has been asked, for the tests that check times are worked out once per day.
    var prayerCalculationCount: Int { prayerCache.calculationCount }

    private func prayerSettingsDidChange(from old: PrayerSettings) {
        // At launch the loaded values are already merged with the organisation's, and nothing is cached yet.
        guard !isApplyingLaunchSettings else { return }
        // A setting the organisation locks goes straight back. (Correct whether or not this runs again for it.)
        let allowed = managed.merged(zones: [], prayer: prayerSettings).prayer
        if allowed != prayerSettings { prayerSettings = allowed }
        guard prayerSettings != old else { return }
        persistence.savePrayerSettings(managed.personalPrayer(from: prayerSettings, saved: persistence.loadPrayerSettings()))
        if prayerSettings.method != old.method || prayerSettings.madhab != old.madhab {
            prayerCache.removeAll()
        }
    }

    func resetToNow() {
        selectedDate = Date()
        isUsingNow = true
    }

    /// Opens the settings window (Launch at Login and the prayer times layer), or brings the open one forward.
    /// Closing it frees it, and with it its hold on this AppState: see `SingleWindow`.
    func openSettings() {
        settingsWindow.show {
            makeWindow(title: "Chronobar Settings", size: SettingsView.size(for: managed),
                       styleMask: [.titled, .closable, .miniaturizable],
                       content: SettingsView().environmentObject(self))
        }
    }

    /// Opens the Chronobar window, or brings the one that exists forward (never a second).
    /// Closing it frees it and does not quit the app: see `SingleWindow`.
    func openMainWindow() {
        mainWindow.show {
            let window = makeWindow(title: "Chronobar", size: NSSize(width: 560, height: 680),
                                    styleMask: [.titled, .closable, .miniaturizable, .resizable],
                                    content: WorldClockWindowView().environmentObject(self))
            window.contentMinSize = NSSize(width: 460, height: 420)
            return window
        }
    }

    /// A centred window around a SwiftUI view. It is not released on close: `SingleWindow` lets go of it.
    private func makeWindow<Content: View>(title: String, size: NSSize, styleMask: NSWindow.StyleMask,
                                           content: Content) -> NSWindow {
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: styleMask,
                              backing: .buffered, defer: false)
        window.title = title
        window.contentView = NSHostingView(rootView: content)
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }

    /// The minute timeline for views that show the time: it ticks while the time shown is live and
    /// stops when a time has been picked, so "Now" (`resetToNow`) starts it again.
    var timelineSchedule: MinuteTimelineSchedule {
        MinuteTimelineSchedule(isLive: isUsingNow)
    }

    func saveZones() {
        persistence.saveZones(savedZones)
    }

    // MARK: - Zone Management

    /// True when a saved location is the same place: the same zone and name (`SavedTimeZone.isSamePlace`).
    func isSaved(identifier: String, label: String) -> Bool {
        savedZones.contains { $0.isSamePlace(identifier: identifier, label: label) }
    }

    /// Adds a location. A city from the list brings its country and coordinates; a bare IANA zone name has none.
    func addZone(identifier: String, label: String? = nil,
                 country: String? = nil, latitude: Double? = nil, longitude: Double? = nil) {
        let resolvedLabel = label ?? SavedTimeZone.defaultLabel(for: identifier)
        // Allow multiple entries for same identifier with different city labels (e.g. Mumbai + Hyderabad both = Asia/Kolkata)
        guard !isSaved(identifier: identifier, label: resolvedLabel) else { return }
        let nextOrder = (savedZones.map(\.sortOrder).max() ?? -1) + 1
        savedZones.append(SavedTimeZone(label: resolvedLabel, identifier: identifier, sortOrder: nextOrder,
                                        country: country, latitude: latitude, longitude: longitude))
        saveZones()
    }

    /// The saved locations in the order they are shown. `removeZones` and `moveZones` count positions in this order.
    var orderedZones: [SavedTimeZone] {
        savedZones.sorted { $0.sortOrder < $1.sortOrder }
    }

    /// True when the organisation's profile names one of its locations as the base: it cannot be changed here.
    /// Managed locations cannot be renamed or removed, so this holds for the whole session.
    var isBaseLocked: Bool {
        managed.lockedBase(in: savedZones) != nil
    }

    // MARK: - What the organisation's profile allows
    // The one place for the rule: the organisation's locations stay first, in its order, and cannot be renamed,
    // moved or removed. The window asks these to enable its controls; the changes below refuse the rest.

    /// One of the person's own locations: it can be renamed and removed. A managed one cannot.
    func canEdit(_ zone: SavedTimeZone?) -> Bool {
        guard let zone else { return false }
        return !zone.isManaged
    }

    /// Whether a move, as SwiftUI's `onMove` gives it (positions in `orderedZones`), keeps the organisation's
    /// locations first and in its order. A move that would shift a managed location, or put one of the
    /// person's own above one, is refused.
    func canMove(from source: IndexSet, to destination: Int) -> Bool {
        let sorted = orderedZones
        guard source.allSatisfy(sorted.indices.contains), (0...sorted.count).contains(destination) else { return false }
        let managedBefore = sorted.filter(\.isManaged).map(\.id)
        var moved = sorted
        moved.move(fromOffsets: source, toOffset: destination)
        return Array(moved.prefix(managedBefore.count).map(\.id)) == managedBefore
    }

    /// Removes the locations at `offsets`, except any the organisation manages.
    func removeZones(at offsets: IndexSet) {
        let sorted = orderedZones
        let ids = offsets.map { sorted[$0] }.filter(canEdit).map(\.id)
        guard !ids.isEmpty else { return }
        savedZones.removeAll { ids.contains($0.id) }
        reindexZones()
        saveZones()
    }

    /// Moves locations, as SwiftUI's `onMove` asks, unless `canMove` refuses it.
    func moveZones(from source: IndexSet, to destination: Int) {
        guard canMove(from: source, to: destination) else { return }
        var sorted = orderedZones
        sorted.move(fromOffsets: source, toOffset: destination)
        for (i, zone) in sorted.enumerated() {
            if let idx = savedZones.firstIndex(where: { $0.id == zone.id }) {
                savedZones[idx].sortOrder = i
            }
        }
        saveZones()
    }

    /// Makes `zone` the base, unless the organisation's profile sets the base.
    func setBaseZone(_ zone: SavedTimeZone) {
        guard !isBaseLocked else { return }
        for i in savedZones.indices {
            savedZones[i].isBaseZone = savedZones[i].id == zone.id
        }
        saveZones()
    }

    /// Renames one of the person's own locations. A managed location keeps the organisation's name.
    func updateLabel(_ zone: SavedTimeZone, label: String) {
        guard let idx = savedZones.firstIndex(where: { $0.id == zone.id }), canEdit(savedZones[idx]) else { return }
        savedZones[idx].label = label.isEmpty ? zone.label : label
        saveZones()
    }

    private func reindexZones() {
        for (i, zone) in orderedZones.enumerated() {
            if let idx = savedZones.firstIndex(where: { $0.id == zone.id }) {
                savedZones[idx].sortOrder = i
            }
        }
    }
}
