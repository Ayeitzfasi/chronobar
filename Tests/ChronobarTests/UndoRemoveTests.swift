import AppKit
import Combine
import Foundation
import SwiftUI
import Testing
@testable import Chronobar

/// Undo on Remove (CB-10): a removed location comes back with Command-Z or the window's Undo control, and
/// Shift-Command-Z removes it again. Each test runs on its own in-memory store, at `TestSupport.fixedDate`
/// (23:30 UTC on 14 March 2027), with its own undo manager standing in for the window's.
@Suite("Undo on Remove")
@MainActor
struct UndoRemoveTests {
    @MainActor private struct Fixture {
        let store: TestSupport.InMemoryStore
        let state: AppState
        /// The window's undo manager, grouped by hand. In the app a group opens when an event registers
        /// something and the run loop closes it, so a change that registers nothing (add, rename, set base,
        /// move) leaves no group; these tests call those directly, with no group around them.
        let undo = UndoManager()

        init(zones: [SavedTimeZone]? = nil, managed: [String: Any] = [:]) {
            store = TestSupport.InMemoryStore([:], managed: managed)
            state = TestSupport.makeState(store: store, savedZones: zones)
            undo.groupsByEvent = false
        }

        /// What is saved right now, read the way the next launch would read it.
        var saved: [SavedTimeZone] { TestSupport.savedZones(in: store) }
        var labelsInOrder: [String] { state.orderedZones.map(\.label) }

        /// Removes the location named `label`, by its place in the order shown, as the window does: one click
        /// or key press, so one undo group.
        func remove(_ label: String) {
            let position = state.orderedZones.firstIndex { $0.label == label }!
            undo.beginUndoGrouping()
            state.removeZones(at: IndexSet(integer: position), undoManager: undo)
            undo.endUndoGrouping()
        }

        /// Registers something else on the same undo manager, on top of the remove, as a name's typing would be.
        func registerTyping() {
            undo.beginUndoGrouping()
            undo.registerUndo(withTarget: state) { _ in }
            undo.setActionName("Typing")
            undo.endUndoGrouping()
        }
    }

    /// Four places from the city list, with country and coordinates, Dubai the base.
    private static let places = [
        TestSupport.zone("Dubai", "Asia/Dubai", order: 0, base: true, country: "United Arab Emirates",
                         latitude: 25.2048, longitude: 55.2708),
        TestSupport.zone("Hyderabad", "Asia/Kolkata", order: 1, country: "India", latitude: 17.385, longitude: 78.4867),
        TestSupport.zone("London", "Europe/London", order: 2, country: "United Kingdom",
                         latitude: 51.5074, longitude: -0.1278),
        TestSupport.zone("Toronto", "America/Toronto", order: 3, country: "Canada", latitude: 43.6532, longitude: -79.3832),
    ]

    @Test("remove, then undo: the list, its order, the base and what is saved are as before the remove")
    func removeThenUndo() {
        let f = Fixture(zones: Self.places)
        let before = f.state.savedZones
        let savedBefore = f.saved

        f.remove("London")
        #expect(f.labelsInOrder == ["Dubai", "Hyderabad", "Toronto"])
        #expect(f.undo.undoMenuItemTitle == "Undo Remove London")

        f.undo.undo()
        #expect(f.state.savedZones == before)
        #expect(f.labelsInOrder == ["Dubai", "Hyderabad", "London", "Toronto"])
        #expect(f.state.baseZone?.label == "Dubai")
        let london = f.state.savedZones.first { $0.label == "London" }
        #expect(london == Self.places[2])   // same id, name, zone, country and coordinates
        #expect(f.saved == savedBefore)
    }

    @Test("remove, undo, redo: the location is gone again, and saved that way")
    func removeUndoRedo() {
        let f = Fixture(zones: Self.places)
        f.remove("Hyderabad")
        let afterRemove = f.state.savedZones

        f.undo.undo()
        #expect(f.undo.redoMenuItemTitle == "Redo Remove Hyderabad")
        f.undo.redo()
        #expect(f.state.savedZones == afterRemove)
        #expect(f.labelsInOrder == ["Dubai", "London", "Toronto"])
        #expect(f.saved == afterRemove)

        // And it can be undone again.
        f.undo.undo()
        #expect(f.labelsInOrder == ["Dubai", "Hyderabad", "London", "Toronto"])
    }

    @Test("remove the base, undo: it is the base again, as long as no other base was chosen since")
    func removeBaseThenUndo() {
        let f = Fixture(zones: Self.places)
        f.remove("Dubai")
        // As before undo existed: no location is marked as the base, and the first one stands in.
        #expect(f.state.savedZones.filter(\.isBaseZone).isEmpty)
        #expect(f.state.baseZone?.label == "Hyderabad")

        f.undo.undo()
        #expect(f.state.baseZone?.label == "Dubai")
        #expect(f.state.savedZones.filter(\.isBaseZone).map(\.label) == ["Dubai"])
        #expect(f.saved == f.state.savedZones)
        #expect(f.labelsInOrder == ["Dubai", "Hyderabad", "London", "Toronto"])
    }

    @Test("remove the base, choose another, undo: the location comes back, and the chosen base stays the base")
    func removeBaseChooseAnotherThenUndo() {
        let f = Fixture(zones: Self.places)
        f.remove("Dubai")
        f.state.setBaseZone(f.state.savedZones.first { $0.label == "London" }!)

        f.undo.undo()
        #expect(f.labelsInOrder == ["Dubai", "Hyderabad", "London", "Toronto"])
        #expect(f.state.savedZones.filter(\.isBaseZone).map(\.label) == ["London"])
        #expect(f.saved == f.state.savedZones)
    }

    @Test("remove, add the same place again, undo: the list does not change")
    func removeAddAgainThenUndo() {
        let f = Fixture(zones: Self.places)
        f.remove("London")
        f.state.addZone(identifier: "Europe/London", label: "London", country: "United Kingdom",
                        latitude: 51.5074, longitude: -0.1278)
        let afterAdd = f.state.savedZones
        let savedAfterAdd = f.saved

        f.undo.undo()
        #expect(f.state.savedZones == afterAdd)
        #expect(f.labelsInOrder == ["Dubai", "Hyderabad", "Toronto", "London"])
        #expect(f.saved == savedAfterAdd)
    }

    @Test("a managed location cannot be removed, so no undo is registered")
    func managedRegistersNoUndo() throws {
        let profile: [String: Any] = [ManagedSettings.locationsKey: [["label": "London", "identifier": "Europe/London"]]]
        let f = Fixture(zones: [TestSupport.zone("Tokyo", "Asia/Tokyo", order: 0, base: true)], managed: profile)
        #expect(f.labelsInOrder == ["London", "Tokyo"])

        // Straight to AppState, with no undo group around it, as the run loop opens none when nothing registers.
        let removed = f.state.removeZones(at: IndexSet(integer: 0), undoManager: f.undo)
        #expect(removed.isEmpty)
        #expect(f.labelsInOrder == ["London", "Tokyo"])
        #expect(!f.undo.canUndo)
    }

    @Test("undo puts the location back below the organisation's locations, at its own place")
    func undoKeepsManagedFirst() {
        let profile: [String: Any] = [ManagedSettings.locationsKey: [["label": "London", "identifier": "Europe/London"]]]
        let f = Fixture(zones: [TestSupport.zone("Tokyo", "Asia/Tokyo", order: 0, base: true),
                                TestSupport.zone("Sydney", "Australia/Sydney", order: 1)], managed: profile)
        f.remove("Tokyo")
        f.undo.undo()
        #expect(f.labelsInOrder == ["London", "Tokyo", "Sydney"])
    }

    @Test("after a reorder, undo puts back the stored order too, so the stand-in base and the save are as before")
    func undoAfterReorderKeepsStoredOrder() {
        // No base marked: the first location stored stands in as the base, whatever the order shown.
        let f = Fixture(zones: [TestSupport.zone("Dubai", "Asia/Dubai", order: 0),
                                TestSupport.zone("London", "Europe/London", order: 1),
                                TestSupport.zone("Toronto", "America/Toronto", order: 2)])
        f.state.moveZones(from: IndexSet(integer: 0), to: 3)   // shown: London, Toronto, Dubai
        let before = f.state.savedZones
        #expect(f.state.baseZone?.label == "Dubai")

        f.remove("Dubai")
        f.undo.undo()
        #expect(f.state.savedZones == before)
        #expect(f.state.baseZone?.label == "Dubai")
        #expect(f.saved == before)
    }

    @Test("a remove saves only the list, nothing to undo with: a relaunch keeps the remove")
    func undoDoesNotSurviveRelaunch() {
        let f = Fixture(zones: Self.places)
        let keysBefore = f.store.writtenKeys.count
        f.remove("London")
        // The only write is the list itself; the removed location lives only in the undo manager's memory.
        #expect(Array(f.store.writtenKeys.dropFirst(keysBefore)) == [PersistenceService.zonesKey])
        #expect(!f.saved.contains { $0.label == "London" })
        let relaunched = TestSupport.makeState(store: f.store)
        #expect(relaunched.orderedZones.map(\.label) == ["Dubai", "Hyderabad", "Toronto"])
    }

    @Test("remove two locations that are not next to each other at once, undo: both are back in place")
    func removeTwoThenUndo() {
        let f = Fixture(zones: Self.places)
        let before = f.state.savedZones
        f.undo.beginUndoGrouping()
        // 99 is past the end of the list and is ignored.
        let removed = f.state.removeZones(at: IndexSet([1, 3, 99]), undoManager: f.undo)
        f.undo.endUndoGrouping()
        #expect(removed.map(\.zone.label) == ["Hyderabad", "Toronto"])
        #expect(f.labelsInOrder == ["Dubai", "London"])
        #expect(f.undo.undoMenuItemTitle == "Undo Remove 2 Locations")

        f.undo.undo()
        #expect(f.state.savedZones == before)
        #expect(f.saved == before)
    }

    @Test("undo puts back only what is not in the list again: a re-added place stays, the other returns")
    func partialRestore() {
        let f = Fixture(zones: Self.places)
        f.undo.beginUndoGrouping()
        f.state.removeZones(at: IndexSet([1, 2]), undoManager: f.undo)   // Hyderabad and London
        f.undo.endUndoGrouping()
        f.state.addZone(identifier: "Asia/Kolkata", label: "Hyderabad")

        f.undo.undo()
        #expect(f.labelsInOrder == ["Dubai", "Toronto", "London", "Hyderabad"])   // London at its place, third
        #expect(f.saved == f.state.savedZones)
    }

    // MARK: - What the window selects after an undo

    /// Collects what `zonesRestored` sends while it is alive.
    @MainActor private final class RestoredLog {
        private(set) var sent: [[UUID]] = []
        private var subscription: AnyCancellable?
        init(_ state: AppState) { subscription = state.zonesRestored.sink { [unowned self] in sent.append($0) } }
    }

    @Test("an undo says which location came back, each time, and the window selects it, not its neighbour")
    func undoSelectsTheLocationItBringsBack() throws {
        let f = Fixture(zones: Self.places)
        let london = f.state.savedZones[2]
        let log = RestoredLog(f.state)

        f.remove("London")
        #expect(log.sent.isEmpty)
        f.undo.undo()   // Command-Z, or the Undo control, which undoes on the same undo manager
        #expect(log.sent == [[london.id]])
        let restored = try #require(log.sent.first)
        #expect(WorldClockWindowView.selectionAfterRestore(restored, in: f.state.orderedZones) == london.id)

        // Redo removes it again; the next undo brings it back and says so again.
        f.undo.redo()
        f.undo.undo()
        #expect(log.sent == [[london.id], [london.id]])
    }

    @Test("after an undo of several, the first of them in the order shown is selected; an undo that puts nothing back sends nothing")
    func selectionAfterRestoringSeveralOrNone() throws {
        let f = Fixture(zones: Self.places)
        let log = RestoredLog(f.state)
        f.undo.beginUndoGrouping()
        f.state.removeZones(at: IndexSet([3, 1]), undoManager: f.undo)   // Toronto and Hyderabad
        f.undo.endUndoGrouping()
        f.undo.undo()
        #expect(log.sent.count == 1)
        let restored = try #require(log.sent.first)
        #expect(WorldClockWindowView.selectionAfterRestore(restored.reversed(), in: f.state.orderedZones)
                == f.state.orderedZones[1].id)   // Hyderabad, above Toronto, whatever order the ids come in
        #expect(WorldClockWindowView.selectionAfterRestore([UUID()], in: f.state.orderedZones) == nil)

        // London removed, then added again: the undo leaves the list alone, so nothing new is selected.
        let g = Fixture(zones: Self.places)
        let quiet = RestoredLog(g.state)
        g.remove("London")
        g.state.addZone(identifier: "Europe/London", label: "London")
        g.undo.undo()
        #expect(quiet.sent.isEmpty)
    }

    // MARK: - The window's Undo control

    @Test("the Undo control shows while the list is as the remove left it, and not while a name is edited")
    func undoOfferVisibility() {
        let f = Fixture(zones: Self.places)
        let london = f.state.savedZones[2]
        f.remove("London")
        let offer = WorldClockWindowView.UndoOffer(zone: london, listAfterRemove: f.state.savedZones, actionName: "Remove London")

        #expect(WorldClockWindowView.visibleUndoOffer(offer, zones: f.state.savedZones, renamingID: nil) == offer)
        #expect(WorldClockWindowView.visibleUndoOffer(offer, zones: f.state.savedZones, renamingID: f.state.savedZones[0].id) == nil)
        #expect(WorldClockWindowView.visibleUndoOffer(nil, zones: f.state.savedZones, renamingID: nil) == nil)

        // Any change to the list ends the offer: a rename, a new base, an add, or the undo itself. Each is
        // checked on its own, from a fresh remove, so one cannot hide another.
        let changes: [(name: String, change: (Fixture) -> Void)] = [
            ("a rename", { $0.state.updateLabel($0.state.savedZones[1], label: "Hyderabad office") }),
            ("a new base", { $0.state.setBaseZone($0.state.savedZones[1]) }),
            ("an add", { $0.state.addZone(identifier: "Asia/Tokyo", label: "Tokyo") }),
            ("the undo itself", { $0.undo.undo() }),
        ]
        for (name, change) in changes {
            let g = Fixture(zones: Self.places)
            let removed = g.state.savedZones[2]
            g.remove("London")
            let standing = WorldClockWindowView.UndoOffer(zone: removed, listAfterRemove: g.state.savedZones,
                                                          actionName: "Remove London")
            #expect(WorldClockWindowView.visibleUndoOffer(standing, zones: g.state.savedZones, renamingID: nil) == standing,
                    "before \(name)")
            change(g)
            #expect(WorldClockWindowView.visibleUndoOffer(standing, zones: g.state.savedZones, renamingID: nil) == nil,
                    "after \(name)")
        }
    }

    @Test("a rename that is cancelled leaves the Undo offer: hidden while the name is edited, back after")
    func cancelledRenameKeepsUndoOffer() {
        let f = Fixture(zones: Self.places)
        let london = f.state.savedZones[2]
        f.remove("London")
        let offer = WorldClockWindowView.UndoOffer(zone: london, listAfterRemove: f.state.savedZones, actionName: "Remove London")
        let hyderabad = f.state.savedZones[1].id

        let renaming = WorldClockWindowView.startRename(hyderabad, undoOffer: offer)
        #expect(renaming.renamingID == hyderabad)
        #expect(WorldClockWindowView.visibleUndoOffer(renaming.undoOffer, zones: f.state.savedZones,
                                                      renamingID: renaming.renamingID) == nil)

        // Cancelled: nothing was renamed, so the list is as the remove left it and the offer is back.
        #expect(WorldClockWindowView.visibleUndoOffer(renaming.undoOffer, zones: f.state.savedZones, renamingID: nil) == offer)
        #expect(WorldClockWindowView.canUndo(offer, with: f.undo))
    }

    @Test("undoing ends the Undo control's offer; redoing brings it back with the remove")
    func undoOfferAfterUndoAndRedo() {
        let f = Fixture(zones: Self.places)
        let london = f.state.savedZones[2]
        f.remove("London")
        let offer = WorldClockWindowView.UndoOffer(zone: london, listAfterRemove: f.state.savedZones, actionName: "Remove London")

        f.undo.undo()
        #expect(WorldClockWindowView.visibleUndoOffer(offer, zones: f.state.savedZones, renamingID: nil) == nil)
        f.undo.redo()
        #expect(WorldClockWindowView.visibleUndoOffer(offer, zones: f.state.savedZones, renamingID: nil) == offer)
    }

    @Test("the Undo button undoes only its own remove, never something done on top of it")
    func undoButtonOnlyUndoesItsRemove() {
        let f = Fixture(zones: Self.places)
        let london = f.state.savedZones[2]
        f.remove("London")
        let offer = WorldClockWindowView.UndoOffer(zone: london, listAfterRemove: f.state.savedZones,
                                                   actionName: AppState.removeActionName(for: [
                                                       AppState.RemovedLocation(zone: london, position: 2, storedIndex: 2)]))
        #expect(offer.actionName == "Remove London")
        #expect(WorldClockWindowView.canUndo(offer, with: f.undo))

        // Something else registered on the same undo manager, as a name's typing would be.
        f.registerTyping()
        #expect(!WorldClockWindowView.canUndo(offer, with: f.undo))

        f.undo.undo()   // the typing
        #expect(WorldClockWindowView.canUndo(offer, with: f.undo))
        f.undo.undo()   // the remove
        #expect(!WorldClockWindowView.canUndo(offer, with: f.undo))
        #expect(f.labelsInOrder == ["Dubai", "Hyderabad", "London", "Toronto"])
    }

    @Test("an Undo click that finds something else on top undoes nothing and says so, until the list next changes")
    func refusedUndoSaysSo() {
        let f = Fixture(zones: Self.places)
        let london = f.state.savedZones[2]
        f.remove("London")
        let offer = WorldClockWindowView.UndoOffer(zone: london, listAfterRemove: f.state.savedZones, actionName: "Remove London")

        // When the remove is the next undo, a click undoes it and leaves the offer as it was.
        #expect(WorldClockWindowView.offerAfterUndoClick(offer, canUndo: true) == offer)

        // Something else registered on top, as a name's typing would be: the click undoes nothing.
        f.registerTyping()
        let clicked = WorldClockWindowView.offerAfterUndoClick(offer, canUndo: WorldClockWindowView.canUndo(offer, with: f.undo))

        // The bar says so: the offer stays, for London, refused, and the list is as the remove left it.
        let shown = WorldClockWindowView.visibleUndoOffer(clicked, zones: f.state.savedZones, renamingID: nil)
        #expect(shown?.isRefused == true)
        #expect(shown?.zone == london)
        #expect(f.labelsInOrder == ["Dubai", "Hyderabad", "Toronto"])

        // Edit > Undo, twice (the typing, then the remove), changes the list, which ends the message.
        f.undo.undo()
        f.undo.undo()
        #expect(f.labelsInOrder == ["Dubai", "Hyderabad", "London", "Toronto"])
        #expect(WorldClockWindowView.visibleUndoOffer(clicked, zones: f.state.savedZones, renamingID: nil) == nil)

        // That undo put London back, so the refusal is over: a redo removes London again, and the bar offers
        // a working Undo, not the old message.
        let restored = WorldClockWindowView.offerAfterRestore(clicked)
        f.undo.redo()
        #expect(WorldClockWindowView.visibleUndoOffer(restored, zones: f.state.savedZones, renamingID: nil) == offer)
        #expect(WorldClockWindowView.canUndo(offer, with: f.undo))
    }

    @Test("the Undo button is at least as large as the action bar's 40 by 32 targets, and no taller than its row")
    func undoButtonSize() {
        let size = NSHostingView(rootView: WorldClockWindowView.UndoButton(place: "London") {}).fittingSize
        #expect(size.width >= 40)
        #expect(size.height >= 32)
        // The bar's buttons are 32 high: a taller Undo button would make the bar jump when it appears.
        #expect(size.height <= 32)
    }
}
