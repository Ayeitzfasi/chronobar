import Foundation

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

class PersistenceService {
    static let zonesKey = "chronobar.savedZones"
    /// The prayer times layer's settings, one plain value each (a Bool and two strings), so each can be
    /// read and set on its own. They can show a person's religious practice: they stay in the app's
    /// sandbox container and never leave the Mac (`docs/privacy.md`).
    static let prayerEnabledKey = "chronobar.prayer.enabled"
    /// The method setting: "automatic" or a method name (`PrayerMethodChoice.savedValue`).
    static let prayerMethodKey = "chronobar.prayer.methodChoice"
    static let prayerAsrKey = "chronobar.prayer.asr"
    /// Where 2.0.0 before CB-15 saved the method, read only when `prayerMethodKey` is missing and never
    /// written. That version saved the method with every prayer setting, so "muslimWorldLeague" there may be
    /// the old default the person never changed, and is read as Automatic; any other method was picked
    /// and is kept. (A person who picked Muslim World League then cannot be told apart, and picks it again.)
    static let earlierPrayerMethodKey = "chronobar.prayer.method"

    private let store: DataStore

    init(store: DataStore = UserDefaults.standard) {
        self.store = store
    }

    func loadZones() -> [SavedTimeZone] {
        guard let data = store.data(forKey: Self.zonesKey),
              let zones = try? JSONDecoder().decode([SavedTimeZone].self, from: data)
        else { return [] }
        return zones
    }

    func saveZones(_ zones: [SavedTimeZone]) {
        guard let data = try? JSONEncoder().encode(zones) else { return }
        store.setData(data, forKey: Self.zonesKey)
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
