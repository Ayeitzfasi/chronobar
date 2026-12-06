import Foundation
import Testing
@testable import Chronobar

@Suite("Default zones")
struct DefaultZonesTests {
    @Test("the defaults are Dubai, Hyderabad, London and Toronto, in that order")
    func defaultList() {
        let zones = SavedTimeZone.defaults
        #expect(zones.map(\.label) == ["Dubai", "Hyderabad", "London", "Toronto"])
        #expect(zones.map(\.identifier) == ["Asia/Dubai", "Asia/Kolkata", "Europe/London", "America/Toronto"])
        #expect(zones.map(\.sortOrder) == [0, 1, 2, 3])
    }

    @Test("Dubai is the only base zone")
    func baseZone() {
        let bases = SavedTimeZone.defaults.filter(\.isBaseZone)
        #expect(bases.map(\.label) == ["Dubai"])
    }

    @Test("every default identifier is a real time zone")
    func identifiersResolve() {
        for zone in SavedTimeZone.defaults {
            #expect(TimeZone(identifier: zone.identifier) != nil, "\(zone.identifier) is not a time zone")
        }
    }

    @Test("every city in the search list is a real time zone")
    func cityListIdentifiersResolve() {
        for city in CityTimeZoneMap.all {
            #expect(TimeZone(identifier: city.identifier) != nil, "\(city.label): \(city.identifier)")
        }
    }
}
