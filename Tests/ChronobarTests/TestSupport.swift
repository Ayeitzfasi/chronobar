import Foundation
@testable import Chronobar

enum TestSupport {
    /// 23:30 UTC on Sunday 14 March 2027. US daylight saving began at 07:00 UTC that day and
    /// Europe's has not begun, so Toronto is on UTC-4 and London on UTC+0.
    static let fixedDate = Date(timeIntervalSince1970: 1_805_067_000)

    /// The repository's root folder (this file is at Tests/ChronobarTests/TestSupport.swift).
    static let repositoryRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    /// A UTC instant from an ISO 8601 string such as "2027-03-28T01:00:00Z".
    static func utc(_ text: String) -> Date {
        ISO8601DateFormatter().date(from: text)!
    }

    /// Runs the main run loop for `seconds`, where SwiftUI's timers and notifications are delivered.
    /// For tests that must see the app react without a real event loop.
    @MainActor
    static func runMainLoop(for seconds: Double, step: Double = 0.01) {
        let end = Date().addingTimeInterval(seconds)
        while Date() < end { RunLoop.current.run(until: Date().addingTimeInterval(step)) }
    }

    /// A store that keeps its data in memory, so a test never touches UserDefaults and writes nothing to disk.
    /// (A UserDefaults suite cannot be used here: the preferences daemon writes a plist for it into
    /// ~/Library/Preferences, after the test has finished, and it cannot be cleaned up reliably.)
    ///
    /// `managed` stands in for a configuration profile: like UserDefaults, its values win when read and are
    /// reported as forced. `values` are the person's own, as plain values (`set(_:forKey:)` writes there).
    final class InMemoryStore: DataStore {
        private var values: [String: Any]
        private let managed: [String: Any]
        /// Every key written (`setData` or `set`, a removal included), in order, so a test can see what was saved.
        private(set) var writtenKeys: [String] = []

        init(_ values: [String: Any] = [:], managed: [String: Any] = [:]) {
            self.values = values
            self.managed = managed
        }

        func data(forKey key: String) -> Data? { object(forKey: key) as? Data }
        func setData(_ data: Data, forKey key: String) { values[key] = data; writtenKeys.append(key) }
        func bool(forKey key: String) -> Bool { object(forKey: key) as? Bool ?? false }
        func string(forKey key: String) -> String? { object(forKey: key) as? String }
        func set(_ value: Any?, forKey key: String) { values[key] = value; writtenKeys.append(key) }
        /// True when the person's own values hold `key` (a removed key is gone).
        func hasValue(forKey key: String) -> Bool { values[key] != nil }
        func object(forKey key: String) -> Any? { managed[key] ?? values[key] }
        func objectIsForced(forKey key: String) -> Bool { managed[key] != nil }
    }

    /// An AppState on its own store and a fixed clock. `savedZones` are saved first, as an earlier launch would have.
    @MainActor
    static func makeState(store: InMemoryStore, savedZones: [SavedTimeZone]? = nil, now: Date = fixedDate) -> AppState {
        let persistence = PersistenceService(store: store)
        if let savedZones { persistence.saveZones(savedZones) }
        return AppState(persistence: persistence, now: { now })
    }

    /// What `store` holds as saved locations, read the way the next launch would read them.
    @MainActor
    static func savedZones(in store: InMemoryStore) -> [SavedTimeZone] {
        PersistenceService(store: store).loadZones().zones
    }

    /// A saved zone. With coordinates it is a place as the city list saves one (the prayer layer reads them).
    static func zone(_ label: String, _ identifier: String, order: Int, base: Bool = false, country: String? = nil,
                     latitude: Double? = nil, longitude: Double? = nil) -> SavedTimeZone {
        SavedTimeZone(label: label, identifier: identifier, sortOrder: order, isBaseZone: base, country: country,
                      latitude: latitude, longitude: longitude)
    }

    /// The Gregorian calendar in `identifier`'s zone: the one zone-calendar builder for the tests.
    static func calendar(_ identifier: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: identifier)!
        return calendar
    }

    /// A local wall-clock time in `identifier`'s zone.
    static func local(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0, in identifier: String) -> Date {
        calendar(identifier).date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    /// Hour and minute of a formatted short time such as "1:30 PM" or "13:30", read back in `identifier`'s zone.
    /// Reading it back keeps the tests independent of the Mac's 12 or 24 hour setting and language.
    static func hourAndMinute(of formattedTime: String, in identifier: String) -> (hour: Int, minute: Int)? {
        guard let zone = TimeZone(identifier: identifier),
              let parsed = TimeZoneService.shortTimeFormatter(in: zone).date(from: formattedTime) else { return nil }
        let parts = calendar(identifier).dateComponents([.hour, .minute], from: parsed)
        guard let hour = parts.hour, let minute = parts.minute else { return nil }
        return (hour, minute)
    }
}
