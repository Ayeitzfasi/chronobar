import Foundation
import os

/// Where saved data lives: UserDefaults in the app, an in-memory store in the tests.
/// UserDefaults already has every one of these, so it conforms as it is.
protocol DataStore {
    func data(forKey key: String) -> Data?
    func setData(_ data: Data, forKey key: String)
    /// False when nothing is saved under `key`.
    func bool(forKey key: String) -> Bool
    func string(forKey key: String) -> String?
    func set(_ value: Any?, forKey key: String)
    /// Any value, for the organisation's keys (a profile's arrays, dictionaries and numbers).
    func object(forKey key: String) -> Any?
    /// True when a configuration profile sets `key`, so the person cannot change it.
    func objectIsForced(forKey key: String) -> Bool
}

extension UserDefaults: DataStore {
    func setData(_ data: Data, forKey key: String) {
        set(data, forKey: key)
    }
}

/// What `PersistenceService.loadZones` found: the saved locations, nothing saved (a new install), or a save
/// it could not read. A launch saves the default places over "nothing saved", never over "could not read".
enum ZonesLoad: Equatable {
    case saved([SavedTimeZone])
    case nothingSaved
    case unreadable

    /// The locations, or none for nothing saved and for a save that could not be read.
    var zones: [SavedTimeZone] {
        if case .saved(let zones) = self { return zones }
        return []
    }
}

class PersistenceService {
    static let zonesKey = "chronobar.savedZones"
    /// A copy of a `zonesKey` value that could not be read, as it was, so a later save cannot lose it (CB-20).
    /// Written once and never overwritten: the first copy is the one most likely to be the person's real list.
    static let unreadableZonesKey = "chronobar.savedZones.unreadable"
    /// The prayer times layer's settings, one plain value each (a Bool and two strings), so each can be
    /// read and set on its own. They can show a person's religious practice: they stay in the app's
    /// sandbox container and never leave the Mac (`docs/privacy.md`).
    static let prayerEnabledKey = "chronobar.prayer.enabled"
    /// The method setting: "automatic" or a method name (`PrayerMethodChoice.savedValue`).
    static let prayerMethodKey = "chronobar.prayer.methodChoice"
    static let prayerAsrKey = "chronobar.prayer.asr"
    /// Where 2.0.0 before CB-15 saved the method, read only when `prayerMethodKey` is missing, never written,
    /// and removed when `prayerMethodKey` is saved. That version saved the method with every prayer setting, so "muslimWorldLeague" there may be
    /// the old default the person never changed, and is read as Automatic; any other method was picked
    /// and is kept. (A person who picked Muslim World League then cannot be told apart, and picks it again.)
    static let earlierPrayerMethodKey = "chronobar.prayer.method"

    private let store: DataStore
    /// Where a failure to read or write the saved locations is reported: the unified log by default.
    private let reportFailure: (String) -> Void

    /// `reportFailure` is injectable so a test can see what would be logged; nil logs to the unified log.
    init(store: DataStore = UserDefaults.standard, reportFailure: ((String) -> Void)? = nil) {
        self.store = store
        self.reportFailure = reportFailure ?? Self.log
    }

    /// The unified log, under the app's bundle id and the category "persistence". Chronobar wrote nothing to
    /// it before; Console.app or `log show` reads it.
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.chronobar.app", category: "persistence")

    /// Private, so only this file's fixed messages (`failureMessage`, `unreadableCopyMessage`), which hold no
    /// place name or coordinates, reach the log in public.
    private static func log(_ message: String) {
        logger.error("\(message, privacy: .public)")
    }

    /// The error's type and its description, and nothing else: never the zones themselves, whose names
    /// and coordinates are the person's. A coding error's description is a fixed sentence with no data in it.
    static func failureMessage(_ action: String, _ error: Error) -> String {
        "Could not \(action) the saved locations: \(type(of: error)): \(error.localizedDescription)"
    }

    /// What happened to a save that could not be read, in one fixed line that names the key and nothing from the save.
    static func unreadableCopyMessage(_ outcome: UnreadableCopy) -> String {
        switch outcome {
        case .copied: return "Kept a copy of the unreadable saved locations under \(unreadableZonesKey)."
        case .alreadyKept: return "The unreadable saved locations are already kept under \(unreadableZonesKey)."
        case .earlierCopyKept: return "Kept the earlier copy under \(unreadableZonesKey); this unreadable save was not copied over it."
        }
    }

    /// What `keepUnreadable` did with a save that could not be read.
    enum UnreadableCopy {
        case copied, alreadyKept, earlierCopyKept
    }

    /// The saved locations, nothing saved, or a save that could not be read. Before it returns "could not
    /// read", the unreadable data is copied to `unreadableZonesKey` (unless a copy is already there), so
    /// nothing saved later can lose it. Both the failure and the copy are reported, without the data.
    func loadZones() -> ZonesLoad {
        guard let data = store.data(forKey: Self.zonesKey) else { return .nothingSaved }
        do {
            return .saved(try JSONDecoder().decode([SavedTimeZone].self, from: data))
        } catch {
            reportFailure(Self.failureMessage("read", error))
            reportFailure(Self.unreadableCopyMessage(keepUnreadable(data)))
            return .unreadable
        }
    }

    /// Copies `data` to `unreadableZonesKey` when that key is empty. A copy already there is never overwritten:
    /// the first is the one most likely to be the person's real list.
    private func keepUnreadable(_ data: Data) -> UnreadableCopy {
        guard let kept = store.data(forKey: Self.unreadableZonesKey) else {
            store.setData(data, forKey: Self.unreadableZonesKey)
            return .copied
        }
        return kept == data ? .alreadyKept : .earlierCopyKept
    }

    /// Saves the locations. If they cannot be encoded the failure is reported and the last good save is kept.
    func saveZones(_ zones: [SavedTimeZone]) {
        do {
            store.setData(try JSONEncoder().encode(zones), forKey: Self.zonesKey)
        } catch {
            reportFailure(Self.failureMessage("save", error))
        }
    }

    /// The saved prayer settings. Anything missing, or a value the app does not offer, gives the default.
    func loadPrayerSettings() -> PrayerSettings {
        var settings = PrayerSettings()
        settings.isEnabled = store.bool(forKey: Self.prayerEnabledKey)
        if let raw = store.string(forKey: Self.prayerMethodKey) {
            if let choice = PrayerMethodChoice(savedValue: raw) { settings.method = choice }
        } else if let raw = store.string(forKey: Self.earlierPrayerMethodKey),
                  let method = CalculationMethod(savedValue: raw), method != .muslimWorldLeague {
            settings.method = .fixed(method)
        }
        if let raw = store.string(forKey: Self.prayerAsrKey), let madhab = Madhab(savedValue: raw) {
            settings.madhab = madhab
        }
        return settings
    }

    func savePrayerSettings(_ settings: PrayerSettings) {
        store.set(settings.isEnabled, forKey: Self.prayerEnabledKey)
        store.set(settings.method.savedValue, forKey: Self.prayerMethodKey)
        // The new key now decides, so the old one is never read again: remove it rather than keep it.
        store.set(nil, forKey: Self.earlierPrayerMethodKey)
        store.set(settings.madhab.savedValue, forKey: Self.prayerAsrKey)
    }

    /// The organisation's values: each of `ManagedSettings.keys` that a configuration profile forces.
    /// A value written under one of those keys by hand (`defaults write`) is not forced and is ignored,
    /// so only a profile can lock a setting.
    func loadManagedSettings() -> ManagedSettings {
        var values: [String: Any] = [:]
        for key in ManagedSettings.keys where store.objectIsForced(forKey: key) {
            values[key] = store.object(forKey: key)
        }
        return ManagedSettings(values)
    }
}
