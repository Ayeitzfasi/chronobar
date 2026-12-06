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
}

extension UserDefaults: DataStore {
    func setData(_ data: Data, forKey key: String) {
        set(data, forKey: key)
    }
}

class PersistenceService {
    static let zonesKey = "chronobar.savedZones"
    /// The prayer times layer's settings, one plain value each (a Bool and two strings), so each can be
    /// read and set on its own.
    static let prayerEnabledKey = "chronobar.prayer.enabled"
    static let prayerMethodKey = "chronobar.prayer.method"
    static let prayerAsrKey = "chronobar.prayer.asr"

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
        if let raw = store.string(forKey: Self.prayerMethodKey),
           let method = CalculationMethod(rawValue: raw), PrayerSettings.methods.contains(method) {
            settings.method = method
        }
        if let raw = store.string(forKey: Self.prayerAsrKey), let madhab = Madhab(savedValue: raw) {
            settings.madhab = madhab
        }
        return settings
    }

    func savePrayerSettings(_ settings: PrayerSettings) {
        store.set(settings.isEnabled, forKey: Self.prayerEnabledKey)
        store.set(settings.method.rawValue, forKey: Self.prayerMethodKey)
        store.set(settings.madhab.savedValue, forKey: Self.prayerAsrKey)
    }
}
