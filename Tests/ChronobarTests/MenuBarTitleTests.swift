import AppKit
import Combine
import Foundation
import Testing
@testable import Chronobar

/// The menu bar title is stored and refreshed only when it can change, not on a polling timer.
@Suite("Menu bar title refresh", .serialized)
@MainActor
struct MenuBarTitleTests {
    /// A clock the test moves by hand.
    final class Clock {
        var date: Date
        init(_ date: Date) { self.date = date }
    }


    private func abbreviation(_ identifier: String, at date: Date) -> String {
        TimeZone(identifier: identifier)!.abbreviation(for: date)!
    }

    private func makeState(zones: [SavedTimeZone], clock: Clock) -> AppState {
        let persistence = PersistenceService(store: TestSupport.InMemoryStore())
        persistence.saveZones(zones)
        return AppState(persistence: persistence, now: { clock.date })
    }

    private let london = [TestSupport.zone("London", "Europe/London", order: 0, base: true)]

    /// Runs the main run loop until `condition` holds or two seconds pass: notification observers
    /// are delivered on the main queue, not at the moment of `post`.
    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<200 where !condition() {
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
    }

    @Test("the title is the base zone's abbreviation, and TZ when there are no zones")
    func initialTitle() {
        let clock = Clock(TestSupport.utc("2027-02-01T12:00:00Z"))
        let state = makeState(zones: london, clock: clock)
        #expect(state.menuBarTitle == abbreviation("Europe/London", at: clock.date))

        state.removeZones(at: IndexSet([0]))
        #expect(state.menuBarTitle == "TZ")
    }

    @Test("changing the base zone changes the title at once")
    func baseZoneChange() {
        let clock = Clock(TestSupport.utc("2027-02-01T12:00:00Z"))
        let state = makeState(zones: [
            TestSupport.zone("London", "Europe/London", order: 0, base: true),
            TestSupport.zone("Toronto", "America/Toronto", order: 1),
        ], clock: clock)
        #expect(state.menuBarTitle == abbreviation("Europe/London", at: clock.date))

        state.setBaseZone(state.savedZones.first { $0.label == "Toronto" }!)
        #expect(state.menuBarTitle == abbreviation("America/Toronto", at: clock.date))
    }

    @Test("a refresh after daylight saving starts shows the new abbreviation")
    func refreshAcrossDaylightSaving() {
        // Europe's daylight saving begins at 01:00 UTC on 28 March 2027.
        let clock = Clock(TestSupport.utc("2027-03-28T00:30:00Z"))
        let state = makeState(zones: london, clock: clock)
        let winter = state.menuBarTitle
        #expect(winter == abbreviation("Europe/London", at: clock.date))

        clock.date = TestSupport.utc("2027-03-28T01:30:00Z")
        #expect(state.menuBarTitle == winter, "nothing redraws the title until a refresh")
        state.refreshMenuBarTitle()
        #expect(state.menuBarTitle == abbreviation("Europe/London", at: clock.date))
        #expect(state.menuBarTitle != winter)
    }

    @Test("a refresh that changes nothing does not announce a change, so the label is not redrawn")
    func unchangedTitleIsQuiet() {
        let clock = Clock(TestSupport.utc("2027-02-01T12:00:00Z"))
        let state = makeState(zones: london, clock: clock)
        var announcements = 0
        let subscription = state.objectWillChange.sink { announcements += 1 }
        defer { subscription.cancel() }

        state.refreshMenuBarTitle()
        state.refreshMenuBarTitle()
        #expect(announcements == 0)
    }

    @Test("the title timer fires at the same moment as before: a second after the base zone's next change, asked of Foundation")
    func titleTimerMoment() throws {
        // The moment the timer was set for before it read DaylightSavingService: worked out from Foundation directly.
        func formerDelay(_ identifier: String, at date: Date) -> TimeInterval? {
            guard let change = TimeZone(identifier: identifier)?.nextDaylightSavingTimeTransition(after: date) else { return nil }
            return max(change.timeIntervalSince(date) + 1, 1)
        }
        let zones = ["Europe/London", "America/Toronto", "Australia/Sydney", "Australia/Lord_Howe", "Asia/Dubai", "Asia/Kolkata"]
        // Months away, a second or half a second before a change (the one-second floor), at the change itself.
        let dates = ["2027-02-01T12:00:00Z", "2027-03-14T06:59:59Z", "2027-03-28T01:00:00Z",
                     "2027-06-01T12:00:00Z", "2027-11-07T05:59:00Z", "2027-12-31T23:59:59Z"].map(TestSupport.utc)
            + [TestSupport.utc("2027-03-28T01:00:00Z").addingTimeInterval(-0.5)]
        for identifier in zones {
            for date in dates {
                #expect(AppState.titleTimerDelay(forZone: identifier, at: date) == formerDelay(identifier, at: date),
                        "\(identifier) at \(date)")
            }
        }
        // London on 1 February 2027: the next change is 01:00 UTC on 28 March, so the timer is for a second after it.
        let february = TestSupport.utc("2027-02-01T12:00:00Z")
        #expect(AppState.titleTimerDelay(forZone: "Europe/London", at: february)
                == TestSupport.utc("2027-03-28T01:00:01Z").timeIntervalSince(february))
        #expect(AppState.titleTimerDelay(forZone: "Asia/Dubai", at: february) == nil, "no daylight saving, no timer")
        #expect(AppState.titleTimerDelay(forZone: "Not/AZone", at: february) == nil)

        // The state sets its one timer for that delay from now (the delay is taken from its clock).
        let before = Date()
        let state = makeState(zones: london, clock: Clock(february))
        let fireDate = try #require(state.titleTimerFireDate)
        let delay = try #require(formerDelay("Europe/London", at: february))
        #expect(fireDate >= before.addingTimeInterval(delay) && fireDate <= Date().addingTimeInterval(delay))
        let dubai = makeState(zones: [TestSupport.zone("Dubai", "Asia/Dubai", order: 0, base: true)], clock: Clock(february))
        #expect(dubai.titleTimerFireDate == nil)
    }

    @Test("a change of the Mac's time zone refreshes the title")
    func systemTimeZoneChange() async {
        let clock = Clock(TestSupport.utc("2027-03-28T00:30:00Z"))
        let state = makeState(zones: london, clock: clock)
        let before = state.menuBarTitle

        clock.date = TestSupport.utc("2027-03-28T01:30:00Z")
        NotificationCenter.default.post(name: .NSSystemTimeZoneDidChange, object: nil)
        await waitUntil { state.menuBarTitle != before }
        #expect(state.menuBarTitle == abbreviation("Europe/London", at: clock.date))
    }

    @Test("waking from sleep refreshes the title")
    func wakeFromSleep() async {
        let clock = Clock(TestSupport.utc("2027-03-28T00:30:00Z"))
        let state = makeState(zones: london, clock: clock)
        let before = state.menuBarTitle

        clock.date = TestSupport.utc("2027-03-28T01:30:00Z")
        NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.didWakeNotification, object: nil)
        await waitUntil { state.menuBarTitle != before }
        #expect(state.menuBarTitle == abbreviation("Europe/London", at: clock.date))
    }
}
