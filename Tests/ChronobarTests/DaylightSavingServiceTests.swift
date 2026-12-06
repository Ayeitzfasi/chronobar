import Foundation
import Testing
@testable import Chronobar

/// The daylight-saving service, from fixed dates. The expected instants are worked out from the rules
/// (the UK changes on the last Sunday of March and October at 01:00 UTC; the US on the second Sunday of March at
/// 07:00 UTC for Toronto and the first Sunday of November at 06:00 UTC; Australia's south on the first Sunday of
/// April and October), not read back from the code under test.
@Suite("Daylight saving service")
struct DaylightSavingServiceTests {
    private static let hour = 3600

    private let london = TestSupport.zone("London", "Europe/London", order: 0, base: true)
    private let toronto = TestSupport.zone("Toronto", "America/Toronto", order: 1)
    private let dubai = TestSupport.zone("Dubai", "Asia/Dubai", order: 2)
    private let sydney = TestSupport.zone("Sydney", "Australia/Sydney", order: 3)
    private let kolkata = TestSupport.zone("Kolkata", "Asia/Kolkata", order: 4)
    private let adelaide = TestSupport.zone("Adelaide", "Australia/Adelaide", order: 5)
    private let reykjavik = TestSupport.zone("Reykjavik", "Atlantic/Reykjavik", order: 6)

    /// 1 March 2027, 00:00 UTC: London is on UTC+0, Toronto on UTC-5, Sydney and Adelaide on daylight saving.
    private let march1 = TestSupport.utc("2027-03-01T00:00:00Z")

    private func timeZone(_ identifier: String) -> TimeZone { TimeZone(identifier: identifier)! }

    // MARK: - London as the base, Toronto added

    @Test("London and Toronto: the gap is 4 hours from 14 to 28 March 2027, exactly, and 5 hours otherwise")
    func londonTorontoMarch() throws {
        let outlook = DaylightSavingService.outlook(base: london, others: [toronto], from: march1)
        let march = try #require(outlook.gapPeriods.first)

        // Toronto's clocks go forward at 02:00 EST on Sunday 14 March = 07:00 UTC; London's at 01:00 UTC on Sunday 28 March.
        #expect(march.start == TestSupport.utc("2027-03-14T07:00:00Z"))
        #expect(march.end == TestSupport.utc("2027-03-28T01:00:00Z"))
        #expect(march.location == toronto)
        #expect(march.gapSeconds == -4 * Self.hour)          // Toronto is 4 hours behind London ...
        #expect(march.usualGapSeconds == -5 * Self.hour)     // ... instead of the usual 5

        // The exact edges, read straight from the zones: one second before the start and the end the gap is the
        // other value, and at the instant itself it has switched.
        let london = timeZone("Europe/London"), toronto = timeZone("America/Toronto")
        func gap(_ date: Date) -> Int { TimeZoneService.offsetFromBase(of: toronto, base: london, at: date) }
        #expect(gap(march.start.addingTimeInterval(-1)) == -5 * Self.hour)
        #expect(gap(march.start) == -4 * Self.hour)
        #expect(gap(march.end.addingTimeInterval(-1)) == -4 * Self.hour)
        #expect(gap(march.end) == -5 * Self.hour)
    }

    @Test("London and Toronto: outside the March period the gap is 5 hours, except for the week in autumn when only the UK has gone back")
    func londonTorontoOtherwise() throws {
        let outlook = DaylightSavingService.outlook(base: london, others: [toronto], from: march1)

        // The PRD says "5 hours otherwise". It is 5 hours except in one more week: the UK ends daylight saving on
        // 31 October 2027 and the US on 7 November, so Toronto is 4 hours behind again between the two.
        #expect(outlook.gapPeriods.count == 2)
        let autumn = try #require(outlook.gapPeriods.last)
        #expect(autumn.start == TestSupport.utc("2027-10-31T01:00:00Z"))
        #expect(autumn.end == TestSupport.utc("2027-11-07T06:00:00Z"))
        #expect(autumn.gapSeconds == -4 * Self.hour)
        #expect(autumn.usualGapSeconds == -5 * Self.hour)

        // Spot checks, on both sides of each period, that the periods and the zones agree.
        let london = timeZone("Europe/London"), toronto = timeZone("America/Toronto")
        for (date, hours) in [("2027-03-01T00:00:00Z", 5), ("2027-03-13T23:00:00Z", 5), ("2027-03-14T07:00:00Z", 4),
                              ("2027-03-28T00:59:59Z", 4), ("2027-03-28T01:00:00Z", 5), ("2027-07-01T12:00:00Z", 5),
                              ("2027-10-31T00:59:59Z", 5), ("2027-10-31T01:00:00Z", 4), ("2027-11-07T05:59:59Z", 4),
                              ("2027-11-07T06:00:00Z", 5), ("2028-01-15T12:00:00Z", 5)] {
            let instant = TestSupport.utc(date)
            let inPeriod = outlook.gapPeriods.contains { $0.start <= instant && instant < $0.end }
            #expect(TimeZoneService.offsetFromBase(of: toronto, base: london, at: instant) == -hours * Self.hour, "\(date)")
            #expect(inPeriod == (hours == 4), "\(date)")
        }
    }

    @Test("London and Toronto: every change at either place, in date order, with the offset before and after")
    func londonTorontoChanges() {
        let outlook = DaylightSavingService.outlook(base: london, others: [toronto], from: march1)

        #expect(outlook.changes.map(\.date) == [
            TestSupport.utc("2027-03-14T07:00:00Z"), TestSupport.utc("2027-03-28T01:00:00Z"),
            TestSupport.utc("2027-10-31T01:00:00Z"), TestSupport.utc("2027-11-07T06:00:00Z"),
        ])
        #expect(outlook.changes.map(\.location.label) == ["Toronto", "London", "London", "Toronto"])
        #expect(outlook.changes.map(\.offsetBeforeSeconds) == [-5 * Self.hour, 0, Self.hour, -4 * Self.hour])
        #expect(outlook.changes.map(\.offsetAfterSeconds) == [-4 * Self.hour, Self.hour, 0, -5 * Self.hour])
        #expect(outlook.changes.map(\.isDaylightSavingAfter) == [true, true, false, false])
    }

    @Test("the window is the 12 months from the start, and a change exactly at its start is not listed")
    func window() {
        let outlook = DaylightSavingService.outlook(base: london, others: [toronto], from: march1)
        #expect(outlook.window.start == march1)
        #expect(outlook.window.end == TestSupport.utc("2028-03-01T00:00:00Z"))   // 12 months on, midnight in London
        // Toronto's 12 March 2028 change falls outside it.
        #expect(!outlook.changes.contains { $0.date > outlook.window.end })

        // Starting at the very instant London's clocks go forward: that change is already in force.
        let atChange = DaylightSavingService.outlook(base: london, others: [], from: TestSupport.utc("2027-03-28T01:00:00Z"))
        // The window runs to 28 March 2028, so it holds the autumn change and the next spring's (26 March 2028).
        #expect(atChange.changes.map(\.date) == [TestSupport.utc("2027-10-31T01:00:00Z"), TestSupport.utc("2028-03-26T01:00:00Z")])
    }

    @Test("a period already under way when the window opens starts at the window's start")
    func periodUnderWay() throws {
        let start = TestSupport.utc("2027-03-20T12:00:00Z")   // between Toronto's and London's changes
        let outlook = DaylightSavingService.outlook(base: london, others: [toronto], from: start)
        let first = try #require(outlook.gapPeriods.first)
        #expect(first.start == start)
        #expect(first.end == TestSupport.utc("2027-03-28T01:00:00Z"))
        #expect(first.gapSeconds == -4 * Self.hour)
        #expect(first.usualGapSeconds == -5 * Self.hour)   // the usual gap does not depend on where the window starts
    }

    // MARK: - No daylight saving

    @Test("Asia/Dubai has no daylight saving: no change, no offset after, and nothing in the outlook")
    func dubaiHasNone() {
        let status = DaylightSavingService.status(for: timeZone("Asia/Dubai"), at: march1)
        #expect(status.isOn == false)
        #expect(status.utcOffsetSeconds == 4 * Self.hour)
        #expect(status.nextChange == nil)
        #expect(status.offsetAfterChangeSeconds == nil)
        #expect(status.observesDaylightSaving == false)

        // Alone, or measured against another zone that has none, Dubai changes nothing.
        let alone = DaylightSavingService.outlook(base: dubai, others: [], from: march1)
        #expect(alone.changes.isEmpty && alone.gapPeriods.isEmpty)
        let withKolkata = DaylightSavingService.outlook(base: dubai, others: [kolkata], from: march1)
        #expect(withKolkata.changes.isEmpty && withKolkata.gapPeriods.isEmpty)
    }

    @Test("Dubai against London: Dubai itself never changes, but the gap is 1 hour smaller while the UK is on summer time")
    func dubaiAgainstLondon() throws {
        let outlook = DaylightSavingService.outlook(base: dubai, others: [london], from: march1)
        #expect(outlook.changes.allSatisfy { $0.location == london })
        #expect(outlook.changes.count == 2)

        // London is 4 hours behind Dubai in winter (the usual gap) and 3 in summer.
        let summer = try #require(outlook.gapPeriods.first)
        #expect(summer.start == TestSupport.utc("2027-03-28T01:00:00Z"))
        #expect(summer.end == TestSupport.utc("2027-10-31T01:00:00Z"))
        #expect(summer.gapSeconds == -3 * Self.hour)
        #expect(summer.usualGapSeconds == -4 * Self.hour)
        #expect(outlook.gapPeriods.count == 1)
    }

    @Test("a zone this Mac does not know is skipped, and the base is not measured against itself")
    func unknownAndBase() {
        let nowhere = TestSupport.zone("Nowhere", "Mars/Olympus_Mons", order: 9)
        let outlook = DaylightSavingService.outlook(base: london, others: [nowhere, london, toronto], from: march1)
        #expect(outlook.gapPeriods.allSatisfy { $0.location == toronto })
        #expect(!outlook.changes.contains { $0.location == nowhere })
        #expect(DaylightSavingService.status(forIdentifier: "Mars/Olympus_Mons", at: march1) == nil)
    }

    // MARK: - Southern hemisphere

    @Test("Australia/Sydney: daylight saving is on in March and its April change moves the clocks the other way")
    func sydneyStatus() {
        let now = DaylightSavingService.status(for: timeZone("Australia/Sydney"), at: march1)
        #expect(now.isOn == true)
        #expect(now.utcOffsetSeconds == 11 * Self.hour)
        // Sydney's clocks go back at 03:00 AEDT on Sunday 4 April = 16:00 UTC on Saturday 3 April.
        #expect(now.nextChange == TestSupport.utc("2027-04-03T16:00:00Z"))
        #expect(now.offsetAfterChangeSeconds == 10 * Self.hour)
        // The offset after is smaller: the opposite direction to London's change in the same season.
        #expect(now.offsetAfterChangeSeconds! < now.utcOffsetSeconds)
        let londonNow = DaylightSavingService.status(for: timeZone("Europe/London"), at: march1)
        #expect(londonNow.isOn == false)
        #expect(londonNow.offsetAfterChangeSeconds! > londonNow.utcOffsetSeconds)

        // Six months on it is winter there and the next change starts daylight saving.
        let june = DaylightSavingService.status(for: timeZone("Australia/Sydney"), at: TestSupport.utc("2027-06-01T00:00:00Z"))
        #expect(june.isOn == false)
        #expect(june.utcOffsetSeconds == 10 * Self.hour)
        #expect(june.nextChange == TestSupport.utc("2027-10-02T16:00:00Z"))
        #expect(june.offsetAfterChangeSeconds == 11 * Self.hour)
    }

    @Test("Sydney's changes in the outlook: April ends daylight saving, October starts it")
    func sydneyChanges() throws {
        let outlook = DaylightSavingService.outlook(base: london, others: [sydney], from: march1)
        let april = try #require(outlook.changes.first { $0.location == sydney })
        #expect(april.date == TestSupport.utc("2027-04-03T16:00:00Z"))
        #expect(april.isDaylightSavingAfter == false)
        #expect(april.offsetBeforeSeconds == 11 * Self.hour && april.offsetAfterSeconds == 10 * Self.hour)
        let london = try #require(outlook.changes.first { $0.location.label == "London" })
        #expect(london.isDaylightSavingAfter == true)   // the same season, the other way

        let october = try #require(outlook.changes.last { $0.location == sydney })
        #expect(october.date == TestSupport.utc("2027-10-02T16:00:00Z"))
        #expect(october.isDaylightSavingAfter == true)

        // The usual London to Sydney gap is 10 hours (standard times). It is 11 hours while only Sydney is on summer
        // time, and 9 from Sydney's April change until its October one while only London is.
        #expect(outlook.gapPeriods.map(\.gapSeconds) == [11 * Self.hour, 9 * Self.hour, 11 * Self.hour])
        #expect(outlook.gapPeriods.allSatisfy { $0.usualGapSeconds == 10 * Self.hour })
        let winter = outlook.gapPeriods[1]
        #expect(winter.start == TestSupport.utc("2027-04-03T16:00:00Z"))
        #expect(winter.end == TestSupport.utc("2027-10-02T16:00:00Z"))
    }

    // MARK: - Half-hour zones

    @Test("Asia/Kolkata has no daylight saving and sits on a half hour")
    func kolkataStatus() {
        let status = DaylightSavingService.status(for: timeZone("Asia/Kolkata"), at: march1)
        #expect(status.observesDaylightSaving == false)
        #expect(status.utcOffsetSeconds == 19_800)
        #expect(OffsetWording.utc(status.utcOffsetSeconds) == "UTC+5:30")
    }

    @Test("Australia/Adelaide changes between UTC+10:30 and UTC+9:30, half an hour off Sydney")
    func adelaideStatus() {
        let status = DaylightSavingService.status(for: timeZone("Australia/Adelaide"), at: march1)
        #expect(status.isOn == true)
        #expect(status.utcOffsetSeconds == 37_800)
        #expect(status.nextChange == TestSupport.utc("2027-04-03T16:30:00Z"))   // 03:00 ACDT on 4 April
        #expect(status.offsetAfterChangeSeconds == 34_200)
        #expect(OffsetWording.utc(status.utcOffsetSeconds) == "UTC+10:30")
        #expect(OffsetWording.utc(status.offsetAfterChangeSeconds!) == "UTC+9:30")
    }

    @Test("gaps over a half hour are worded 9 h 30 min, 5 h 30 min, 30 min, in short form and for VoiceOver")
    func halfHourWording() {
        #expect(OffsetWording.duration(34_200) == "9 h 30 min")
        #expect(OffsetWording.duration(-34_200) == "9 h 30 min")   // no sign: the wording around it says ahead or behind
        #expect(OffsetWording.duration(19_800) == "5 h 30 min")
        #expect(OffsetWording.duration(18_000) == "5 h")
        #expect(OffsetWording.duration(1_800) == "30 min")
        #expect(OffsetWording.duration(0) == "0 min")
        #expect(OffsetWording.spokenDuration(34_200) == "9 hours 30 minutes")
        #expect(OffsetWording.spokenDuration(5_400) == "1 hour 30 minutes")
        #expect(OffsetWording.spokenDuration(1_800) == "30 minutes")
    }

    @Test("Adelaide against Reykjavik (UTC+0, no daylight saving): 9 h 30 min usually, 10 h 30 min while Adelaide is on summer time")
    func adelaideGap() throws {
        let outlook = DaylightSavingService.outlook(base: reykjavik, others: [adelaide], from: march1)
        #expect(outlook.gapPeriods.count == 2)
        let autumnStart = try #require(outlook.gapPeriods.first)   // 1 March until Adelaide's change on 4 April
        #expect(autumnStart.start == march1)
        #expect(autumnStart.end == TestSupport.utc("2027-04-03T16:30:00Z"))
        #expect(autumnStart.gapSeconds == 37_800)
        #expect(OffsetWording.duration(autumnStart.gapSeconds) == "10 h 30 min")
        #expect(autumnStart.usualGapSeconds == 34_200)
        #expect(OffsetWording.duration(autumnStart.usualGapSeconds) == "9 h 30 min")

        let spring = try #require(outlook.gapPeriods.last)
        #expect(spring.start == TestSupport.utc("2027-10-02T16:30:00Z"))
        #expect(spring.end == outlook.window.end)
        #expect(spring.gapSeconds == 37_800)
    }

    @Test("Kolkata against London: 5 h 30 min usually, 4 h 30 min while the UK is on summer time")
    func kolkataAgainstLondon() throws {
        let kolkataBase = TestSupport.zone("Kolkata", "Asia/Kolkata", order: 0, base: true)
        let outlook = DaylightSavingService.outlook(base: kolkataBase, others: [london], from: march1)
        let summer = try #require(outlook.gapPeriods.first)
        #expect(summer.start == TestSupport.utc("2027-03-28T01:00:00Z"))
        #expect(summer.end == TestSupport.utc("2027-10-31T01:00:00Z"))
        #expect(OffsetWording.duration(summer.gapSeconds) == "4 h 30 min")
        #expect(OffsetWording.duration(summer.usualGapSeconds) == "5 h 30 min")
        #expect(outlook.gapPeriods.count == 1)
    }

    // MARK: - Shared wording

    @Test("the wording the service shares with the rows is unchanged: +9 h 30 min, UTC+5:45, 1 hour ahead")
    func sharedWordingUnchanged() {
        #expect(OffsetWording.utc(0) == "UTC")
        #expect(OffsetWording.utc(-12_600) == "UTC-3:30")
        #expect(OffsetWording.utc(20_700) == "UTC+5:45")
        #expect(OffsetWording.duration(2_700) == "45 min")
    }
}
