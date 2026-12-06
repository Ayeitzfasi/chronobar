import Foundation

class PersistenceService {
    static let zonesKey = "chronobar.savedZones"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadZones() -> [SavedTimeZone] {
        guard let data = defaults.data(forKey: Self.zonesKey),
              let zones = try? JSONDecoder().decode([SavedTimeZone].self, from: data)
        else { return [] }
        return zones
    }

    func saveZones(_ zones: [SavedTimeZone]) {
        guard let data = try? JSONEncoder().encode(zones) else { return }
        defaults.set(data, forKey: Self.zonesKey)
    }
}
