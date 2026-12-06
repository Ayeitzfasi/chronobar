import Foundation
import Testing
@testable import Chronobar

/// "Automatic (by country)" (CB-15): each location's prayer times use its country's usual method, unless the
/// person picks one method or the organisation's profile sets `PrayerMethod`. Every date here is fixed.
@Suite("Prayer method by country")
@MainActor
struct PrayerMethodByCountryTests {
    // MARK: - Helpers

    static let automatic = PrayerSettings(isEnabled: true)
    /// Noon in Makkah on 15 March 2027.
    static let makkahNoon = PrayerTimesTests.local(2027, 3, 15, 12, in: "Asia/Riyadh")

    /// A location saved from the city list, with its country and coordinates, as `AddLocationView` saves one.
    static func listed(_ label: String) throws -> SavedTimeZone {
        let city = try #require(CityTimeZoneMap.all.first { $0.label == label }, "\(label) is on the city list")
        return SavedTimeZone(label: city.label, identifier: city.identifier, sortOrder: 0, country: city.country,
                             latitude: city.latitude, longitude: city.longitude)
    }

    static func times(_ place: SavedTimeZone, at date: Date, _ settings: PrayerSettings) -> [ScheduledPrayer] {
        PrayerTimesTests.todaysTimes(place, at: date, settings: settings)
    }

    static func reference(_ name: String) throws -> AdhanReference {
        let url = try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
        return try JSONDecoder().decode(AdhanReference.self, from: Data(contentsOf: url))
    }

    // MARK: - Adhan's reference cases, under Automatic

    /// Makkah, Doha and London saved with their country and the reference's own coordinates, under Automatic
    /// and no method picked: each gets its reference's method from its country, and every time on every day
    /// matches Adhan's reference file to the minute.
    @Test("under Automatic, Makkah gets Umm al-Qura and matches Adhan's Makkah reference to the minute; Doha and London too",
          arguments: [("Makkah-UmmAlQura", "Saudi Arabia", CalculationMethod.ummAlQura),
                      ("Doha-Qatar", "Qatar", .qatar),
                      ("London-MoonsightingCommittee", "United Kingdom", .moonsightingCommittee)])
    func automaticMatchesReference(_ name: String, _ country: String, _ expected: CalculationMethod) throws {
        let reference = try Self.reference(name)
        let zone = try #require(TimeZone(identifier: reference.params.timezone))
        let place = SavedTimeZone(label: name, identifier: reference.params.timezone, sortOrder: 0, country: country,
                                  latitude: reference.params.latitude, longitude: reference.params.longitude)
        var settings = Self.automatic
        settings.madhab = reference.params.madhab == "Hanafi" ? .hanafi : .shafi
        #expect(settings.method == .automatic)
        #expect(settings.calculationMethod(for: place) == expected)

        #expect(!reference.times.isEmpty)
        for day in reference.times {
            let parts = day.date.split(separator: "-").compactMap { Int($0) }
            let noon = PrayerTimesTests.local(parts[0], parts[1], parts[2], 12, in: reference.params.timezone)
            let today = Self.times(place, at: noon, settings)
            #expect(today.map(\.prayer) == Prayer.allCases, "\(name) \(day.date): six times in order")
            for scheduled in today {
                #expect(PrayerTimesTests.clock(scheduled.date, in: zone) == day.expected(scheduled.prayer),
                        "\(name) \(day.date) \(PrayerWording.name(scheduled.prayer))")
            }
        }
    }

    @Test("Mecca from the city list, and a 1.0 save of it with no country, both get Umm al-Qura")
    func meccaFromTheList() throws {
        let listed = try Self.listed("Mecca")
        #expect(listed.country == "Saudi Arabia")
        let bare = SavedTimeZone(label: "Mecca", identifier: "Asia/Riyadh", sortOrder: 0)   // as 1.0 saved it
        for place in [listed, bare] {
            #expect(Self.automatic.calculationMethod(for: place) == .ummAlQura)
            #expect(Self.times(place, at: Self.makkahNoon, Self.automatic)
                    == Self.times(place, at: Self.makkahNoon, PrayerSettings(isEnabled: true, method: .fixed(.ummAlQura))))
        }
    }

    // MARK: - The table's other rows

    /// A city in each of nine other rows: its times are worked out with its row's method, and differ from
    /// Muslim World League's (so the method reaches Adhan, not just the label).
    @Test("a city in each other row gets its row's method",
          arguments: [("Karachi", CalculationMethod.karachi), ("Cairo", .egyptian), ("Dubai", .dubai),
                      ("Doha", .qatar), ("Kuwait City", .kuwait), ("Kuala Lumpur", .singapore),
                      ("Jakarta", .singapore), ("Istanbul", .turkey), ("Tehran", .tehran),
                      ("Toronto", .moonsightingCommittee), ("New York", .moonsightingCommittee)])
    func rows(_ label: String, _ expected: CalculationMethod) throws {
        let place = try Self.listed(label)
        #expect(Self.automatic.calculationMethod(for: place) == expected)
        let noon = PrayerTimesTests.local(2027, 3, 15, 12, in: place.identifier)
        let automatic = Self.times(place, at: noon, Self.automatic)
        #expect(automatic.count == 6)
        #expect(automatic == Self.times(place, at: noon, PrayerSettings(isEnabled: true, method: .fixed(expected))))
        #expect(automatic != Self.times(place, at: noon, PrayerSettings(isEnabled: true, method: .fixed(.muslimWorldLeague))))
    }

    @Test("the default places, saved with no country, take theirs from the city list")
    func defaultPlaces() {
        let methods = SavedTimeZone.defaults.map { Self.automatic.calculationMethod(for: $0) }
        // Dubai, Hyderabad, London, Toronto.
        #expect(methods == [.dubai, .muslimWorldLeague, .moonsightingCommittee, .moonsightingCommittee])
    }

    // MARK: - Muslim World League when the table has nothing

    @Test("a country in no row, and a location with no country, get Muslim World League")
    func noRow() throws {
        #expect(PrayerMethodByCountry.methods["Brunei"] == nil)
        #expect(PrayerMethodByCountry.method(forCountry: "Brunei") == .muslimWorldLeague)
        #expect(PrayerMethodByCountry.method(forCountry: nil) == .muslimWorldLeague)

        // A managed location with a country the table does not have, and coordinates of its own.
        let brunei = SavedTimeZone(label: "Bandar Seri Begawan", identifier: "Asia/Brunei", sortOrder: 0,
                                   country: "Brunei", latitude: 4.89, longitude: 114.94, isManaged: true)
        #expect(Self.automatic.calculationMethod(for: brunei) == .muslimWorldLeague)
        let noon = PrayerTimesTests.local(2027, 3, 15, 12, in: "Asia/Brunei")
        #expect(Self.times(brunei, at: noon, Self.automatic)
                == Self.times(brunei, at: noon, PrayerSettings(isEnabled: true, method: .fixed(.muslimWorldLeague))))

        // A country Adhan leaves unclear.
        #expect(Self.automatic.calculationMethod(for: try Self.listed("Mexico City")) == .muslimWorldLeague)
    }

    @Test("a bare time zone uses the city list's country when its name and zone match one, else Muslim World League")
    func bareZones() {
        let kamchatka = SavedTimeZone(label: "Kamchatka", identifier: "Asia/Kamchatka", sortOrder: 0)
        #expect(CityTimeZoneMap.country(of: kamchatka) == nil)
        #expect(Self.automatic.calculationMethod(for: kamchatka) == .muslimWorldLeague)

        // "Asia/Riyadh" typed as a zone is named "Riyadh", which is the list's Riyadh: Saudi Arabia.
        let riyadh = SavedTimeZone(label: SavedTimeZone.defaultLabel(for: "Asia/Riyadh"), identifier: "Asia/Riyadh", sortOrder: 0)
        #expect(CityTimeZoneMap.country(of: riyadh) == "Saudi Arabia")
        #expect(Self.automatic.calculationMethod(for: riyadh) == .ummAlQura)

        // The same zone under another name matches no city.
        let renamed = SavedTimeZone(label: "Office", identifier: "Asia/Riyadh", sortOrder: 0)
        #expect(Self.automatic.calculationMethod(for: renamed) == .muslimWorldLeague)
    }

    // MARK: - The table itself

    @Test("the table covers every country on the city list, each once, with only the methods the settings offer")
    func tableCoversTheCityList() {
        let cityCountries = Set(CityTimeZoneMap.all.map(\.country))
        let listed = PrayerMethodByCountry.listedCountries
        #expect(Set(listed) == cityCountries, "every country on the city list, and no other")
        #expect(listed.count == Set(listed).count, "no country listed twice")
        #expect(PrayerMethodByCountry.methods.count == cityCountries.count)
        #expect(Set(PrayerMethodByCountry.methods.values).isSubset(of: PrayerSettings.methods))
        for country in PrayerMethodByCountry.unclear {
            #expect(PrayerMethodByCountry.methods[country] == .muslimWorldLeague, "\(country) is unclear: Muslim World League")
        }
    }

    @Test("the research note lists every country with the same method as the table")
    func researchNoteMatchesTheTable() throws {
        let url = TestSupport.repositoryRoot.appendingPathComponent("docs/research/2026-12-06-prayer-method-by-country.md")
        let note = try String(contentsOf: url, encoding: .utf8)
        // Rows of the note's table: "| Country | Method |".
        var noted: [String: String] = [:]
        for line in note.split(separator: "\n") where line.hasPrefix("| ") {
            let cells = line.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }
            guard cells.count >= 2, cells[0] != "Country", !cells[0].hasPrefix("---") else { continue }
            noted[cells[0]] = cells[1]
        }
        for (country, method) in PrayerMethodByCountry.methods {
            #expect(noted[country] == method.displayName, "\(country)")
        }
        #expect(noted.count == PrayerMethodByCountry.methods.count)
    }

    // MARK: - A picked method, and the organisation's

    @Test("a picked method overrides Automatic for every location")
    func pickedMethod() throws {
        let places = try ["Mecca", "Karachi", "Toronto", "Berlin"].map(Self.listed)
        let picked = PrayerSettings(isEnabled: true, method: .fixed(.egyptian))
        for place in places {
            #expect(picked.calculationMethod(for: place) == .egyptian, "\(place.label)")
            let noon = PrayerTimesTests.local(2027, 3, 15, 12, in: place.identifier)
            #expect(Self.times(place, at: noon, picked)
                    == PrayerTimesTests.todaysTimes(SavedTimeZone(label: "Nowhere", identifier: place.identifier, sortOrder: 0,
                                                                  latitude: place.latitude, longitude: place.longitude),
                                                    at: noon, settings: picked),
                    "a place with no country gets the same times: the country plays no part")
        }

        let state = TestSupport.makeState(store: TestSupport.InMemoryStore(), savedZones: places)
        state.prayerSettings.isEnabled = true
        #expect(state.automaticPrayerMethod(for: places[0]) == .ummAlQura, "Automatic: the card names the method")
        state.prayerSettings.method = .fixed(.egyptian)
        #expect(places.allSatisfy { state.automaticPrayerMethod(for: $0) == nil }, "one method: the cards name none")
    }

    @Test("a managed PrayerMethod overrides Automatic and a picked method, and is locked")
    func managedMethod() throws {
        let mecca = try Self.listed("Mecca")
        for personal in ["automatic", "karachi"] {
            let store = TestSupport.InMemoryStore(
                [PersistenceService.prayerEnabledKey: true, PersistenceService.prayerMethodKey: personal],
                managed: [ManagedSettings.prayerMethodKey: "turkey"])
            let state = TestSupport.makeState(store: store, savedZones: [mecca])
            #expect(state.managed.isPrayerMethodLocked)
            #expect(state.prayerSettings.method == .fixed(.turkey), "over \(personal)")
            #expect(state.prayerSettings.calculationMethod(for: mecca) == .turkey)

            state.prayerSettings.method = .automatic
            #expect(state.prayerSettings.method == .fixed(.turkey), "locked: it goes straight back")
            #expect(store.string(forKey: PersistenceService.prayerMethodKey) == personal, "the person's own is kept")
        }
    }

    @Test("a managed \"automatic\" works too: locked, and each place gets its country's method")
    func managedAutomatic() throws {
        let managed = ManagedSettings([ManagedSettings.prayerMethodKey: "automatic"])
        #expect(managed.prayerMethod == .automatic && managed.isPrayerMethodLocked)
        let merged = managed.merged(zones: [], prayer: PrayerSettings(isEnabled: true, method: .fixed(.karachi)))
        #expect(merged.prayer.method == .automatic)

        let mecca = try Self.listed("Mecca"), toronto = try Self.listed("Toronto")
        let store = TestSupport.InMemoryStore(
            [PersistenceService.prayerEnabledKey: true, PersistenceService.prayerMethodKey: "karachi"],
            managed: [ManagedSettings.prayerMethodKey: "automatic"])
        let state = TestSupport.makeState(store: store, savedZones: [mecca, toronto])
        #expect(state.prayerSettings.method == .automatic)
        #expect(state.prayerSettings.calculationMethod(for: mecca) == .ummAlQura)
        #expect(state.prayerSettings.calculationMethod(for: toronto) == .moonsightingCommittee)
        #expect(state.automaticPrayerMethod(for: mecca) == .ummAlQura, "the card names the method under a managed Automatic too")

        state.prayerSettings.method = .fixed(.karachi)
        #expect(state.prayerSettings.method == .automatic, "locked: it goes straight back")
        #expect(PersistenceService(store: store).loadPrayerSettings().method == .fixed(.karachi), "the person's own is kept")

        // Values the app does not offer lock nothing.
        for bad in ["Automatic", "auto", "other", ""] {
            #expect(ManagedSettings([ManagedSettings.prayerMethodKey: bad]).prayerMethod == nil, "\(bad)")
        }
    }

    // MARK: - Settings saved before this change

    @Test("a method saved before this change: Muslim World League (the old default) reads as Automatic, any other is kept")
    func earlierSaves() {
        func loaded(_ values: [String: Any]) -> PrayerMethodChoice {
            PersistenceService(store: TestSupport.InMemoryStore(values)).loadPrayerSettings().method
        }
        let earlier = PersistenceService.earlierPrayerMethodKey
        #expect(earlier == "chronobar.prayer.method", "task 5's key")
        #expect(loaded([earlier: "muslimWorldLeague"]) == .automatic)
        #expect(loaded([earlier: "karachi"]) == .fixed(.karachi))
        #expect(loaded([earlier: "ummAlQura"]) == .fixed(.ummAlQura))
        #expect(loaded([earlier: "other"]) == .automatic)
        #expect(loaded([:]) == .automatic, "nothing saved: Automatic")

        // Once saved by this version, the new key decides, and a deliberate Muslim World League stays.
        #expect(loaded([earlier: "karachi", PersistenceService.prayerMethodKey: "automatic"]) == .automatic)
        #expect(loaded([earlier: "karachi", PersistenceService.prayerMethodKey: "muslimWorldLeague"]) == .fixed(.muslimWorldLeague))
    }

    @Test("after an update, the earlier pick shows, the next save writes the new key, and the old key is left as it was")
    func updateThenSave() {
        let store = TestSupport.InMemoryStore([PersistenceService.prayerEnabledKey: true,
                                               PersistenceService.earlierPrayerMethodKey: "tehran",
                                               PersistenceService.prayerAsrKey: "standard"])
        let state = TestSupport.makeState(store: store)
        #expect(state.prayerSettings.method == .fixed(.tehran))
        // A launch whose settings differ from the defaults saves them (AppState's didSet runs for the
        // published value set in init), so the new key may already hold the same choice; either way a
        // restart reads it back unchanged.
        #expect([nil, "tehran"].contains(store.string(forKey: PersistenceService.prayerMethodKey)))
        #expect(TestSupport.makeState(store: store).prayerSettings.method == .fixed(.tehran))

        state.prayerSettings.method = .fixed(.muslimWorldLeague)
        #expect(store.string(forKey: PersistenceService.prayerMethodKey) == "muslimWorldLeague")
        #expect(store.string(forKey: PersistenceService.earlierPrayerMethodKey) == "tehran", "the old key is never written")
        #expect(TestSupport.makeState(store: store).prayerSettings.method == .fixed(.muslimWorldLeague),
                "a Muslim World League picked now survives a restart")

        state.prayerSettings.method = .automatic
        #expect(store.string(forKey: PersistenceService.prayerMethodKey) == "automatic")
        #expect(TestSupport.makeState(store: store).prayerSettings.method == .automatic)
    }

    // MARK: - Showing the method

    @Test("under Automatic the card names the method, and says it to VoiceOver")
    func showsTheMethod() throws {
        let mecca = try Self.listed("Mecca")
        let state = TestSupport.makeState(store: TestSupport.InMemoryStore(), savedZones: [mecca])
        #expect(state.automaticPrayerMethod(for: mecca) == nil, "the layer is off")
        state.prayerSettings.isEnabled = true
        let method = try #require(state.automaticPrayerMethod(for: mecca))
        #expect(method.displayName == "Umm al-Qura")
        #expect(PrayerWording.spokenMethod(method) == "Calculation method: Umm al-Qura")

        let zone = try #require(TimeZone(identifier: "Asia/Riyadh"))
        let outlook = try #require(state.prayerOutlook(for: mecca, at: Self.makkahNoon))
        let spoken = PrayerWording.spokenSummary(outlook, in: zone, at: Self.makkahNoon, method: method)
        #expect(spoken.hasSuffix(". Calculation method: Umm al-Qura"))
        #expect(PrayerWording.spokenSummary(outlook, in: zone, at: Self.makkahNoon) == String(spoken.dropLast(". Calculation method: Umm al-Qura".count)))
        #expect(PrayerWording.spokenSummary(.needsCity, in: zone, at: Self.makkahNoon, method: method) == PrayerWording.needsCity)
    }

    @Test("two places with different methods are each worked out once a day")
    func cachePerMethod() throws {
        let mecca = try Self.listed("Mecca"), jeddah = try Self.listed("Jeddah"), cairo = try Self.listed("Cairo")
        let state = TestSupport.makeState(store: TestSupport.InMemoryStore(), savedZones: [mecca, jeddah, cairo])
        state.prayerSettings.isEnabled = true
        for minute in 0..<60 {
            for place in [mecca, jeddah, cairo] {
                _ = state.prayerOutlook(for: place, at: Self.makkahNoon.addingTimeInterval(Double(minute) * 60))
            }
        }
        #expect(state.prayerCalculationCount == 3)
    }
}
