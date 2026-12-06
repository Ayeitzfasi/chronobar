import Foundation
import SwiftUI
import Testing
@testable import Chronobar

@Suite("Minute refresh schedule")
struct RefreshScheduleTests {
    private func calendar(_ identifier: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: identifier)!
        return calendar
    }

    @Test("part way through a minute, the next refresh is the start of the next minute")
    func midMinute() {
        #expect(RefreshSchedule.nextMinute(after: TestSupport.utc("2027-03-15T12:00:30Z")) == TestSupport.utc("2027-03-15T12:01:00Z"))
        #expect(RefreshSchedule.nextMinute(after: TestSupport.utc("2027-03-15T12:00:01Z")) == TestSupport.utc("2027-03-15T12:01:00Z"))
        #expect(RefreshSchedule.nextMinute(after: TestSupport.utc("2027-03-15T12:00:59Z")) == TestSupport.utc("2027-03-15T12:01:00Z"))
    }

    @Test("a fraction of a second before the boundary still lands on that boundary")
    func justBeforeBoundary() {
        let boundary = TestSupport.utc("2027-03-15T12:01:00Z")
        #expect(RefreshSchedule.nextMinute(after: boundary.addingTimeInterval(-0.001)) == boundary)
    }

    @Test("exactly on a boundary, the next refresh is a whole minute later, never the same instant")
    func onBoundary() {
        #expect(RefreshSchedule.nextMinute(after: TestSupport.utc("2027-03-15T12:00:00Z")) == TestSupport.utc("2027-03-15T12:01:00Z"))
    }

    @Test("it rolls over the hour, the day and the year")
    func rollovers() {
        #expect(RefreshSchedule.nextMinute(after: TestSupport.utc("2027-03-15T12:59:40Z")) == TestSupport.utc("2027-03-15T13:00:00Z"))
        #expect(RefreshSchedule.nextMinute(after: TestSupport.utc("2027-03-15T23:59:59Z")) == TestSupport.utc("2027-03-16T00:00:00Z"))
        #expect(RefreshSchedule.nextMinute(after: TestSupport.utc("2027-12-31T23:59:30Z")) == TestSupport.utc("2028-01-01T00:00:00Z"))
    }

    @Test("for any instant, the result is later, less than a minute away, and on a whole minute")
    func alwaysTheNextWholeMinute() {
        var seconds = 1_805_000_000.0
        for _ in 0..<2_000 {
            let date = Date(timeIntervalSince1970: seconds)
            let next = RefreshSchedule.nextMinute(after: date)
            #expect(next > date)
            #expect(next.timeIntervalSince(date) <= 60)
            #expect(next.timeIntervalSince1970.truncatingRemainder(dividingBy: 60) == 0)
            seconds += 37.31
        }
    }

    @Test("across a daylight-saving start or end, in zones with whole-hour and half-hour changes, every refresh is on a minute in that zone")
    func acrossDaylightSavingChanges() throws {
        let zones = ["America/Toronto", "Europe/London", "Australia/Sydney", "Australia/Adelaide",
                     "Australia/Lord_Howe", "Asia/Kolkata", "Asia/Kathmandu"]
        for identifier in zones {
            let tz = try #require(TimeZone(identifier: identifier))
            let cal = calendar(identifier)
            var from = TestSupport.utc("2027-01-01T00:00:00Z")
            var changesChecked = 0
            while changesChecked < 2, let change = tz.nextDaylightSavingTimeTransition(after: from) {
                // Walk from five minutes before the change to five minutes after it.
                var date = change.addingTimeInterval(-5 * 60 - 30)
                for _ in 0..<10 {
                    let next = RefreshSchedule.nextMinute(after: date)
                    #expect(next.timeIntervalSince(date) > 0 && next.timeIntervalSince(date) <= 60,
                            "\(identifier): \(date) -> \(next)")
                    #expect(cal.component(.second, from: next) == 0, "\(identifier): \(next) is not on a minute")
                    date = next
                }
                #expect(date > change, "\(identifier): the walk did not pass the change")
                from = change.addingTimeInterval(60)
                changesChecked += 1
            }
            if identifier != "Asia/Kolkata" && identifier != "Asia/Kathmandu" {
                #expect(changesChecked == 2, "\(identifier) should have two changes in 2027")
            }
        }
    }

    @Test("when the clocks go forward in Toronto, the refresh at 07:00 UTC reads 03:00 there")
    func clocksGoForward() {
        // US daylight saving began at 07:00 UTC on 14 March 2027: Toronto went from 01:59 to 03:00.
        let next = RefreshSchedule.nextMinute(after: TestSupport.utc("2027-03-14T06:59:30Z"))
        #expect(next == TestSupport.utc("2027-03-14T07:00:00Z"))
        let parts = calendar("America/Toronto").dateComponents([.hour, .minute, .second], from: next)
        #expect(parts.hour == 3 && parts.minute == 0 && parts.second == 0)
        #expect(RefreshSchedule.nextMinute(after: next) == TestSupport.utc("2027-03-14T07:01:00Z"))
    }

    @Test("when the clocks go back in Toronto, the repeated hour gets its minutes once each")
    func clocksGoBack() {
        // US daylight saving ended at 06:00 UTC on 7 November 2027: Toronto went from 01:59 EDT back to 01:00 EST.
        let cal = calendar("America/Toronto")
        let before = RefreshSchedule.nextMinute(after: TestSupport.utc("2027-11-07T05:59:30Z"))
        #expect(before == TestSupport.utc("2027-11-07T06:00:00Z"))
        let parts = cal.dateComponents([.hour, .minute], from: before)
        #expect(parts.hour == 1 && parts.minute == 0)
        #expect(RefreshSchedule.nextMinute(after: before) == TestSupport.utc("2027-11-07T06:01:00Z"))
    }

    @Test("the timeline schedule starts at the start date, then ticks on each minute")
    func timelineEntries() {
        let start = TestSupport.utc("2027-03-15T12:00:30Z")
        let entries = Array(MinuteTimelineSchedule().entries(from: start, mode: .normal).prefix(4))
        #expect(entries == [
            start,
            TestSupport.utc("2027-03-15T12:01:00Z"),
            TestSupport.utc("2027-03-15T12:02:00Z"),
            TestSupport.utc("2027-03-15T12:03:00Z"),
        ])
    }

    @Test("when the time shown is not live, the timeline never ticks again")
    func timelineEntriesNotLive() {
        let start = TestSupport.utc("2027-03-15T12:00:30Z")
        let entries = Array(MinuteTimelineSchedule(isLive: false).entries(from: start, mode: .normal))
        #expect(entries == [start])
    }
}
