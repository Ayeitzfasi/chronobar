import Foundation
import Testing
@testable import Chronobar

@Suite("City list")
struct CityListTests {
    /// Every city Chronobar 1.0 offered, with its zone. None may go.
    private static let version1Cities: [String: String] = [
        "Abu Dhabi": "Asia/Dubai", "Amsterdam": "Europe/Amsterdam", "Athens": "Europe/Athens", "Auckland": "Pacific/Auckland",
        "Baghdad": "Asia/Baghdad", "Bangalore": "Asia/Kolkata", "Bangkok": "Asia/Bangkok", "Beijing": "Asia/Shanghai",
        "Berlin": "Europe/Berlin", "Bogota": "America/Bogota", "Brussels": "Europe/Brussels",
        "Buenos Aires": "America/Argentina/Buenos_Aires", "Cairo": "Africa/Cairo", "Chennai": "Asia/Kolkata",
        "Chicago": "America/Chicago", "Colombo": "Asia/Colombo", "Copenhagen": "Europe/Copenhagen", "Dallas": "America/Chicago",
        "Dhaka": "Asia/Dhaka", "Dubai": "Asia/Dubai", "Dublin": "Europe/Dublin", "Frankfurt": "Europe/Berlin",
        "Helsinki": "Europe/Helsinki", "Hong Kong": "Asia/Hong_Kong", "Houston": "America/Chicago", "Hyderabad": "Asia/Kolkata",
        "Istanbul": "Europe/Istanbul", "Jakarta": "Asia/Jakarta", "Johannesburg": "Africa/Johannesburg", "Karachi": "Asia/Karachi",
        "Kathmandu": "Asia/Kathmandu", "Kolkata": "Asia/Kolkata", "Kuala Lumpur": "Asia/Kuala_Lumpur", "Kuwait City": "Asia/Kuwait",
        "Lagos": "Africa/Lagos", "Lahore": "Asia/Karachi", "Lima": "America/Lima", "Lisbon": "Europe/Lisbon",
        "London": "Europe/London", "Los Angeles": "America/Los_Angeles", "Madrid": "Europe/Madrid", "Manila": "Asia/Manila",
        "Melbourne": "Australia/Melbourne", "Mexico City": "America/Mexico_City", "Miami": "America/New_York", "Milan": "Europe/Rome",
        "Moscow": "Europe/Moscow", "Mumbai": "Asia/Kolkata", "Nairobi": "Africa/Nairobi", "New Delhi": "Asia/Kolkata",
        "New York": "America/New_York", "Osaka": "Asia/Tokyo", "Oslo": "Europe/Oslo", "Paris": "Europe/Paris",
        "Perth": "Australia/Perth", "Pune": "Asia/Kolkata", "Riyadh": "Asia/Riyadh", "Rome": "Europe/Rome",
        "San Francisco": "America/Los_Angeles", "Santiago": "America/Santiago", "Sao Paulo": "America/Sao_Paulo",
        "Seattle": "America/Los_Angeles", "Seoul": "Asia/Seoul", "Shanghai": "Asia/Shanghai", "Singapore": "Asia/Singapore",
        "Stockholm": "Europe/Stockholm", "Sydney": "Australia/Sydney", "Taipei": "Asia/Taipei", "Tehran": "Asia/Tehran",
        "Tel Aviv": "Asia/Jerusalem", "Tokyo": "Asia/Tokyo", "Toronto": "America/Toronto", "Vancouver": "America/Vancouver",
        "Vienna": "Europe/Vienna", "Warsaw": "Europe/Warsaw", "Washington DC": "America/New_York", "Zurich": "Europe/Zurich",
    ]

    /// Cities whose longitude is more than 3 hours from their zone's standard offset on purpose, with why.
    /// A country that keeps one zone across a wide span of longitudes needs an entry here; so does a city
    /// a long way from the middle of its zone. Nothing in the list needs one today, and the test below
    /// fails if an entry is not needed, so this list cannot go stale.
    private static let longitudeExceptions: [String: String] = [:]

    private let cities = CityTimeZoneMap.all

    @Test("there are at least 150 cities")
    func enoughCities() {
        #expect(cities.count >= 150, "only \(cities.count) cities")
    }

    @Test("every city that 1.0 offered is still there, in the same zone")
    func version1CitiesKept() {
        for (label, identifier) in Self.version1Cities {
            let city = cities.first { $0.label == label }
            #expect(city != nil, "\(label) is missing")
            #expect(city?.identifier == identifier, "\(label) moved from \(identifier) to \(city?.identifier ?? "-")")
        }
        #expect(Self.version1Cities.count == 77, "1.0 offered 77 cities; this list must name them all")
    }

    @Test("names are unique, and every city has a country")
    func namesAndCountries() {
        #expect(Set(cities.map(\.label)).count == cities.count, "two cities share a name")
        #expect(Set(cities.map(\.id)).count == cities.count)
        for city in cities {
            #expect(!city.country.trimmingCharacters(in: .whitespaces).isEmpty, "\(city.label) has no country")
        }
    }

    @Test("every zone identifier is a real time zone")
    func identifiersResolve() {
        for city in cities {
            #expect(TimeZone(identifier: city.identifier) != nil, "\(city.label): \(city.identifier)")
        }
    }

    @Test("coordinates are on the globe and written to 2 decimal places")
    func coordinatesAreValid() {
        for city in cities {
            #expect((-90.0...90.0).contains(city.latitude), "\(city.label) latitude \(city.latitude)")
            #expect((-180.0...180.0).contains(city.longitude), "\(city.label) longitude \(city.longitude)")
            #expect(abs(city.latitude * 100 - (city.latitude * 100).rounded()) < 1e-6, "\(city.label) latitude has more than 2 decimals")
            #expect(abs(city.longitude * 100 - (city.longitude * 100).rounded()) < 1e-6, "\(city.label) longitude has more than 2 decimals")
        }
    }

    /// How far (in hours, the short way round the globe) a city's longitude is from its zone's standard offset.
    /// Solar time runs 1 hour for every 15 degrees east. Standard means with daylight saving taken off.
    private func longitudeGapHours(_ city: CityTimeZone) -> Double? {
        guard let zone = TimeZone(identifier: city.identifier) else { return nil }
        let date = TestSupport.fixedDate
        let standardOffsetHours = Double(zone.secondsFromGMT(for: date) - Int(zone.daylightSavingTimeOffset(for: date))) / 3600
        var gap = (city.longitude / 15 - standardOffsetHours).truncatingRemainder(dividingBy: 24)
        if gap > 12 { gap -= 24 }
        if gap < -12 { gap += 24 }
        return gap
    }

    @Test("every city's longitude fits its zone's standard offset within 3 hours, bar the listed exceptions")
    func longitudeFitsZone() {
        for city in cities where Self.longitudeExceptions[city.label] == nil {
            let gap = longitudeGapHours(city) ?? 99
            #expect(abs(gap) <= 3, "\(city.label) (\(city.longitude)) is \(gap) h from \(city.identifier)'s standard offset: a wrong sign or swapped numbers?")
        }
    }

    @Test("every listed longitude exception is a real city and really needs its exception")
    func exceptionsAreNeeded() {
        for (label, reason) in Self.longitudeExceptions {
            let city = cities.first { $0.label == label }
            #expect(city != nil, "\(label) is not in the list")
            if let city, let gap = longitudeGapHours(city) {
                #expect(abs(gap) > 3, "\(label) fits its zone (\(gap) h); drop the exception: \(reason)")
            }
        }
    }

    @Test("the check does catch a wrong sign and swapped coordinates")
    func checkCatchesMistakes() {
        let newYork = cities.first { $0.label == "New York" }!
        let wrongSign = CityTimeZone(label: newYork.label, country: newYork.country, latitude: newYork.latitude,
                                     longitude: -newYork.longitude, identifier: newYork.identifier)
        let swapped = CityTimeZone(label: newYork.label, country: newYork.country, latitude: newYork.longitude,
                                   longitude: newYork.latitude, identifier: newYork.identifier)
        #expect(abs(longitudeGapHours(newYork)!) <= 3)
        #expect(abs(longitudeGapHours(wrongSign)!) > 3)
        #expect(abs(longitudeGapHours(swapped)!) > 3)
    }

    @Test("hemispheres are right for a handful of known cities")
    func knownPositions() {
        func city(_ label: String) -> CityTimeZone { cities.first { $0.label == label }! }
        #expect(city("Sydney").latitude < 0 && city("Sydney").longitude > 0)
        #expect(city("Buenos Aires").latitude < 0 && city("Buenos Aires").longitude < 0)
        #expect(city("New York").latitude > 0 && city("New York").longitude < 0)
        #expect(city("Nairobi").latitude < 0 && city("Nairobi").longitude > 0)
        #expect(city("London").latitude > 51 && abs(city("London").longitude) < 1)
        #expect(city("Cape Town").latitude < 0 && city("Cape Town").longitude > 0)
    }

    // MARK: - Search

    @Test("searching a city name finds it first; a name that starts with the text beats one that contains it")
    func searchByCity() {
        #expect(CityTimeZoneMap.search("Mumbai").first?.label == "Mumbai")
        let results = CityTimeZoneMap.search("mon").map(\.label)
        #expect(results.first == "Monterrey" || results.first == "Montevideo" || results.first == "Montreal")
        #expect(results.contains("Edmonton"))
        let startsWith = results.firstIndex { $0.lowercased().hasPrefix("mon") }!
        let containsOnly = results.firstIndex { !$0.lowercased().hasPrefix("mon") && $0.lowercased().contains("mon") }!
        #expect(startsWith < containsOnly)
    }

    @Test("searching a country finds its cities")
    func searchByCountry() {
        let india = CityTimeZoneMap.search("india").map(\.label)
        for expected in ["Mumbai", "Bangalore", "New Delhi", "Hyderabad", "Kolkata", "Pune"] {
            #expect(india.contains(expected), "\(expected) not found by country")
        }
        #expect(CityTimeZoneMap.search("turkey").map(\.label) == ["Istanbul"])
        #expect(CityTimeZoneMap.search("United Arab Emirates").map(\.label).sorted() == ["Abu Dhabi", "Dubai"])
    }

    @Test("search ignores case and accents, and an empty search lists every city")
    func searchIsForgiving() {
        #expect(CityTimeZoneMap.search("SAO PAULO").first?.label == "Sao Paulo")
        #expect(CityTimeZoneMap.search("são paulo").first?.label == "Sao Paulo")
        #expect(CityTimeZoneMap.search("  tokyo  ").first?.label == "Tokyo")
        #expect(CityTimeZoneMap.search("").count == cities.count)
        #expect(CityTimeZoneMap.search("   ").count == cities.count)
        #expect(CityTimeZoneMap.search("zzzz").isEmpty)
    }

    @Test("typing a zone name finds it, exact name first, with spaces taken as underscores")
    func searchByZoneName() {
        #expect(CityTimeZoneMap.zoneIdentifiers(matching: "Asia/Dubai").first == "Asia/Dubai")
        #expect(CityTimeZoneMap.zoneIdentifiers(matching: "asia/dubai").first == "Asia/Dubai")
        #expect(CityTimeZoneMap.zoneIdentifiers(matching: "america/new york").first == "America/New_York")
        #expect(CityTimeZoneMap.zoneIdentifiers(matching: "Asia/Kolkata").first == "Asia/Kolkata", "macOS lists it as Asia/Calcutta")
        #expect(CityTimeZoneMap.zoneIdentifiers(matching: "Kolkata").contains("Asia/Kolkata"))
        #expect(CityTimeZoneMap.zoneIdentifiers(matching: "x").isEmpty)
        #expect(CityTimeZoneMap.zoneIdentifiers(matching: "mu").isEmpty, "two letters match half the list")
        #expect(CityTimeZoneMap.zoneIdentifiers(matching: "not a zone").isEmpty)
        #expect(CityTimeZoneMap.zoneIdentifiers(matching: "../x").isEmpty, "a path is never a zone name")
        #expect(CityTimeZoneMap.zoneIdentifiers(matching: "asia/", limit: 5).count == 5)
    }

    @Test("a saved location is matched to its city, so a 1.0 save can show a country")
    func cityForSavedZone() {
        let saved = SavedTimeZone(label: "Hyderabad", identifier: "Asia/Kolkata", sortOrder: 1)
        #expect(CityTimeZoneMap.city(for: saved)?.country == "India")
        let renamed = SavedTimeZone(label: "My office", identifier: "Asia/Kolkata", sortOrder: 1)
        #expect(CityTimeZoneMap.city(for: renamed) == nil)
    }
}
