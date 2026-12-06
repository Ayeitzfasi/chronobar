import Foundation
import Testing
@testable import Chronobar

/// AppState tests run against a UserDefaults suite made for each test, never the real user defaults.
@Suite("AppState zone management")
@MainActor
struct AppStateTests {
    private struct Fixture {
        let store: TestSupport.TestDefaults
        let state: AppState

        init(zones: [SavedTimeZone]? = nil) {
            store = TestSupport.TestDefaults()
            let persistence = PersistenceService(defaults: store.defaults)
            if let zones { persistence.saveZones(zones) }
            state = AppState(persistence: persistence, now: { TestSupport.fixedDate })
        }

        /// What is saved right now, read the way the next launch would read it.
        var saved: [SavedTimeZone] { PersistenceService(defaults: store.defaults).loadZones() }
        var labelsInOrder: [String] { state.savedZones.sorted { $0.sortOrder < $1.sortOrder }.map(\.label) }
        func zone(_ label: String) -> SavedTimeZone { state.savedZones.first { $0.label == label }! }
    }

    @Test("a first launch starts with the default zones and saves them")
    func firstLaunch() {
        let f = Fixture()
        defer { f.store.cleanup() }
        #expect(f.state.savedZones.map(\.label) == ["Dubai", "Hyderabad", "London", "Toronto"])
        #expect(f.saved == f.state.savedZones)
    }

    @Test("saved zones are loaded, not replaced by the defaults")
    func loadsSavedZones() {
        let f = Fixture(zones: [TestSupport.zone("Tokyo", "Asia/Tokyo", order: 0, base: true)])
        defer { f.store.cleanup() }
        #expect(f.state.savedZones.map(\.label) == ["Tokyo"])
    }

    @Test("adding a zone appends it with the next sortOrder, labelled from the identifier, and saves")
    func addZone() {
        let f = Fixture()
        defer { f.store.cleanup() }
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
        defer { f.store.cleanup() }
        f.state.addZone(identifier: "Asia/Tokyo", label: "Osaka")
        #expect(f.state.savedZones.last?.label == "Osaka")
    }

    @Test("the same identifier and label is not added twice, but the same identifier with another label is")
    func addDuplicates() {
        let f = Fixture()
        defer { f.store.cleanup() }
        f.state.addZone(identifier: "Asia/Kolkata", label: "Hyderabad")
        #expect(f.state.savedZones.count == 4)
        f.state.addZone(identifier: "Asia/Kolkata", label: "Mumbai")
        #expect(f.state.savedZones.count == 5)
        #expect(f.state.savedZones.last?.label == "Mumbai")
    }

    @Test("removing a zone drops it, closes the gap in sortOrder and saves")
    func removeZone() {
        let f = Fixture()
        defer { f.store.cleanup() }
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
        defer { f.store.cleanup() }
        f.state.removeZones(at: IndexSet([0]))   // first by sortOrder: A
        #expect(f.labelsInOrder == ["B", "C"])
    }

    @Test("removing the base zone leaves the first remaining zone as the base")
    func removeBaseZone() {
        let f = Fixture()
        defer { f.store.cleanup() }
        f.state.removeZones(at: IndexSet([0]))   // Dubai
        #expect(f.state.baseZone?.label == "Hyderabad")
    }

    @Test("removing every zone leaves an empty list, saved, and no base zone")
    func removeAll() {
        let f = Fixture()
        defer { f.store.cleanup() }
        f.state.removeZones(at: IndexSet(integersIn: 0..<4))
        #expect(f.state.savedZones.isEmpty)
        #expect(f.state.baseZone == nil)
        #expect(f.saved.isEmpty)
    }

    @Test("renaming changes only the label and saves")
    func rename() {
        let f = Fixture()
        defer { f.store.cleanup() }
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
        defer { f.store.cleanup() }
        let london = f.zone("London")
        f.state.updateLabel(london, label: "")
        #expect(f.state.savedZones.first { $0.id == london.id }?.label == "London")
    }

    @Test("reordering renumbers sortOrder to match the new order and saves")
    func reorder() {
        let f = Fixture()
        defer { f.store.cleanup() }
        // Move Dubai (position 0) to just before Toronto (offset 3), as List's onMove does.
        f.state.moveZones(from: IndexSet([0]), to: 3)
        #expect(f.labelsInOrder == ["Hyderabad", "London", "Dubai", "Toronto"])
        #expect(f.state.savedZones.map(\.sortOrder).sorted() == [0, 1, 2, 3])
        #expect(f.saved == f.state.savedZones)
    }

    @Test("moving a zone to the top")
    func reorderToTop() {
        let f = Fixture()
        defer { f.store.cleanup() }
        f.state.moveZones(from: IndexSet([3]), to: 0)
        #expect(f.labelsInOrder == ["Toronto", "Dubai", "Hyderabad", "London"])
    }

    @Test("setting the base zone makes it the only base zone and saves")
    func setBaseZone() {
        let f = Fixture()
        defer { f.store.cleanup() }
        f.state.setBaseZone(f.zone("London"))
        #expect(f.state.savedZones.filter(\.isBaseZone).map(\.label) == ["London"])
        #expect(f.state.baseZone?.label == "London")
        #expect(f.saved.filter(\.isBaseZone).map(\.label) == ["London"])
    }

    @Test("changes survive a restart: a new AppState on the same store sees them")
    func survivesRestart() {
        let f = Fixture()
        defer { f.store.cleanup() }
        f.state.addZone(identifier: "Asia/Tokyo")
        f.state.setBaseZone(f.zone("Toronto"))
        f.state.updateLabel(f.zone("Dubai"), label: "DXB")

        let relaunched = AppState(persistence: PersistenceService(defaults: f.store.defaults))
        #expect(relaunched.savedZones == f.state.savedZones)
        #expect(relaunched.baseZone?.label == "Toronto")
        #expect(relaunched.savedZones.contains { $0.label == "DXB" })
    }

    @Test("the real user defaults are not written")
    func realDefaultsUntouched() {
        let before = UserDefaults.standard.data(forKey: PersistenceService.zonesKey)
        let f = Fixture()
        defer { f.store.cleanup() }
        f.state.addZone(identifier: "Asia/Tokyo")
        #expect(UserDefaults.standard.data(forKey: PersistenceService.zonesKey) == before)
    }

    @Test("the time shown follows the injected clock until a time is picked")
    func effectiveDate() {
        let f = Fixture()
        defer { f.store.cleanup() }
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
        defer { f.store.cleanup() }
        #expect(f.state.conversionResults.map(\.zone.label) == ["Dubai", "Hyderabad", "London", "Toronto"])
    }
}
