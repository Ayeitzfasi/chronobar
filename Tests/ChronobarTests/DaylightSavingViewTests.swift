import Foundation
import Testing
@testable import Chronobar

/// The words of the daylight-saving view: what each location says about itself, the "Coming changes" lines,
/// the 7-day marker and the Delete guard. Dates are fixed; the expected text is worked out from the rules
/// (UK and EU change on the last Sunday of March and October, the US on the second Sunday of March and the
/// first of November, Australia on the first Sunday of April and October), not read back from the code.
@Suite("Daylight-saving view")
struct DaylightSavingViewTests {
    private let london = TestSupport.zone("London", "Europe/London", order: 0)
    private let toronto = TestSupport.zone("Toronto", "America/Toronto", order: 1)
    private let march1 = TestSupport.utc("2027-03-01T00:00:00Z")

    private func lines(base: SavedTimeZone, others: [SavedTimeZone], from start: Date, isLive: Bool = true) -> [String] {
        let outlook = DaylightSavingService.outlook(base: base, others: others, from: start)
        return DaylightSavingWording.comingChanges(outlook, base: base, others: others, isLive: isLive).map(\.line)
    }

    // MARK: - One location

    @Test("a location says whether DST is on, when it changes, or that it has none")
    func statusLines() throws {
        func line(_ identifier: String, _ date: String) throws -> String {
            let zone = try #require(TimeZone(identifier: identifier))
            return DaylightSavingWording.statusLine(DaylightSavingService.status(for: zone, at: TestSupport.utc(date)), in: zone)
        }
        #expect(try line("Europe/London", "2027-03-01T12:00:00Z") == "DST starts 28 Mar 2027")
        #expect(try line("Europe/London", "2027-06-01T12:00:00Z") == "DST on until 31 Oct 2027")
        #expect(try line("America/Toronto", "2027-03-15T12:00:00Z") == "DST on until 7 Nov 2027")
        #expect(try line("Australia/Sydney", "2027-03-01T12:00:00Z") == "DST on until 4 Apr 2027")
        #expect(try line("Australia/Sydney", "2027-06-01T12:00:00Z") == "DST starts 3 Oct 2027")
        #expect(try line("Asia/Dubai", "2027-03-01T12:00:00Z") == "No daylight saving")
        #expect(try line("Asia/Kolkata", "2027-03-01T12:00:00Z") == "No daylight saving")
    }

    @Test("the spoken line says the same in words, and a zone with no DST is not read as 'DST on'")
    func spokenStatusLines() throws {
        let sydney = try #require(TimeZone(identifier: "Australia/Sydney"))
        let status = DaylightSavingService.status(for: sydney, at: TestSupport.utc("2027-03-01T12:00:00Z"))
        #expect(DaylightSavingWording.spokenStatusLine(status, in: sydney) == "Daylight saving is on until 4 Apr 2027")
        let dubai = try #require(TimeZone(identifier: "Asia/Dubai"))
        let none = DaylightSavingService.status(for: dubai, at: TestSupport.utc("2027-03-01T12:00:00Z"))
        #expect(DaylightSavingWording.spokenStatusLine(none, in: dubai) == "No daylight saving")
    }

    @Test("a change is dated in the location's own calendar, not the Mac's")
    func dateInTheLocationsZone() throws {
        // 28 Mar 2027 01:00 UTC is already 12:00 in Sydney on the 28th and still the 27th evening in Toronto.
        let instant = TestSupport.utc("2027-03-28T01:00:00Z")
        #expect(DaylightSavingWording.shortDate(instant, in: try #require(TimeZone(identifier: "America/Toronto"))) == "27 Mar 2027")
        #expect(DaylightSavingWording.shortDate(instant, in: try #require(TimeZone(identifier: "Australia/Sydney"))) == "28 Mar 2027")
    }

    // MARK: - Coming changes

    @Test("base Toronto with London: the lines read as the spec's example, in date order")
    func londonAgainstToronto() {
        let base = TestSupport.zone("Toronto", "America/Toronto", order: 0, base: true)
        let other = TestSupport.zone("London", "Europe/London", order: 1)
        #expect(lines(base: base, others: [base, other], from: march1) == [
            "14\u{00A0}Mar\u{00A0}2027 · Toronto moves to UTC-4 · London is now 4 h ahead of Toronto",
            "14\u{00A0}Mar\u{00A0}2027 · London is 4 h ahead of Toronto instead of 5 h, until 28\u{00A0}Mar\u{00A0}2027",
            "28\u{00A0}Mar\u{00A0}2027 · London moves to UTC+1 · London is now 5 h ahead of Toronto",
            "31\u{00A0}Oct\u{00A0}2027 · London moves to UTC · London is now 4 h ahead of Toronto",
            "31\u{00A0}Oct\u{00A0}2027 · London is 4 h ahead of Toronto instead of 5 h, until 7\u{00A0}Nov\u{00A0}2027",
            "7\u{00A0}Nov\u{00A0}2027 · Toronto moves to UTC-5 · London is now 5 h ahead of Toronto",
        ])
    }

    @Test("base London with Toronto: the 4-hour fortnight and the autumn week are both listed")
    func torontoAgainstLondon() {
        let base = TestSupport.zone("London", "Europe/London", order: 0, base: true)
        let other = TestSupport.zone("Toronto", "America/Toronto", order: 1)
        #expect(lines(base: base, others: [base, other], from: march1) == [
            "14\u{00A0}Mar\u{00A0}2027 · Toronto moves to UTC-4 · Toronto is now 4 h behind London",
            "14\u{00A0}Mar\u{00A0}2027 · Toronto is 4 h behind London instead of 5 h, until 28\u{00A0}Mar\u{00A0}2027",
            "28\u{00A0}Mar\u{00A0}2027 · London moves to UTC+1 · Toronto is now 5 h behind London",
            "31\u{00A0}Oct\u{00A0}2027 · London moves to UTC · Toronto is now 4 h behind London",
            "31\u{00A0}Oct\u{00A0}2027 · Toronto is 4 h behind London instead of 5 h, until 7\u{00A0}Nov\u{00A0}2027",
            "7\u{00A0}Nov\u{00A0}2027 · Toronto moves to UTC-5 · Toronto is now 5 h behind London",
        ])
    }

    @Test("a half-hour gap is worded in hours and minutes, and a period already under way says Now")
    func halfHourGap() {
        // Reykjavik is UTC+0 all year, so Adelaide's standard gap is exactly 9 h 30 min.
        let base = TestSupport.zone("Reykjavik", "Atlantic/Reykjavik", order: 0, base: true)
        let adelaide = TestSupport.zone("Adelaide", "Australia/Adelaide", order: 1)
        #expect(lines(base: base, others: [base, adelaide], from: march1) == [
            "Now · Adelaide is 10 h 30 min ahead of Reykjavik instead of 9 h 30 min, until 4\u{00A0}Apr\u{00A0}2027",
            "4\u{00A0}Apr\u{00A0}2027 · Adelaide moves to UTC+9:30 · Adelaide is now 9 h 30 min ahead of Reykjavik",
            "3\u{00A0}Oct\u{00A0}2027 · Adelaide moves to UTC+10:30 · Adelaide is now 10 h 30 min ahead of Reykjavik",
            "3\u{00A0}Oct\u{00A0}2027 · Adelaide is 10 h 30 min ahead of Reykjavik instead of 9 h 30 min, until at least 1\u{00A0}Mar\u{00A0}2028",
        ])
        // With a picked time the list is not "now": the start date stands in.
        #expect(lines(base: base, others: [base, adelaide], from: march1, isLive: false).first?.hasPrefix("1\u{00A0}Mar\u{00A0}2027 · ") == true)
    }

    @Test("the spoken line words a gap in full: hours and minutes, not 'h' and 'min'")
    func spokenLine() throws {
        let base = TestSupport.zone("Reykjavik", "Atlantic/Reykjavik", order: 0, base: true)
        let adelaide = TestSupport.zone("Adelaide", "Australia/Adelaide", order: 1)
        let outlook = DaylightSavingService.outlook(base: base, others: [adelaide], from: march1)
        let first = try #require(DaylightSavingWording.comingChanges(outlook, base: base, others: [adelaide]).first)
        #expect(first.spokenLine == "Now. Adelaide is 10 hours 30 minutes ahead of Reykjavik instead of 9 hours 30 minutes, until 4\u{00A0}Apr\u{00A0}2027")
    }

    @Test("locations in one zone that change together share one line")
    func sharedZoneIsOneLine() {
        let base = TestSupport.zone("London", "Europe/London", order: 0, base: true)
        let chicago = TestSupport.zone("Chicago", "America/Chicago", order: 1)
        let dallas = TestSupport.zone("Dallas", "America/Chicago", order: 2)
        let houston = TestSupport.zone("Houston", "America/Chicago", order: 3)
        let result = lines(base: base, others: [base, chicago, dallas, houston], from: march1)
        #expect(result.first == "14\u{00A0}Mar\u{00A0}2027 · Chicago, Dallas and Houston move to UTC-5 · Chicago, Dallas and Houston are now 5 h behind London")
        // The group's own change on 14 Mar and 7 Nov, the two 4 h periods, and London's two changes, which name them too.
        #expect(result.filter { $0.contains("Chicago, Dallas and Houston") }.count == 6)
        #expect(result.filter { $0.contains("Chicago") && !$0.contains("Dallas") }.isEmpty, "never one line for Chicago alone")
    }

    @Test("a zone without daylight saving alone has nothing coming, and one location alone has no gap to word")
    func fewLocations() {
        let dubai = TestSupport.zone("Dubai", "Asia/Dubai", order: 0, base: true)
        #expect(lines(base: dubai, others: [dubai], from: march1).isEmpty)
        #expect(lines(base: london, others: [london], from: march1) == [
            "28\u{00A0}Mar\u{00A0}2027 · London moves to UTC+1",
            "31\u{00A0}Oct\u{00A0}2027 · London moves to UTC",
        ])
    }

    @Test("a base that changes at the same instant as another location leaves that gap alone")
    func simultaneousChange() {
        // Europe changes everywhere at 01:00 UTC, so London against Paris stays 1 h: nothing to report but the moves.
        let base = TestSupport.zone("London", "Europe/London", order: 0, base: true)
        let paris = TestSupport.zone("Paris", "Europe/Paris", order: 1)
        #expect(lines(base: base, others: [base, paris], from: march1) == [
            "28\u{00A0}Mar\u{00A0}2027 · London moves to UTC+1 · no gap to London changes",
            "28\u{00A0}Mar\u{00A0}2027 · Paris moves to UTC+2 · Paris is now 1 h ahead of London",
            "31\u{00A0}Oct\u{00A0}2027 · London moves to UTC · no gap to London changes",
            "31\u{00A0}Oct\u{00A0}2027 · Paris moves to UTC+1 · Paris is now 1 h ahead of London",
        ])
    }

    @Test("a change at the base that moves several different gaps is one short clause, not a paragraph")
    func manyGapsMove() {
        let base = TestSupport.zone("London", "Europe/London", order: 0, base: true)
        let others = [toronto, TestSupport.zone("Sydney", "Australia/Sydney", order: 2), TestSupport.zone("Hyderabad", "Asia/Kolkata", order: 3)]
        let result = lines(base: base, others: [base] + others, from: march1)
        #expect(result.contains("28\u{00A0}Mar\u{00A0}2027 · London moves to UTC+1 · gaps to London change by 1 h"))
        #expect(result.contains("31\u{00A0}Oct\u{00A0}2027 · London moves to UTC · gaps to London change by 1 h"))
    }

    @Test("AppState gives the list from the time shown, measured from its base zone")
    @MainActor
    func appStateList() {
        let base = TestSupport.zone("London", "Europe/London", order: 0, base: true)
        let toronto = TestSupport.zone("Toronto", "America/Toronto", order: 1)
        let state = TestSupport.makeState(store: TestSupport.InMemoryStore(), savedZones: [toronto, base], now: march1)
        #expect(state.comingChanges.map(\.line).first == "14\u{00A0}Mar\u{00A0}2027 · Toronto moves to UTC-4 · Toronto is now 4 h behind London")
        #expect(state.comingChanges.count == 6)
        let empty = TestSupport.makeState(store: TestSupport.InMemoryStore(), now: march1)
        empty.savedZones = []
        #expect(empty.comingChanges.isEmpty)
    }

    @Test("no Coming changes text has a plain space inside a date, so a wrapped line never splits one")
    func datesDoNotBreak() throws {
        let plainDate = try Regex(#"\d{1,2} [A-Z][a-z]{2} \d{4}"#)
        let joinedDate = try Regex("\\d{1,2}\u{00A0}[A-Z][a-z]{2}\u{00A0}\\d{4}")
        // Every kind of line: changes at the base and elsewhere, gap periods with "until" and "until at least",
        // a period already under way, and a half-hour zone.
        let base = TestSupport.zone("London", "Europe/London", order: 0, base: true)
        let others = [base, TestSupport.zone("Toronto", "America/Toronto", order: 1),
                      TestSupport.zone("Adelaide", "Australia/Adelaide", order: 2),
                      TestSupport.zone("Sydney", "Australia/Sydney", order: 3)]
        let outlook = DaylightSavingService.outlook(base: base, others: others, from: march1)
        for isLive in [true, false] {
            let changes = DaylightSavingWording.comingChanges(outlook, base: base, others: others, isLive: isLive)
            #expect(changes.count > 6)
            for change in changes {
                for text in [change.dateLabel, change.text, change.spokenText, change.line, change.spokenLine] {
                    #expect(text.firstMatch(of: plainDate) == nil, "\(text)")
                }
                #expect(change.dateLabel == "Now" || change.dateLabel.wholeMatch(of: joinedDate) != nil, "\(change.dateLabel)")
            }
            #expect(changes.contains { $0.text.contains(", until ") && $0.text.firstMatch(of: joinedDate) != nil })
        }
        // The card's own line is not the list, and keeps its plain spaces.
        let zone = try #require(TimeZone(identifier: "Europe/London"))
        #expect(DaylightSavingWording.statusLine(DaylightSavingService.status(for: zone, at: march1), in: zone) == "DST starts 28 Mar 2027")
    }

    // MARK: - The 7-day marker

    @Test("the marker shows from exactly 7 days before a change until it happens, and not for a zone with none")
    func markerRule() throws {
        let zone = try #require(TimeZone(identifier: "Europe/London"))
        let change = TestSupport.utc("2027-03-28T01:00:00Z")
        func soon(_ from: Date, _ identifier: String = "Europe/London") throws -> Bool {
            let tz = try #require(TimeZone(identifier: identifier))
            return DaylightSavingService.changesSoon(DaylightSavingService.status(for: tz, at: from), from: from)
        }
        #expect(zone.nextDaylightSavingTimeTransition(after: change.addingTimeInterval(-86_400)) == change)
        #expect(try soon(change.addingTimeInterval(-7 * 86_400)), "exactly 7 days before")
        #expect(try soon(change.addingTimeInterval(-3_600)))
        #expect(try !soon(change.addingTimeInterval(-7 * 86_400 - 1)), "a second more than 7 days before")
        #expect(try !soon(TestSupport.utc("2027-03-01T00:00:00Z")))
        #expect(try !soon(change.addingTimeInterval(3_600)), "after the change the next one is months away")
        #expect(try !soon(TestSupport.utc("2027-03-25T00:00:00Z"), "Asia/Dubai"), "no daylight saving, no marker")
    }

    // MARK: - Delete while renaming

    @Test("Delete removes the selected location, but never while a name is being edited")
    @MainActor
    func deleteGuard() {
        let selected = UUID()
        #expect(WorldClockWindowView.locationToRemove(selection: selected, renamingID: nil) == selected)
        #expect(WorldClockWindowView.locationToRemove(selection: selected, renamingID: selected) == nil)
        #expect(WorldClockWindowView.locationToRemove(selection: selected, renamingID: UUID()) == nil, "any rename in progress, not only the selected one")
        #expect(WorldClockWindowView.locationToRemove(selection: nil, renamingID: nil) == nil)
    }
}
