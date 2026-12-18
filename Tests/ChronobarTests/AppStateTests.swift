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
        try #require(reports.count == 4, "the failure and the copy, for each of the two reads")
        let first = try #require(reports.first)
        #expect(first.hasPrefix("Could not read the saved locations: DecodingError: "))
        #expect(reports[1] == "Kept a copy of the unreadable saved locations under chronobar.savedZones.unreadable.")
        #expect(reports[3] == "The unreadable saved locations are already kept; nothing new was copied.",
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

    /// A third unreadable save, different from both others.
    static let thirdUnreadable = Data("[{\"label\":\"Third Place\"}]".utf8)

    /// A launch with `value` saved under `chronobar.savedZones` that cannot be read. Returns what it reported,
    /// which keys it wrote and the app's state. `UnreadableSaveNoticeTests` launches this way too.
    @discardableResult
    static func failedLaunch(_ store: TestSupport.InMemoryStore, saved value: Data)
        -> (reports: [String], written: [String], state: AppState) {
        store.setData(value, forKey: PersistenceService.zonesKey)
        let writesBefore = store.writtenKeys.count
        var reports: [String] = []
        let state = AppState(persistence: PersistenceService(store: store, reportFailure: { reports.append($0) }),
                             now: { TestSupport.fixedDate })
        #expect(state.savedZones.map(\.label) == SavedTimeZone.defaults.map(\.label))
        #expect(store.data(forKey: PersistenceService.zonesKey) == value, "nothing saved over it")
        return (reports, Array(store.writtenKeys.dropFirst(writesBefore)), state)
    }

    @Test("A then B: a later, different unreadable save is kept as the latest copy, and the first copy stays")
    func secondUnreadableSaveIsKeptAsLatest() {
        let store = TestSupport.InMemoryStore()
        _ = Self.failedLaunch(store, saved: Self.unreadable)
        let second = Self.failedLaunch(store, saved: Self.otherUnreadable)
        #expect(store.data(forKey: PersistenceService.unreadableZonesKey) == Self.unreadable, "the first copy is kept")
        #expect(store.data(forKey: PersistenceService.latestUnreadableZonesKey) == Self.otherUnreadable)
        #expect(second.written == [PersistenceService.latestUnreadableZonesKey], "only the latest copy is written")
        #expect(second.reports.last == "Kept the first copy under chronobar.savedZones.unreadable and this different unreadable save under chronobar.savedZones.unreadable.latest.")
    }

    @Test("A then B then C: the first copy and the newest are kept, never more than two")
    func thirdUnreadableSaveReplacesLatest() {
        let store = TestSupport.InMemoryStore()
        _ = Self.failedLaunch(store, saved: Self.unreadable)
        _ = Self.failedLaunch(store, saved: Self.otherUnreadable)
        let third = Self.failedLaunch(store, saved: Self.thirdUnreadable)
        #expect(store.data(forKey: PersistenceService.unreadableZonesKey) == Self.unreadable)
        #expect(store.data(forKey: PersistenceService.latestUnreadableZonesKey) == Self.thirdUnreadable)
        #expect(third.written == [PersistenceService.latestUnreadableZonesKey])
        #expect(Set(store.writtenKeys) == [PersistenceService.zonesKey, PersistenceService.unreadableZonesKey,
                                           PersistenceService.latestUnreadableZonesKey], "no third copy key")
    }

    @Test("a repeat of a kept unreadable save copies nothing new")
    func repeatedUnreadableSaveCopiesNothing() {
        let store = TestSupport.InMemoryStore()
        _ = Self.failedLaunch(store, saved: Self.unreadable)
        let repeatOfFirst = Self.failedLaunch(store, saved: Self.unreadable)
        #expect(repeatOfFirst.written.isEmpty)
        #expect(!store.hasValue(forKey: PersistenceService.latestUnreadableZonesKey))
        #expect(repeatOfFirst.reports.last == "The unreadable saved locations are already kept; nothing new was copied.")

        _ = Self.failedLaunch(store, saved: Self.otherUnreadable)
        let repeatOfLatest = Self.failedLaunch(store, saved: Self.otherUnreadable)
        #expect(repeatOfLatest.written.isEmpty, "equal to the latest copy: nothing new")
        let repeatOfFirstAgain = Self.failedLaunch(store, saved: Self.unreadable)
        #expect(repeatOfFirstAgain.written.isEmpty, "equal to the first copy: the latest is not replaced by it")
        #expect(store.data(forKey: PersistenceService.latestUnreadableZonesKey) == Self.otherUnreadable)
    }

    @Test("a saved value that is not data at all is unreadable too: kept, copied as it is, and not saved over")
    func nonDataSaveIsKept() throws {
        let store = TestSupport.InMemoryStore([PersistenceService.zonesKey: "Secret Place"])
        var reports: [String] = []
        let state = AppState(persistence: PersistenceService(store: store, reportFailure: { reports.append($0) }),
                             now: { TestSupport.fixedDate })
        #expect(state.savedZones.map(\.label) == SavedTimeZone.defaults.map(\.label))
        #expect(store.string(forKey: PersistenceService.zonesKey) == "Secret Place", "nothing saved over it")
        #expect(store.string(forKey: PersistenceService.unreadableZonesKey) == "Secret Place", "copied as it is")
        #expect(store.writtenKeys == [PersistenceService.unreadableZonesKey])
        try #require(reports.count == 2)
        #expect(reports[0].hasPrefix("Could not read the saved locations: NotData: "))
        #expect(reports.allSatisfy { !$0.contains("Secret Place") }, "never the saved value")
    }

    @Test("a first copy that holds a value of another type is not overwritten; the new save goes to the latest copy")
    func copyOfAnotherTypeIsKept() {
        let store = TestSupport.InMemoryStore([PersistenceService.zonesKey: Self.unreadable,
                                               PersistenceService.unreadableZonesKey: "an earlier copy"])
        _ = TestSupport.makeState(store: store)
        #expect(store.string(forKey: PersistenceService.unreadableZonesKey) == "an earlier copy")
        #expect(store.data(forKey: PersistenceService.latestUnreadableZonesKey) == Self.unreadable)
        #expect(store.data(forKey: PersistenceService.zonesKey) == Self.unreadable)
        #expect(store.writtenKeys == [PersistenceService.latestUnreadableZonesKey])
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
