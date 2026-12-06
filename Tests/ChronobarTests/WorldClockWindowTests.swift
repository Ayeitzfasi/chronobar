import AppKit
import Foundation
import SwiftUI
import Testing
@testable import Chronobar

/// What the Chronobar window shows and does that can be checked without drawing it: the facts on each
/// card, what adding a city saves, the one-window rule, and "back to live".
@Suite("Chronobar window")
@MainActor
struct WorldClockWindowTests {
    private func result(utc: Int = 0, fromBase: Int = 0) -> TimeConversionResult {
        TimeConversionResult(zone: TestSupport.zone("X", "Asia/Dubai", order: 0), convertedDate: TestSupport.fixedDate,
                             formattedTime: "", formattedDate: "", dayOffset: 0,
                             utcOffsetSeconds: utc, offsetFromBaseSeconds: fromBase)
    }

    // MARK: - The facts on a card

    @Test("the UTC offset reads as people write it, including half-hour and 45-minute zones")
    func utcOffsetLabels() {
        #expect(result(utc: 0).utcOffsetLabel == "UTC")
        #expect(result(utc: 4 * 3600).utcOffsetLabel == "UTC+4")
        #expect(result(utc: -4 * 3600).utcOffsetLabel == "UTC-4")
        #expect(result(utc: 19_800).utcOffsetLabel == "UTC+5:30")
        #expect(result(utc: 20_700).utcOffsetLabel == "UTC+5:45")
        #expect(result(utc: -12_600).utcOffsetLabel == "UTC-3:30")
        #expect(result(utc: 12 * 3600).utcOffsetLabel == "UTC+12")
    }

    @Test("the difference from the base reads +4 h, -30 min, +5 h 30 min, or Same time")
    func differenceLabels() {
        #expect(result(fromBase: 4 * 3600).differenceFromBaseLabel == "+4 h")
        #expect(result(fromBase: -1_800).differenceFromBaseLabel == "-30 min")
        #expect(result(fromBase: 19_800).differenceFromBaseLabel == "+5 h 30 min")
        #expect(result(fromBase: -3_600).differenceFromBaseLabel == "-1 h")
        #expect(result(fromBase: 2_700).differenceFromBaseLabel == "+45 min")
        #expect(result(fromBase: -34_200).differenceFromBaseLabel == "-9 h 30 min")
        #expect(result(fromBase: 0).differenceFromBaseLabel == "Same time")
    }

    @Test("VoiceOver gets the difference in words")
    func spokenDifference() {
        #expect(result(fromBase: 3_600).spokenDifferenceFromBase == "1 hour ahead of the base")
        #expect(result(fromBase: -19_800).spokenDifferenceFromBase == "5 hours 30 minutes behind the base")
        #expect(result(fromBase: 1_800).spokenDifferenceFromBase == "30 minutes ahead of the base")
        #expect(result(fromBase: 0).spokenDifferenceFromBase == "same time as the base")
    }

    @Test("converted rows carry their UTC offset and the gap to the base; whether daylight saving is on comes from the one service")
    func conversionFillsTheFacts() {
        // 23:30 UTC on 14 March 2027: Toronto is on daylight saving (UTC-4 since 07:00 UTC that day), London is not yet.
        let zones = [
            TestSupport.zone("Dubai", "Asia/Dubai", order: 0, base: true),
            TestSupport.zone("Hyderabad", "Asia/Kolkata", order: 1),
            TestSupport.zone("London", "Europe/London", order: 2),
            TestSupport.zone("Toronto", "America/Toronto", order: 3),
            TestSupport.zone("Tashkent", "Asia/Tashkent", order: 4),
        ]
        let rows = TimeZoneService.convert(date: TestSupport.fixedDate, zones: zones)
        func row(_ label: String) -> TimeConversionResult { rows.first { $0.zone.label == label }! }
        // What the card reads for "DST on": `DaylightSavingService`, at the row's own time.
        func isDaylightSaving(_ label: String) -> Bool? {
            DaylightSavingService.status(forIdentifier: row(label).zone.identifier, at: row(label).convertedDate)?.isOn
        }

        #expect(row("Dubai").utcOffsetLabel == "UTC+4")
        #expect(isDaylightSaving("Dubai") == false)
        #expect(row("Hyderabad").utcOffsetLabel == "UTC+5:30")
        #expect(row("Hyderabad").differenceFromBaseLabel == "+1 h 30 min")
        #expect(row("London").utcOffsetLabel == "UTC")
        #expect(row("London").differenceFromBaseLabel == "-4 h")
        #expect(isDaylightSaving("London") == false)
        #expect(row("Toronto").utcOffsetLabel == "UTC-4")
        #expect(row("Toronto").differenceFromBaseLabel == "-8 h")
        #expect(isDaylightSaving("Toronto") == true)
        #expect(row("Tashkent").differenceFromBaseLabel == "+1 h")
    }

    @Test("the gap is measured from the base, so a different base gives different gaps, including -30 min")
    func differenceFollowsTheBase() {
        let zones = [
            TestSupport.zone("Hyderabad", "Asia/Kolkata", order: 0, base: true),
            TestSupport.zone("Tashkent", "Asia/Tashkent", order: 1),
            TestSupport.zone("Dubai", "Asia/Dubai", order: 2),
        ]
        let rows = TimeZoneService.convert(date: TestSupport.fixedDate, zones: zones)
        #expect(rows.map(\.differenceFromBaseLabel) == ["Same time", "-30 min", "-1 h 30 min"])
    }

    @Test("a time splits into a large clock and a small AM or PM, and a 24-hour time stays whole")
    func timeSplitsForDisplay() {
        #expect(LocationRowView.splitTime("4:30 PM") == ("4:30", "PM"))
        #expect(LocationRowView.splitTime("4:30\u{202F}PM") == ("4:30", "PM"))   // narrow no-break space
        #expect(LocationRowView.splitTime("12:05 AM") == ("12:05", "AM"))
        #expect(LocationRowView.splitTime("16:30") == ("16:30", nil))
        #expect(LocationRowView.splitTime("") == ("", nil))
    }

    // MARK: - Adding and saving

    /// A small version of `AppStateTests.Fixture` (that one is private to its suite) that can also relaunch.
    @MainActor private struct Fixture {
        let store = TestSupport.InMemoryStore()
        let state: AppState
        init() { state = TestSupport.makeState(store: store) }
        /// A new launch: a new AppState reading what the last one saved.
        func relaunch() -> AppState { TestSupport.makeState(store: store) }
    }

    @Test("a city added from the list keeps its country and coordinates, and they survive a restart")
    func addCityKeepsPlace() throws {
        let f = Fixture()
        let city = try #require(CityTimeZoneMap.all.first { $0.label == "Mecca" })
        f.state.addZone(identifier: city.identifier, label: city.label, country: city.country,
                        latitude: city.latitude, longitude: city.longitude)

        let relaunched = f.relaunch()
        let saved = try #require(relaunched.savedZones.first { $0.label == "Mecca" })
        #expect(saved.country == "Saudi Arabia")
        #expect(saved.latitude == 21.39)
        #expect(saved.longitude == 39.86)
        #expect(saved.identifier == "Asia/Riyadh")
    }

    @Test("a bare IANA zone name is added with no country or coordinates, and is labelled from its name")
    func addBareZone() throws {
        let f = Fixture()
        f.state.addZone(identifier: "America/Argentina/Ushuaia")
        let saved = try #require(f.relaunch().savedZones.first { $0.identifier == "America/Argentina/Ushuaia" })
        #expect(saved.label == "Ushuaia")
        #expect(saved.country == nil && saved.latitude == nil && saved.longitude == nil)
    }

    @Test("a location with a place saves its keys, and one without leaves them out, as 1.0 wrote it")
    func encodingOfPlaces() throws {
        let plain = SavedTimeZone(label: "Dubai", identifier: "Asia/Dubai", sortOrder: 0)
        let placed = SavedTimeZone(label: "Dubai", identifier: "Asia/Dubai", sortOrder: 0,
                                   country: "United Arab Emirates", latitude: 25.2, longitude: 55.27)
        let plainKeys = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(plain)) as? [String: Any]).keys
        let placedKeys = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(placed)) as? [String: Any]).keys
        #expect(Set(plainKeys) == ["id", "label", "identifier", "sortOrder", "isBaseZone"])
        #expect(Set(placedKeys) == ["id", "label", "identifier", "sortOrder", "isBaseZone", "country", "latitude", "longitude"])
        #expect(try JSONDecoder().decode(SavedTimeZone.self, from: JSONEncoder().encode(placed)) == placed)
    }

    @Test("renaming, reordering, removing and choosing the base each reach the saved list at once, through AppState")
    func managementIsSaved() {
        let f = Fixture()
        let state = f.state
        func saved() -> [SavedTimeZone] { PersistenceService(store: f.store).loadZones().zones.sorted { $0.sortOrder < $1.sortOrder } }

        state.updateLabel(state.savedZones[1], label: "Office")
        #expect(saved().map(\.label) == ["Dubai", "Office", "London", "Toronto"])

        state.moveZones(from: IndexSet(integer: 3), to: 1)   // what Move Up does for Toronto
        #expect(saved().map(\.label) == ["Dubai", "Toronto", "Office", "London"])

        state.moveZones(from: IndexSet(integer: 0), to: 2)   // what Move Down does for the first row
        #expect(saved().map(\.label) == ["Toronto", "Dubai", "Office", "London"])

        state.setBaseZone(state.savedZones.first { $0.label == "London" }!)
        #expect(saved().filter(\.isBaseZone).map(\.label) == ["London"])

        state.removeZones(at: IndexSet(integer: 1))   // the second row: Dubai
        #expect(saved().map(\.label) == ["Toronto", "Office", "London"])
        #expect(saved().map(\.sortOrder) == [0, 1, 2])
    }

    // MARK: - Back to live

    @Test("after a custom time, pressing Now makes the minute timeline run again")
    func backToLive() {
        let state = TestSupport.makeState(store: TestSupport.InMemoryStore())
        let start = TestSupport.utc("2027-03-15T12:00:30Z")
        func ticks() -> [Date] { Array(state.timelineSchedule.entries(from: start, mode: .normal).prefix(3)) }
        let everyMinute = [start, TestSupport.utc("2027-03-15T12:01:00Z"), TestSupport.utc("2027-03-15T12:02:00Z")]

        #expect(state.isUsingNow)
        #expect(ticks() == everyMinute, "live: the timeline ticks at each minute")

        // Pick a custom time, as the scrubber or a typed time does.
        state.selectedDate = TestSupport.utc("2027-03-15T18:45:00Z")
        state.isUsingNow = false
        #expect(ticks() == [start], "a picked time: the timeline never ticks again")
        #expect(state.effectiveDate == TestSupport.utc("2027-03-15T18:45:00Z"))

        // Press Now.
        state.resetToNow()
        #expect(state.isUsingNow)
        #expect(ticks() == everyMinute, "back to live: the timeline runs again")
        #expect(state.effectiveDate == TestSupport.fixedDate, "and the clock follows the Mac again")
    }

    // MARK: - One window, freed on close

    /// A window that is never put on screen, so a test run shows nothing and takes no focus.
    private func makeWindow() -> NSWindow {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 100),
                              styleMask: [.titled, .closable], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        return window
    }

    @Test("asking for the window again brings the same window forward and builds no second")
    func oneWindow() {
        var presented: [NSWindow] = []
        let single = SingleWindow(present: { presented.append($0) })
        var built = 0
        let first = single.show { built += 1; return makeWindow() }
        let second = single.show { built += 1; return makeWindow() }
        #expect(first === second)
        #expect(built == 1)
        #expect(presented.count == 2 && presented.allSatisfy { $0 === first }, "each ask brings it forward")
        first.close()
    }

    @Test("a window that is hidden or minimised is still the one window: it is brought back, not replaced")
    func hiddenWindowIsReused() {
        let single = SingleWindow(present: { _ in })
        let first = single.show { makeWindow() }
        #expect(first.isVisible == false)   // never shown, as a hidden or minimised window is not visible either
        let again = single.show { makeWindow() }
        #expect(again === first)
        first.close()
    }

    @Test("closing frees the window, and asking again builds a fresh one")
    func closeFreesTheWindow() {
        let single = SingleWindow(present: { _ in })
        weak var weakWindow: NSWindow?
        autoreleasepool {
            let window = single.show { makeWindow() }
            weakWindow = window
            window.close()
        }
        #expect(single.window == nil, "the stored window is dropped on close")
        TestSupport.runMainLoop(for: 0.1)
        #expect(weakWindow == nil, "nothing keeps the closed window alive")

        let fresh = single.show { makeWindow() }
        #expect(fresh.isVisible == false && single.window === fresh)
        fresh.close()
    }

    @Test("taking a second window removes the first one's close observer, so it cannot leak or free the new window")
    func secondWindowLeavesNoObserver() {
        let single = SingleWindow(present: { _ in })
        let first = makeWindow()
        let second = makeWindow()
        single.adopt(first)
        single.adopt(second)   // as when a window is opened again while the first is minimised
        #expect(single.window === second)

        // If the first window's observer were still there, closing the first would drop the second.
        first.close()
        #expect(single.window === second, "closing the old window must not touch the current one")
        second.close()
        #expect(single.window == nil)
    }
}
