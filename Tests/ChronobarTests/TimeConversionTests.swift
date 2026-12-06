import Foundation
import Testing
@testable import Chronobar

@Suite("Time conversion")
struct TimeConversionTests {
    private func result(_ label: String, in results: [TimeConversionResult]) throws -> TimeConversionResult {
        try #require(results.first { $0.zone.label == label }, "no result for \(label)")
    }

    @Test("converts one instant to each zone's wall clock time, with the base zone as the reference day")
    func wallClockTimes() throws {
        let zones = [
            TestSupport.zone("London", "Europe/London", order: 0, base: true),
            TestSupport.zone("Tokyo", "Asia/Tokyo", order: 1),
            TestSupport.zone("Toronto", "America/Toronto", order: 2),
            TestSupport.zone("Dubai", "Asia/Dubai", order: 3),
            TestSupport.zone("Kolkata", "Asia/Kolkata", order: 4),
            TestSupport.zone("Kathmandu", "Asia/Kathmandu", order: 5),
        ]
        let results = TimeZoneService.convert(date: TestSupport.fixedDate, zones: zones)
        #expect(results.count == 6)

        // 23:30 UTC. Toronto is on daylight saving (UTC-4) since 07:00 UTC that day.
        let expected: [(String, String, Int, Int)] = [
            ("London", "Europe/London", 23, 30),
            ("Tokyo", "Asia/Tokyo", 8, 30),
            ("Toronto", "America/Toronto", 19, 30),
            ("Dubai", "Asia/Dubai", 3, 30),
            ("Kolkata", "Asia/Kolkata", 5, 0),
            ("Kathmandu", "Asia/Kathmandu", 5, 15),
        ]
        for (label, identifier, hour, minute) in expected {
            let r = try result(label, in: results)
            let shown = try #require(TestSupport.hourAndMinute(of: r.formattedTime, in: identifier),
                                     "could not read \(r.formattedTime)")
            #expect(shown.hour == hour && shown.minute == minute,
                    "\(label): expected \(hour):\(minute), got \(r.formattedTime)")
            #expect(r.convertedDate == TestSupport.fixedDate)
        }
    }

    @Test("badges: Tomorrow, Today and Yesterday relative to the base zone")
    func dayBadgesFromLondon() throws {
        let zones = [
            TestSupport.zone("London", "Europe/London", order: 0, base: true),
            TestSupport.zone("Tokyo", "Asia/Tokyo", order: 1),
            TestSupport.zone("Toronto", "America/Toronto", order: 2),
        ]
        let results = TimeZoneService.convert(date: TestSupport.fixedDate, zones: zones)
        let london = try result("London", in: results)
        let tokyo = try result("Tokyo", in: results)
        let toronto = try result("Toronto", in: results)
        #expect(london.dayOffset == 0 && london.dayLabel == "Today")
        #expect(tokyo.dayOffset == 1 && tokyo.dayLabel == "Tomorrow")
        #expect(toronto.dayOffset == 0 && toronto.dayLabel == "Today")
    }

    @Test("badges: Yesterday when the zone is behind the base zone's calendar day")
    func yesterdayBadge() throws {
        let zones = [
            TestSupport.zone("Tokyo", "Asia/Tokyo", order: 0, base: true),
            TestSupport.zone("London", "Europe/London", order: 1),
            TestSupport.zone("Toronto", "America/Toronto", order: 2),
        ]
        let results = TimeZoneService.convert(date: TestSupport.fixedDate, zones: zones)
        let london = try result("London", in: results)
        let toronto = try result("Toronto", in: results)
        #expect(london.dayOffset == -1 && london.dayLabel == "Yesterday")
        #expect(toronto.dayOffset == -1 && toronto.dayLabel == "Yesterday")
    }

    @Test("a base zone's own badge is always Today")
    func baseZoneIsToday() throws {
        let zones = [TestSupport.zone("Auckland", "Pacific/Auckland", order: 0, base: true)]
        let results = TimeZoneService.convert(date: TestSupport.fixedDate, zones: zones)
        #expect(results.first?.dayOffset == 0)
    }

    @Test("badge text for gaps of more than one day")
    func dayLabelBeyondOneDay() {
        let zone = TestSupport.zone("X", "Europe/London", order: 0)
        #expect(TimeConversionResult(zone: zone, convertedDate: TestSupport.fixedDate, formattedTime: "", formattedDate: "", dayOffset: 2).dayLabel == "+2d")
        #expect(TimeConversionResult(zone: zone, convertedDate: TestSupport.fixedDate, formattedTime: "", formattedDate: "", dayOffset: -3).dayLabel == "-3d")
    }

    @Test("results come back in sortOrder, and a zone with an unknown identifier is dropped")
    func orderingAndUnknownIdentifiers() {
        let zones = [
            TestSupport.zone("Toronto", "America/Toronto", order: 2),
            TestSupport.zone("Nowhere", "Mars/Olympus_Mons", order: 1),
            TestSupport.zone("London", "Europe/London", order: 0, base: true),
        ]
        let results = TimeZoneService.convert(date: TestSupport.fixedDate, zones: zones)
        #expect(results.map(\.zone.label) == ["London", "Toronto"])
    }

    @Test("with no base zone marked, the first zone by sortOrder is the reference")
    func firstZoneIsReferenceWithoutBase() throws {
        let zones = [
            TestSupport.zone("London", "Europe/London", order: 1),
            TestSupport.zone("Tokyo", "Asia/Tokyo", order: 0),
        ]
        let results = TimeZoneService.convert(date: TestSupport.fixedDate, zones: zones)
        let london = try result("London", in: results)
        #expect(london.dayOffset == -1)
    }

    @Test("the day is counted by calendar date, not by hours, across a daylight-saving change")
    func dayCountAcrossDaylightSaving() throws {
        // 00:30 UTC on 28 March 2027, as Europe/London moves to summer time at 01:00 UTC.
        let date = Date(timeIntervalSince1970: 1_806_193_800)
        let zones = [
            TestSupport.zone("London", "Europe/London", order: 0, base: true),
            TestSupport.zone("Los Angeles", "America/Los_Angeles", order: 1),
        ]
        let results = TimeZoneService.convert(date: date, zones: zones)
        #expect(try result("London", in: results).dayOffset == 0)
        #expect(try result("Los Angeles", in: results).dayOffset == -1)
    }
}
