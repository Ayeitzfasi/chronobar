import Foundation
import Testing
@testable import Chronobar

/// AppState tests run against an in-memory store made for each test: no UserDefaults, nothing written to disk.
@Suite("AppState zone management")
@MainActor
struct AppStateTests {
    @MainActor private struct Fixture {
        let store: TestSupport.InMemoryStore
        let state: AppState

        init(zones: [SavedTimeZone]? = nil) {
            store = TestSupport.InMemoryStore()
            state = TestSupport.makeState(store: store, savedZones: zones)
        }

        /// What is saved right now, read the way the next launch would read it.
        var saved: [SavedTimeZone] { TestSupport.savedZones(in: store) }
        var labelsInOrder: [String] { state.savedZones.sorted { $0.sortOrder < $1.sortOrder }.map(\.label) }
        func zone(_ label: String) -> SavedTimeZone { state.savedZones.first { $0.label == label }! }
    }

    @Test("a first launch starts with the default zones and saves them")
    func firstLaunch() {
        let f = Fixture()
        #expect(f.state.savedZones.map(\.label) == ["Dubai", "Hyderabad", "London", "Toronto"])
        #expect(f.saved == f.state.savedZones)
    }

    @Test("saved zones are loaded, not replaced by the defaults")
    func loadsSavedZones() {
        let f = Fixture(zones: [TestSupport.zone("Tokyo", "Asia/Tokyo", order: 0, base: true)])
        #expect(f.state.savedZones.map(\.label) == ["Tokyo"])
    }

    @Test("adding a zone appends it with the next sortOrder, labelled from the identifier, and saves")
    func addZone() {
        let f = Fixture()
        f.state.addZone(identifier: "America/Argentina/Buenos_Aires")
        let added = f.state.savedZones.last
        #expect(added?.label == "Buenos Aires")
        #expect(added?.identifier == "America/Argentina/Buenos_Aires")
        #expect(added?.sortOrder == 4)
        #expect(added?.isBaseZone == false)
        #expect(f.saved == f.state.savedZones)
    }

    @Test("adding with a label uses the label")
    func addZoneWithLabel() {
        let f = Fixture()
        f.state.addZone(identifier: "Asia/Tokyo", label: "Osaka")
        #expect(f.state.savedZones.last?.label == "Osaka")
    }

    @Test("the same identifier and label is not added twice, but the same identifier with another label is")
    func addDuplicates() {
        let f = Fixture()
        f.state.addZone(identifier: "Asia/Kolkata", label: "Hyderabad")
        #expect(f.state.savedZones.count == 4)
        f.state.addZone(identifier: "Asia/Kolkata", label: "Mumbai")
        #expect(f.state.savedZones.count == 5)
        #expect(f.state.savedZones.last?.label == "Mumbai")
    }

    @Test("removing a zone drops it, closes the gap in sortOrder and saves")
    func removeZone() {
        let f = Fixture()
        f.state.removeZones(at: IndexSet([1]))   // Hyderabad
        #expect(f.labelsInOrder == ["Dubai", "London", "Toronto"])
        #expect(f.state.savedZones.map(\.sortOrder).sorted() == [0, 1, 2])
        #expect(f.saved == f.state.savedZones)
    }

    @Test("removing is by position in the sorted list, not in the stored array")
    func removeUsesSortedPosition() {
        let f = Fixture(zones: [
            TestSupport.zone("C", "Europe/London", order: 2),
            TestSupport.zone("A", "Asia/Dubai", order: 0, base: true),
            TestSupport.zone("B", "Asia/Tokyo", order: 1),
        ])
        f.state.removeZones(at: IndexSet([0]))   // first by sortOrder: A
        #expect(f.labelsInOrder == ["B", "C"])
    }

    @Test("removing the base zone leaves the first remaining zone as the base")
    func removeBaseZone() {
        let f = Fixture()
        f.state.removeZones(at: IndexSet([0]))   // Dubai
        #expect(f.state.baseZone?.label == "Hyderabad")
    }

    @Test("removing every zone leaves an empty list, saved, and no base zone")
    func removeAll() {
        let f = Fixture()
        f.state.removeZones(at: IndexSet(integersIn: 0..<4))
        #expect(f.state.savedZones.isEmpty)
        #expect(f.state.baseZone == nil)
        #expect(f.saved.isEmpty)
    }

    @Test("renaming changes only the label and saves")
    func rename() {
        let f = Fixture()
        let london = f.zone("London")
        f.state.updateLabel(london, label: "London HQ")
        let renamed = f.state.savedZones.first { $0.id == london.id }
        #expect(renamed?.label == "London HQ")
        #expect(renamed?.identifier == "Europe/London")
        #expect(renamed?.sortOrder == london.sortOrder)
        #expect(f.saved == f.state.savedZones)
    }

    @Test("renaming to an empty label keeps the old label")
    func renameToEmpty() {
        let f = Fixture()
        let london = f.zone("London")
        f.state.updateLabel(london, label: "")
        #expect(f.state.savedZones.first { $0.id == london.id }?.label == "London")
    }

    @Test("reordering renumbers sortOrder to match the new order and saves")
    func reorder() {
        let f = Fixture()
        // Move Dubai (position 0) to just before Toronto (offset 3), as List's onMove does.
        f.state.moveZones(from: IndexSet([0]), to: 3)
        #expect(f.labelsInOrder == ["Hyderabad", "London", "Dubai", "Toronto"])
        #expect(f.state.savedZones.map(\.sortOrder).sorted() == [0, 1, 2, 3])
        #expect(f.saved == f.state.savedZones)
    }

    @Test("moving a zone to the top")
    func reorderToTop() {
        let f = Fixture()
        f.state.moveZones(from: IndexSet([3]), to: 0)
        #expect(f.labelsInOrder == ["Toronto", "Dubai", "Hyderabad", "London"])
    }

    @Test("setting the base zone makes it the only base zone and saves")
    func setBaseZone() {
        let f = Fixture()
        f.state.setBaseZone(f.zone("London"))
        #expect(f.state.savedZones.filter(\.isBaseZone).map(\.label) == ["London"])
        #expect(f.state.baseZone?.label == "London")
        #expect(f.saved.filter(\.isBaseZone).map(\.label) == ["London"])
    }

    @Test("changes survive a restart: a new AppState on the same store sees them")
    func survivesRestart() {
        let f = Fixture()
        f.state.addZone(identifier: "Asia/Tokyo")
        f.state.setBaseZone(f.zone("Toronto"))
        f.state.updateLabel(f.zone("Dubai"), label: "DXB")

        let relaunched = AppState(persistence: PersistenceService(store: f.store))
        #expect(relaunched.savedZones == f.state.savedZones)
        #expect(relaunched.baseZone?.label == "Toronto")
        #expect(relaunched.savedZones.contains { $0.label == "DXB" })
    }

    @Test("with a store injected, the real user defaults are not written")
    func realDefaultsUntouched() {
        let before = UserDefaults.standard.data(forKey: PersistenceService.zonesKey)
        let f = Fixture()
        f.state.addZone(identifier: "Asia/Tokyo")
        #expect(UserDefaults.standard.data(forKey: PersistenceService.zonesKey) == before)
    }

    @Test("the time shown follows the injected clock until a time is picked")
    func effectiveDate() {
        let f = Fixture()
        #expect(f.state.isUsingNow)
        #expect(f.state.effectiveDate == TestSupport.fixedDate)

        let picked = TestSupport.fixedDate.addingTimeInterval(3 * 3600)
        f.state.selectedDate = picked
        f.state.isUsingNow = false
        #expect(f.state.effectiveDate == picked)

        f.state.resetToNow()
        #expect(f.state.isUsingNow)
        #expect(f.state.effectiveDate == TestSupport.fixedDate)
    }

    @Test("conversion results cover every saved zone, in order")
    func conversionResults() {
        let f = Fixture()
        #expect(f.state.conversionResults.map(\.zone.label) == ["Dubai", "Hyderabad", "London", "Toronto"])
    }

    // MARK: - The organisation's locations stay first (one rule, AppState's)

    @Test("managed locations cannot be edited or moved, and nothing moves above them")
    func managedStayFirst() {
        var managed = TestSupport.zone("HQ", "Europe/London", order: 0, base: true)
        managed.isManaged = true
        // Set after launch: without a profile, a launch drops saved managed locations.
        let f = Fixture()
        f.state.savedZones = [managed, TestSupport.zone("Dubai", "Asia/Dubai", order: 1),
                              TestSupport.zone("Tokyo", "Asia/Tokyo", order: 2)]
        #expect(f.labelsInOrder == ["HQ", "Dubai", "Tokyo"])
        #expect(!f.state.canEdit(f.zone("HQ")) && f.state.canEdit(f.zone("Dubai")) && !f.state.canEdit(nil))
        #expect(f.state.canMove(from: [2], to: 1), "the person's own swap places")
        #expect(!f.state.canMove(from: [1], to: 0), "nothing goes above a managed location")
        #expect(!f.state.canMove(from: [0], to: 2), "a managed location does not move")
        #expect(!f.state.canMove(from: [5], to: 0), "a position that does not exist")

        f.state.moveZones(from: [1], to: 0)
        f.state.removeZones(at: [0])
        f.state.updateLabel(f.zone("HQ"), label: "Office")
        #expect(f.labelsInOrder == ["HQ", "Dubai", "Tokyo"], "refused: moved, removed and renamed nothing")
        f.state.moveZones(from: [2], to: 1)
        #expect(f.labelsInOrder == ["HQ", "Tokyo", "Dubai"])
    }

    @Test("a place counts as saved by its zone and name together")
    func isSaved() {
        let f = Fixture()
        #expect(f.state.isSaved(identifier: "Asia/Kolkata", label: "Hyderabad"))
        #expect(!f.state.isSaved(identifier: "Asia/Kolkata", label: "Mumbai"))
        #expect(!f.state.isSaved(identifier: "Asia/Tokyo", label: "Hyderabad"))
    }

    // MARK: - When the saved locations cannot be written or read

    @Test("locations that cannot be encoded are reported, without their data, and the last good save is kept")
    func encodeFailureKeepsLastSave() throws {
        let store = TestSupport.InMemoryStore()
        var reports: [String] = []
        let persistence = PersistenceService(store: store, reportFailure: { reports.append($0) })
        let good = [TestSupport.zone("Kept Place", "Asia/Dubai", order: 0, base: true)]
        persistence.saveZones(good)
        #expect(reports.isEmpty)

        // JSON has no NaN, so a NaN coordinate cannot be encoded.
        let bad = [TestSupport.zone("Secret Place", "Europe/London", order: 0, latitude: .nan, longitude: 1)]
        persistence.saveZones(bad)
        #expect(persistence.loadZones() == .saved(good), "the last good save is kept")
        let report = try #require(reports.first)
        #expect(reports.count == 1)
        #expect(report.hasPrefix("Could not save the saved locations: EncodingError: "))
        #expect(!report.contains("Secret Place") && !report.contains("Europe/London"), "never the zone data")
    }

    // MARK: - A save that cannot be read is kept (CB-20)

    /// A made-up save with a place name and coordinates but no time zone, so it cannot be decoded.
    static let unreadable = Data("[{\"label\":\"Secret Place\",\"latitude\":51.5072,\"longitude\":-0.1276}]".utf8)
    /// A second, different unreadable save (a later launch's).
    static let otherUnreadable = Data("[{\"label\":\"Other Place\"}]".utf8)

    @Test("a save that cannot be read is reported in two lines, without its name or coordinates, and read as unreadable")
    func decodeFailureIsReported() throws {
        let store = TestSupport.InMemoryStore([PersistenceService.zonesKey: Self.unreadable])
        var reports: [String] = []
        let persistence = PersistenceService(store: store, reportFailure: { reports.append($0) })
        #expect(persistence.loadZones() == .unreadable)
        #expect(persistence.loadZones().zones.isEmpty, "callers that only want the list get none")
        let first = try #require(reports.first)
        #expect(first.hasPrefix("Could not read the saved locations: DecodingError: "))
        #expect(reports[1] == "Kept a copy of the unreadable saved locations under chronobar.savedZones.unreadable.")
        #expect(reports[3] == "The unreadable saved locations are already kept under chronobar.savedZones.unreadable.",
                "the second read finds the same bytes kept")
        for report in reports {
            #expect(!report.contains("\n"), "one line each")
            for secret in ["Secret Place", "51.5072", "-0.1276", "0.1276"] {
                #expect(!report.contains(secret), "never the zone data")
            }
        }

        // Nothing saved is not a failure, and keeps no copy.
        var none: [String] = []
        let empty = TestSupport.InMemoryStore()
        #expect(PersistenceService(store: empty, reportFailure: { none.append($0) }).loadZones() == .nothingSaved)
        #expect(none.isEmpty)
        #expect(empty.writtenKeys.isEmpty)
    }

    @Test("after a save that cannot be read, a launch shows the defaults, saves nothing over it and keeps a copy")
    func unreadableSaveIsKeptAtLaunch() {
        let store = TestSupport.InMemoryStore([PersistenceService.zonesKey: Self.unreadable])
        let state = TestSupport.makeState(store: store)
        #expect(state.savedZones.map(\.label) == SavedTimeZone.defaults.map(\.label))
        #expect(store.data(forKey: PersistenceService.zonesKey) == Self.unreadable, "nothing saved over it")
        #expect(store.data(forKey: PersistenceService.unreadableZonesKey) == Self.unreadable, "the original bytes")
        #expect(store.writtenKeys == [PersistenceService.unreadableZonesKey], "only the copy is written")
    }

    @Test("after an unreadable save, the person's first change saves the new list and the copy stays")
    func changeAfterUnreadableSaveKeepsCopy() {
        let store = TestSupport.InMemoryStore([PersistenceService.zonesKey: Self.unreadable])
        let state = TestSupport.makeState(store: store)
        state.addZone(identifier: "Asia/Tokyo", label: "Tokyo", country: "Japan", latitude: 35.6762, longitude: 139.6503)

        let saved = TestSupport.savedZones(in: store)
        #expect(saved == state.savedZones)
        #expect(saved.map(\.label) == SavedTimeZone.defaults.map(\.label) + ["Tokyo"])
        #expect(store.data(forKey: PersistenceService.unreadableZonesKey) == Self.unreadable, "the copy is still there")
        #expect(store.writtenKeys == [PersistenceService.unreadableZonesKey, PersistenceService.zonesKey])

        // The next launch reads the new list and leaves the copy alone.
        let relaunched = TestSupport.makeState(store: store)
        #expect(relaunched.savedZones == state.savedZones)
        #expect(store.data(forKey: PersistenceService.unreadableZonesKey) == Self.unreadable)
    }

    @Test("a second failed launch with different unreadable bytes keeps the first copy")
    func secondUnreadableSaveKeepsFirstCopy() {
        let store = TestSupport.InMemoryStore([PersistenceService.zonesKey: Self.unreadable])
        _ = TestSupport.makeState(store: store)
        store.setData(Self.otherUnreadable, forKey: PersistenceService.zonesKey)
        let writesBefore = store.writtenKeys.count

        var reports: [String] = []
        let state = AppState(persistence: PersistenceService(store: store, reportFailure: { reports.append($0) }),
                             now: { TestSupport.fixedDate })
        #expect(state.savedZones.map(\.label) == SavedTimeZone.defaults.map(\.label))
        #expect(store.data(forKey: PersistenceService.unreadableZonesKey) == Self.unreadable, "the first copy is kept")
        #expect(store.data(forKey: PersistenceService.zonesKey) == Self.otherUnreadable, "nothing saved over it")
        #expect(store.writtenKeys.count == writesBefore, "the second launch writes nothing")
        #expect(reports.last == "Kept the earlier copy under chronobar.savedZones.unreadable; this unreadable save was not copied over it.")
    }

    @Test("a new install starts from the defaults, saves them and writes no unreadable copy")
    func newInstallWritesNoCopy() {
        let store = TestSupport.InMemoryStore()
        let state = TestSupport.makeState(store: store)
        #expect(state.savedZones.map(\.label) == SavedTimeZone.defaults.map(\.label))
        #expect(TestSupport.savedZones(in: store) == state.savedZones)
        #expect(!store.hasValue(forKey: PersistenceService.unreadableZonesKey))
        #expect(store.writtenKeys == [PersistenceService.zonesKey])
    }

    @Test("a good save loads as before and writes no unreadable copy")
    func goodSaveWritesNoCopy() throws {
        let good = [TestSupport.zone("Tokyo", "Asia/Tokyo", order: 0, base: true, country: "Japan",
                                     latitude: 35.6762, longitude: 139.6503)]
        let store = TestSupport.InMemoryStore([PersistenceService.zonesKey: try JSONEncoder().encode(good)])
        let state = TestSupport.makeState(store: store)
        #expect(state.savedZones == good)
        #expect(!store.hasValue(forKey: PersistenceService.unreadableZonesKey))
        #expect(store.writtenKeys.isEmpty, "loading never rewrites a good save")
    }

    @Test("with an organisation's profile, an unreadable save shows the profile's locations and is not saved over")
    func unreadableSaveWithProfileIsKept() {
        let store = TestSupport.InMemoryStore([PersistenceService.zonesKey: Self.unreadable],
                                              managed: ManagedSettingsTests.profile)
        let state = TestSupport.makeState(store: store)
        #expect(state.orderedZones.map(\.label) == ["London", "New York", "Dubai"])
        #expect(store.data(forKey: PersistenceService.zonesKey) == Self.unreadable, "nothing saved over it")
        #expect(store.data(forKey: PersistenceService.unreadableZonesKey) == Self.unreadable)
        #expect(store.writtenKeys == [PersistenceService.unreadableZonesKey])
    }
}
