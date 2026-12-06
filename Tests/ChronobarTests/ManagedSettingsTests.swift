import Foundation
import Testing
@testable import Chronobar

/// Managed settings: what a configuration profile for `com.chronobar.app` presets. Every test uses plain
/// dictionaries for the profile's values and the person's own; no profile is installed on the Mac.
@Suite("Managed settings")
@MainActor
struct ManagedSettingsTests {
    // MARK: - Fixtures

    /// A profile's values, as macOS hands them over: plist arrays, dictionaries, strings, numbers and Bools.
    static let profile: [String: Any] = [
        ManagedSettings.locationsKey: [
            ["label": "London", "identifier": "Europe/London", "country": "United Kingdom",
             "latitude": 51.5074, "longitude": -0.1278],
            ["label": "New York", "identifier": "America/New_York", "country": "United States",
             "latitude": 40.7128, "longitude": -74.006],
            ["label": "Dubai", "identifier": "Asia/Dubai"],
        ],
        ManagedSettings.baseLocationKey: "London",
        ManagedSettings.prayerEnabledKey: true,
        ManagedSettings.prayerMethodKey: "ummAlQura",
        ManagedSettings.asrMethodKey: "hanafi",
    ]

    /// The person's own saved values, as plain values under the keys PersistenceService uses.
    static func personal(zones: [SavedTimeZone], enabled: Bool = false, method: String = "egyptian",
                         asr: String = "standard") throws -> [String: Any] {
        [PersistenceService.zonesKey: try JSONEncoder().encode(zones),
         PersistenceService.prayerEnabledKey: enabled,
         PersistenceService.prayerMethodKey: method,
         PersistenceService.prayerAsrKey: asr]
    }

    static let ownZones = [
        TestSupport.zone("Tokyo", "Asia/Tokyo", order: 0, base: true),
        TestSupport.zone("Dubai", "Asia/Dubai", order: 1),   // also in the profile
        TestSupport.zone("Sydney", "Australia/Sydney", order: 2),
    ]

    static func state(personal: [String: Any], managed: [String: Any]) -> (AppState, TestSupport.InMemoryStore) {
        let store = TestSupport.InMemoryStore(personal, managed: managed)
        return (TestSupport.makeState(store: store), store)
    }

    // MARK: - Reading a profile

    @Test("a profile's five keys are read from a plain dictionary")
    func readsProfile() throws {
        let managed = ManagedSettings(Self.profile)
        let locations = try #require(managed.locations)
        #expect(locations.map(\.label) == ["London", "New York", "Dubai"])
        #expect(locations.allSatisfy { $0.isManaged })
        #expect(locations[0].country == "United Kingdom")
        #expect(locations[0].latitude == 51.5074 && locations[0].longitude == -0.1278)
        #expect(locations[2].latitude == nil, "Dubai has no coordinates in the profile")
        #expect(managed.baseLocation == "London")
        #expect(managed.prayerEnabled == true)
        #expect(managed.prayerMethod == .fixed(.ummAlQura))
        #expect(managed.asrMethod == .hanafi)
    }

    @Test("an empty profile manages nothing")
    func emptyProfile() {
        #expect(ManagedSettings([:]).isEmpty)
        #expect(ManagedSettings([ManagedSettings.locationsKey: [[String: Any]]()]).locations == nil)
    }

    @Test("values the app cannot use are left out, so they lock nothing")
    func ignoresBadValues() {
        let managed = ManagedSettings([
            ManagedSettings.locationsKey: [
                ["label": "Nowhere", "identifier": "Mars/Olympus_Mons"],      // unknown zone
                ["label": "Paris"],                                            // no identifier
                ["identifier": "Asia/Tokyo"],                                  // no label: made from the zone
                ["label": "Half", "identifier": "Europe/Berlin", "latitude": 52.5],   // one coordinate
                ["identifier": "Asia/Tokyo"],                                  // a repeat
            ],
            ManagedSettings.baseLocationKey: "  ",
            ManagedSettings.prayerEnabledKey: "yes",
            ManagedSettings.prayerMethodKey: "other",
            ManagedSettings.asrMethodKey: "Hanafi",
        ])
        #expect(managed.locations?.map(\.label) == ["Tokyo", "Half"])
        #expect(managed.locations?[1].latitude == nil && managed.locations?[1].longitude == nil)
        #expect(managed.baseLocation == nil)
        #expect(managed.prayerEnabled == nil)
        #expect(managed.prayerMethod == nil)
        #expect(managed.asrMethod == nil)
    }

    // MARK: - The merge

    @Test("the merge puts the managed values over the person's")
    func mergeManagedWins() {
        let managed = ManagedSettings(Self.profile)
        var prayer = PrayerSettings()
        prayer.method = .fixed(.egyptian)
        let merged = managed.merged(zones: Self.ownZones, prayer: prayer)

        // The profile's locations first, then the person's own; their own Dubai gives way to the managed one.
        #expect(merged.zones.map(\.label) == ["London", "New York", "Dubai", "Tokyo", "Sydney"])
        #expect(merged.zones.map(\.isManaged) == [true, true, true, false, false])
        #expect(merged.zones.map(\.sortOrder) == [0, 1, 2, 3, 4])
        #expect(merged.zones.filter(\.isBaseZone).map(\.label) == ["London"], "the managed base wins over Tokyo")
        #expect(merged.prayer == PrayerSettings(isEnabled: true, method: .fixed(.ummAlQura), madhab: .hanafi))
    }

    @Test("with nothing managed, the person's values come back exactly as saved")
    func mergeNothingManaged() {
        let saved = [TestSupport.zone("B", "Asia/Tokyo", order: 5), TestSupport.zone("A", "Asia/Dubai", order: 2, base: true)]
        let prayer = PrayerSettings(isEnabled: true, method: .fixed(.karachi), madhab: .hanafi)
        let merged = ManagedSettings([:]).merged(zones: saved, prayer: prayer)
        #expect(merged.zones == saved)
        #expect(merged.prayer == prayer)
    }

    @Test("a managed prayer setting alone leaves the rest the person's")
    func mergeOneSetting() {
        let managed = ManagedSettings([ManagedSettings.prayerMethodKey: "qatar"])
        let merged = managed.merged(zones: Self.ownZones, prayer: PrayerSettings(isEnabled: true, method: .fixed(.karachi), madhab: .hanafi))
        #expect(merged.zones == Self.ownZones)
        #expect(merged.prayer == PrayerSettings(isEnabled: true, method: .fixed(.qatar), madhab: .hanafi))
        #expect(!managed.isPrayerEnabledLocked && managed.isPrayerMethodLocked && !managed.isAsrMethodLocked)
    }

    @Test("a person's own base stays theirs when the profile sets no base")
    func mergeKeepsOwnBase() {
        var values = Self.profile
        values[ManagedSettings.baseLocationKey] = nil
        let merged = ManagedSettings(values).merged(zones: Self.ownZones, prayer: PrayerSettings())
        #expect(merged.zones.filter(\.isBaseZone).map(\.label) == ["Tokyo"])
    }

    @Test("BaseLocation names a managed location by label, then identifier; the person's own never match")
    func baseMatching() {
        let zones = ManagedSettings(Self.profile).merged(zones: Self.ownZones, prayer: PrayerSettings()).zones
        #expect(ManagedSettings(baseLocation: "New York").lockedBase(in: zones)?.label == "New York")
        #expect(ManagedSettings(baseLocation: "Asia/Dubai").lockedBase(in: zones)?.label == "Dubai")
        #expect(ManagedSettings(baseLocation: "Tokyo").lockedBase(in: zones) == nil, "Tokyo is the person's own")
        #expect(ManagedSettings(baseLocation: "Asia/Tokyo").lockedBase(in: zones) == nil)
        #expect(ManagedSettings(baseLocation: "Atlantis").lockedBase(in: zones) == nil)

        // A person's own location named like a managed one's identifier does not take the base.
        var renamed = zones
        renamed[3].label = "Europe/London"
        let byIdentifier = ManagedSettings(baseLocation: "Europe/London").lockedBase(in: renamed)
        #expect(byIdentifier?.label == "London" && byIdentifier?.isManaged == true)
    }

    @Test("a list entry that is not a dictionary is skipped, not the whole list")
    func skipsBadEntries() {
        let managed = ManagedSettings([ManagedSettings.locationsKey: [
            "London", 42, ["label": "Dubai", "identifier": "Asia/Dubai"],
        ] as [Any]])
        #expect(managed.locations?.map(\.label) == ["Dubai"])
    }

    @Test("a boolean is not a coordinate")
    func booleanIsNotANumber() {
        let managed = ManagedSettings([ManagedSettings.locationsKey: [
            ["label": "A", "identifier": "Asia/Dubai", "latitude": true, "longitude": true],
            ["label": "B", "identifier": "Asia/Tokyo", "latitude": kCFBooleanTrue as Any, "longitude": NSNumber(value: false)],
            ["label": "C", "identifier": "Asia/Tokyo", "latitude": 35, "longitude": NSNumber(value: 139.69)],
        ]])
        let locations = managed.locations ?? []
        #expect(locations.map(\.label) == ["A", "B", "C"])
        #expect(locations[0].latitude == nil && locations[1].latitude == nil)
        #expect(locations[2].latitude == 35 && locations[2].longitude == 139.69, "integers and reals still count")
    }

    /// Profile locations whose coordinates are not finite or not on the globe, as a profile can carry them
    /// (`<real>nan</real>`, `<real>inf</real>`, `<real>500</real>`), and one good pair to show the rest still count.
    static let offGlobeProfile: [String: Any] = [ManagedSettings.locationsKey: [
        ["label": "NaN", "identifier": "Asia/Dubai", "latitude": Double.nan, "longitude": 55.27],
        ["label": "Plus infinity", "identifier": "Asia/Tokyo", "latitude": 35.68, "longitude": Double.infinity],
        ["label": "Minus infinity", "identifier": "Europe/Paris", "latitude": -Double.infinity, "longitude": 2.35],
        ["label": "Latitude 500", "identifier": "Europe/Berlin", "latitude": 500.0, "longitude": 13.4],
        ["label": "Good", "identifier": "Europe/London", "latitude": 51.5074, "longitude": -0.1278],
    ]]

    @Test("profile coordinates that are NaN, infinite or off the globe are dropped; the location stays")
    func offGlobeCoordinatesDropped() {
        let locations = ManagedSettings(Self.offGlobeProfile).locations ?? []
        #expect(locations.map(\.label) == ["NaN", "Plus infinity", "Minus infinity", "Latitude 500", "Good"])
        #expect(locations.prefix(4).allSatisfy { $0.latitude == nil && $0.longitude == nil })
        #expect(locations[4].latitude == 51.5074 && locations[4].longitude == -0.1278)
    }

    @Test("with such a profile installed, the person's changes to the zone list are still saved")
    func offGlobeProfileStillSaves() throws {
        let (state, store) = Self.state(personal: try Self.personal(zones: Self.ownZones), managed: Self.offGlobeProfile)
        state.addZone(identifier: "America/Toronto", label: "Toronto")
        state.updateLabel(try #require(state.orderedZones.first { $0.label == "Sydney" }), label: "Harbour")

        let saved = PersistenceService(store: store).loadZones().zones.sorted { $0.sortOrder < $1.sortOrder }
        #expect(saved.map(\.label) == ["NaN", "Plus infinity", "Minus infinity", "Latitude 500", "Good",
                                       "Tokyo", "Dubai", "Harbour", "Toronto"])
        #expect(saved.prefix(4).allSatisfy { $0.latitude == nil && $0.isManaged })
        #expect(TestSupport.makeState(store: store).orderedZones.map(\.label) == saved.map(\.label),
                "a restart reads the same list back")
    }

    @Test("with no base marked, the base stays the location the person had first")
    func implicitBaseKept() {
        let unmarked = Self.ownZones.map { zone -> SavedTimeZone in
            var zone = zone
            zone.isBaseZone = false
            return zone
        }
        var values = Self.profile
        values[ManagedSettings.baseLocationKey] = nil
        let merged = ManagedSettings(values).merged(zones: unmarked, prayer: PrayerSettings())
        #expect(merged.zones.filter(\.isBaseZone).map(\.label) == ["Tokyo"], "not London, now first in the list")
    }

    // MARK: - The loader and AppState

    @Test("the settings loader puts the profile over the person's saved values")
    func loaderMerges() throws {
        let (state, _) = Self.state(personal: try Self.personal(zones: Self.ownZones), managed: Self.profile)
        #expect(state.orderedZones.map(\.label) == ["London", "New York", "Dubai", "Tokyo", "Sydney"])
        #expect(state.baseZone?.label == "London")
        #expect(state.isBaseLocked)
        #expect(state.prayerSettings == PrayerSettings(isEnabled: true, method: .fixed(.ummAlQura), madhab: .hanafi))
    }

    @Test("a value under a managed key that no profile forces is ignored")
    func unforcedIgnored() throws {
        var personal = try Self.personal(zones: Self.ownZones)
        personal[ManagedSettings.prayerEnabledKey] = true    // as `defaults write` would leave it
        personal[ManagedSettings.locationsKey] = Self.profile[ManagedSettings.locationsKey]
        let (state, _) = Self.state(personal: personal, managed: [:])
        #expect(state.managed.isEmpty)
        #expect(state.orderedZones.map(\.label) == ["Tokyo", "Dubai", "Sydney"])
        #expect(state.prayerSettings.isEnabled == false)
    }

    @Test("a first launch with managed locations gets the organisation's, not the defaults")
    func firstLaunchManaged() {
        let (state, _) = Self.state(personal: [:], managed: Self.profile)
        #expect(state.orderedZones.map(\.label) == ["London", "New York", "Dubai"])
    }

    @Test("a managed location cannot be removed, renamed or moved; the person's own can")
    func managedLocationsLocked() throws {
        let (state, _) = Self.state(personal: try Self.personal(zones: Self.ownZones), managed: Self.profile)
        let london = state.orderedZones[0]

        state.removeZones(at: IndexSet(integer: 0))
        state.updateLabel(london, label: "HQ")
        state.moveZones(from: IndexSet(integer: 0), to: 3)
        state.moveZones(from: IndexSet(integer: 3), to: 0)    // Tokyo above the managed ones
        #expect(state.orderedZones.map(\.label) == ["London", "New York", "Dubai", "Tokyo", "Sydney"])

        state.moveZones(from: IndexSet(integer: 4), to: 3)    // Sydney above Tokyo: both the person's own
        state.updateLabel(state.orderedZones[3], label: "Harbour")
        state.removeZones(at: IndexSet(integer: 4))
        #expect(state.orderedZones.map(\.label) == ["London", "New York", "Dubai", "Harbour"])
    }

    @Test("a managed base cannot be changed; without one the person picks any location")
    func baseLock() throws {
        let (locked, _) = Self.state(personal: try Self.personal(zones: Self.ownZones), managed: Self.profile)
        locked.setBaseZone(locked.orderedZones[3])
        #expect(locked.baseZone?.label == "London")

        var values = Self.profile
        values[ManagedSettings.baseLocationKey] = nil
        let (open, store) = Self.state(personal: try Self.personal(zones: Self.ownZones), managed: values)
        #expect(!open.isBaseLocked)
        open.setBaseZone(open.orderedZones[1])     // a managed location can be the person's base
        #expect(open.baseZone?.label == "New York")
        let relaunched = TestSupport.makeState(store: store)
        #expect(relaunched.baseZone?.label == "New York", "the choice survives a restart")
    }

    @Test("renaming, removing or adding the person's own locations never moves or lifts the base lock")
    func baseLockHoldsAllSession() throws {
        let (state, _) = Self.state(personal: try Self.personal(zones: Self.ownZones), managed: Self.profile)
        let london = try #require(state.baseZone)
        #expect(london.isManaged && state.isBaseLocked)

        state.updateLabel(state.orderedZones[3], label: "Europe/London")     // Tokyo renamed to London's zone
        state.addZone(identifier: "Europe/London", label: "London Office")
        #expect(state.isBaseLocked && state.baseZone?.id == london.id)
        state.removeZones(at: IndexSet(integer: 3))
        #expect(state.isBaseLocked && state.baseZone?.id == london.id)

        // A BaseLocation that names only one of the person's own locations locks nothing.
        let (open, _) = Self.state(personal: try Self.personal(zones: Self.ownZones),
                                   managed: [ManagedSettings.baseLocationKey: "Sydney"])
        #expect(!open.isBaseLocked && open.baseZone?.label == "Tokyo")
        open.updateLabel(open.orderedZones[2], label: "Sydney Harbour")
        open.setBaseZone(open.orderedZones[1])
        #expect(open.baseZone?.label == "Dubai")
    }

    @Test("removing the profile gives back the person's own copy of a managed location and their base")
    func removalRestoresOwn() throws {
        var own = Self.ownZones
        own[0].isBaseZone = false
        own[2].isBaseZone = true     // Sydney, the last, is the person's base
        let store = TestSupport.InMemoryStore(try Self.personal(zones: own), managed: Self.profile)
        let managed = TestSupport.makeState(store: store)
        #expect(managed.baseZone?.label == "London")
        let dubaiID = try #require(managed.orderedZones.first { $0.label == "Dubai" }).id
        #expect(dubaiID == own[1].id, "the managed Dubai keeps the id of the person's own")

        let after = TestSupport.makeState(store: TestSupport.InMemoryStore(Self.savedValues(of: store)))
        #expect(after.orderedZones.map(\.label) == ["Dubai", "Tokyo", "Sydney"])
        #expect(after.orderedZones.map(\.sortOrder) == [0, 1, 2])
        #expect(after.orderedZones.allSatisfy { !$0.isManaged && !$0.replacesOwnLocation && !$0.isPersonalBase })
        #expect(after.baseZone?.label == "Sydney", "their own base comes back")
        #expect(after.orderedZones[0].id == dubaiID)
    }

    @Test("removing a profile that held every location gives the default places, not an empty list")
    func removalWithNothingLeft() {
        let store = TestSupport.InMemoryStore([:], managed: Self.profile)
        #expect(TestSupport.makeState(store: store).orderedZones.count == 3)
        let after = TestSupport.makeState(store: TestSupport.InMemoryStore(Self.savedValues(of: store)))
        #expect(after.orderedZones.map(\.label) == SavedTimeZone.defaults.map(\.label))
    }

    /// The person's saved values in `store`, without the profile: as the Mac has them once the profile is removed.
    static func savedValues(of store: TestSupport.InMemoryStore) -> [String: Any] {
        var personal: [String: Any] = [:]
        for key in [PersistenceService.zonesKey, PersistenceService.prayerEnabledKey,
                    PersistenceService.prayerMethodKey, PersistenceService.prayerAsrKey] {
            personal[key] = store.object(forKey: key)
        }
        return personal
    }

    @Test("a locked prayer setting goes back, and the organisation's value is never saved as the person's")
    func prayerLock() throws {
        let managed: [String: Any] = [ManagedSettings.prayerEnabledKey: true]
        let (state, store) = Self.state(personal: try Self.personal(zones: Self.ownZones, enabled: false), managed: managed)
        #expect(state.prayerSettings.isEnabled)

        state.prayerSettings.isEnabled = false
        #expect(state.prayerSettings.isEnabled, "locked: it goes straight back")

        state.prayerSettings.method = .fixed(.turkey)      // not locked: changed and saved
        #expect(state.prayerSettings.method == .fixed(.turkey))
        let saved = PersistenceService(store: store).loadPrayerSettings()
        #expect(saved.method == .fixed(.turkey))
        #expect(saved.isEnabled == false, "the person's own choice is kept under the profile's")
    }

    @Test("managed locations keep their ids across launches and go when the profile is removed")
    func relaunchAndRemoval() throws {
        let store = TestSupport.InMemoryStore(try Self.personal(zones: Self.ownZones, enabled: false), managed: Self.profile)
        let first = TestSupport.makeState(store: store)
        let ids = first.orderedZones.prefix(3).map(\.id)
        #expect(TestSupport.makeState(store: store).orderedZones.prefix(3).map(\.id) == ids)

        // The same saved values with no profile: the person's own list, base and prayer settings come back.
        // London and New York go; Dubai stays, as the person had their own Dubai before the profile.
        let (after, _) = Self.state(personal: Self.savedValues(of: store), managed: [:])
        #expect(after.orderedZones.map(\.label) == ["Dubai", "Tokyo", "Sydney"])
        #expect(after.orderedZones.filter(\.isManaged).isEmpty)
        #expect(after.baseZone?.label == "Tokyo")
        #expect(after.prayerSettings == PrayerSettings(isEnabled: false, method: .fixed(.egyptian), madhab: .shafi))
    }

    @Test("a managed location is saved with isManaged; the person's own keep 1.0's keys")
    func savedKeys() throws {
        let (_, store) = Self.state(personal: try Self.personal(zones: Self.ownZones), managed: Self.profile)
        let data = try #require(store.data(forKey: PersistenceService.zonesKey))
        let saved = try #require(try JSONSerialization.jsonObject(with: data) as? [[String: Any]])
        #expect(saved[0]["isManaged"] as? Bool == true)
        #expect(saved[0]["replacesOwnLocation"] == nil, "London was never the person's")
        #expect(saved[2]["replacesOwnLocation"] as? Bool == true, "the managed Dubai replaced the person's own")
        #expect(saved[3]["isPersonalBase"] as? Bool == true, "Tokyo, the person's base under the locked London")
        #expect(saved[4]["isManaged"] == nil)
        #expect(Set(saved[4].keys) == ["id", "label", "identifier", "sortOrder", "isBaseZone"])
    }

    @Test("the sample profile in docs/ passes the reader: four locations, a base and the prayer layer")
    func sampleProfile() throws {
        let url = TestSupport.repositoryRoot.appendingPathComponent("docs/managed-settings.mobileconfig")
        let plist = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil)
        let payloads = try #require((plist as? [String: Any])?["PayloadContent"] as? [[String: Any]])
        let settings = try #require(payloads.first { $0["PayloadType"] as? String == "com.chronobar.app" })
        let managed = ManagedSettings(settings)
        #expect(managed.locations?.count == 4)
        #expect(managed.locations?.allSatisfy { $0.latitude != nil } == true)
        #expect(managed.baseLocation != nil)
        #expect(managed.lockedBase(in: managed.locations ?? []) != nil)
        #expect(managed.prayerEnabled == true)
        #expect(managed.prayerMethod != nil)
        #expect(managed.asrMethod != nil)
    }
}
