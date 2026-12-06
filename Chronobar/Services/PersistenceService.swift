import Foundation

/// Where saved data lives: UserDefaults in the app, an in-memory store in the tests.
protocol DataStore {
    func data(forKey key: String) -> Data?
    func setData(_ data: Data, forKey key: String)
}

extension UserDefaults: DataStore {
    func setData(_ data: Data, forKey key: String) {
        set(data, forKey: key)
    }
}

class PersistenceService {
    static let zonesKey = "chronobar.savedZones"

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
}
