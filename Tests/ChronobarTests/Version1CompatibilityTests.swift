import Foundation
import Testing
@testable import Chronobar

/// Chronobar 1.0 saves its zones as `JSONEncoder().encode([SavedTimeZone])` with default settings,
/// as Data under the UserDefaults key "chronobar.savedZones". `Fixtures/v1-saved-zones.json` is that
/// output. Both the key and the file are written out literally here, so a rename in the code fails the test.
/// The fixture's exact bytes go into an in-memory store under that key and come back through
/// PersistenceService's own decoding.
@Suite("Zones saved by 1.0")
@MainActor
struct Version1CompatibilityTests {
    private let version1Key = "chronobar.savedZones"

    private func fixtureData() throws -> Data {
        let url = try #require(Bundle.module.url(forResource: "v1-saved-zones", withExtension: "json", subdirectory: "Fixtures"))
        return try Data(contentsOf: url)
    }

    /// A store holding the fixture under the 1.0 key, as it would be after a 1.0 launch.
    private func storeWithFixture() throws -> (store: TestSupport.InMemoryStore, saved: Data) {
        let store = TestSupport.InMemoryStore()
        let saved = try fixtureData()
        store.setData(saved, forKey: version1Key)
        return (store, saved)
    }

    @Test("the persistence key is the one 1.0 used")
    func keyIsUnchanged() {
        #expect(PersistenceService.zonesKey == version1Key)
    }

    @Test("PersistenceService loads a 1.0 save unchanged")
    func persistenceLoadsFixture() throws {
        let (store, _) = try storeWithFixture()

        let zones = PersistenceService(store: store).loadZones().zones
        #expect(zones.map(\.label) == ["Dubai", "Hyderabad", "London", "Toronto", "Mumbai"])
        #expect(zones.map(\.identifier) == ["Asia/Dubai", "Asia/Kolkata", "Europe/London", "America/Toronto", "Asia/Kolkata"])
        #expect(zones.map(\.sortOrder) == [0, 1, 2, 3, 4])
        #expect(zones.map(\.isBaseZone) == [true, false, false, false, false])
        #expect(zones.first?.id == UUID(uuidString: "6F1D5E2A-3B7C-4D8E-9A10-2C4B6D8E0F11"))
    }

    @Test("AppState starts from a 1.0 save and does not replace it with the defaults")
    func appStateLoadsFixture() throws {
        let (store, saved) = try storeWithFixture()

        let state = TestSupport.makeState(store: store)
        #expect(state.savedZones.count == 5)
        #expect(state.baseZone?.label == "Dubai")
        #expect(state.conversionResults.map(\.zone.label) == ["Dubai", "Hyderabad", "London", "Toronto", "Mumbai"])
        // Loading must not rewrite the save.
        #expect(store.data(forKey: version1Key) == saved)
    }

    @Test("the fixture is what 1.0's encoder writes: the same JSON as encoding the same zones today")
    func fixtureMatchesEncoderOutput() throws {
        let zones = try JSONDecoder().decode([SavedTimeZone].self, from: fixtureData())
        let reencoded = try JSONEncoder().encode(zones)
        let original = try JSONSerialization.jsonObject(with: fixtureData()) as? [[String: Any]]
        let again = try JSONSerialization.jsonObject(with: reencoded) as? [[String: Any]]
        #expect(original?.count == again?.count)
        #expect(NSArray(array: original ?? []).isEqual(to: again ?? []))
        #expect(Set(original?.first?.keys.map { $0 } ?? []) == ["id", "label", "identifier", "sortOrder", "isBaseZone"])
    }

    @Test("a 1.0 save survives a change made in this version and is still readable as 1.0 wrote it")
    func roundTripKeepsFormat() throws {
        let (store, _) = try storeWithFixture()

        let state = TestSupport.makeState(store: store)
        state.setBaseZone(state.savedZones[2])

        let data = try #require(store.data(forKey: version1Key))
        let keys = try #require((try JSONSerialization.jsonObject(with: data) as? [[String: Any]])?.first?.keys)
        #expect(Set(keys) == ["id", "label", "identifier", "sortOrder", "isBaseZone"])
    }
}
