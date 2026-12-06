import Foundation
@testable import Chronobar

enum TestSupport {
    /// 23:30 UTC on Sunday 14 March 2027. US daylight saving began at 07:00 UTC that day and
    /// Europe's has not begun, so Toronto is on UTC-4 and London on UTC+0.
    static let fixedDate = Date(timeIntervalSince1970: 1_805_067_000)

    /// A UserDefaults suite of its own, so no test touches the real user defaults.
    /// `cleanup` removes it.
    struct TestDefaults {
        let suiteName = "com.chronobar.tests.\(UUID().uuidString)"
        let defaults: UserDefaults

        init() {
            defaults = UserDefaults(suiteName: suiteName)!
        }

        func cleanup() {
            defaults.removePersistentDomain(forName: suiteName)
            // That empties the suite but leaves its plist file in ~/Library/Preferences. Remove the file too.
            let preferences = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("Preferences/\(suiteName).plist")
            try? FileManager.default.removeItem(at: preferences)
        }
    }

    /// An AppState on its own store and a fixed clock. `savedZones` are saved first, as an earlier launch would have.
    @MainActor
    static func makeState(store: TestDefaults, savedZones: [SavedTimeZone]? = nil, now: Date = fixedDate) -> AppState {
        let persistence = PersistenceService(defaults: store.defaults)
        if let savedZones { persistence.saveZones(savedZones) }
        return AppState(persistence: persistence, now: { now })
    }

    static func zone(_ label: String, _ identifier: String, order: Int, base: Bool = false) -> SavedTimeZone {
        SavedTimeZone(label: label, identifier: identifier, sortOrder: order, isBaseZone: base)
    }

    /// Hour and minute of a formatted short time such as "1:30 PM" or "13:30", read back in `identifier`'s zone.
    /// Reading it back keeps the tests independent of the Mac's 12 or 24 hour setting and language.
    static func hourAndMinute(of formattedTime: String, in identifier: String) -> (hour: Int, minute: Int)? {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        formatter.timeZone = TimeZone(identifier: identifier)
        guard let parsed = formatter.date(from: formattedTime) else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: identifier)!
        let parts = calendar.dateComponents([.hour, .minute], from: parsed)
        guard let hour = parts.hour, let minute = parts.minute else { return nil }
        return (hour, minute)
    }
}
