import Foundation
import Testing
@testable import Chronobar

/// One of Adhan's reference files: a place, the parameters, and the expected times for a set of days.
/// The files in `Fixtures/` are copied unchanged from Adhan's `Tests/Resources/Times/` (see `Fixtures/ADHAN-SOURCE.md`).
/// `PrayerMethodByCountryTests` reads them too.
struct AdhanReference: Decodable {
    struct Params: Decodable {
        let latitude: Double
        let longitude: Double
        let timezone: String
        let method: String
        let madhab: String
        let highLatitudeRule: String
    }
    struct Day: Decodable {
        let date: String
        let fajr, sunrise, dhuhr, asr, maghrib, isha: String
        func expected(_ prayer: Prayer) -> String {
            switch prayer {
            case .fajr: return fajr
            case .sunrise: return sunrise
            case .dhuhr: return dhuhr
            case .asr: return asr
            case .maghrib: return maghrib
            case .isha: return isha
            }
        }
    }
    let params: Params
    let times: [Day]
}

@Suite("Prayer times layer")
@MainActor
struct PrayerTimesTests {
    // MARK: - Helpers

    /// A saved place with its coordinates, as one added from the city list is saved.
    static func place(_ label: String, _ identifier: String, _ latitude: Double, _ longitude: Double) -> SavedTimeZone {
        TestSupport.zone(label, identifier, order: 0, latitude: latitude, longitude: longitude)
    }

    static let london = place("London", "Europe/London", 51.51, -0.13)
    static let on = PrayerSettings(isEnabled: true)

    /// "h:mm a" in `zone`, as Adhan's reference files write times.
    static func clock(_ date: Date, in zone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = zone
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }

    /// The app's own times for `place` on its local day containing `date`.
    static func todaysTimes(_ place: SavedTimeZone, at date: Date, settings: PrayerSettings = on) -> [ScheduledPrayer] {
        guard case let .times(today, _, _) = PrayerTimesCache().outlook(for: place, at: date, settings: settings) else { return [] }
        return today
    }

    // MARK: - Adhan's reference cases

    /// Every prayer on every day of each reference file, through the app's own service (the same path the
    /// window takes: the place's local day, the method, the Asr choice and the recommended high-latitude rule),
    /// must match to the minute. Dubai-Gulf is not one of the three: Adhan's own test allows it a minute of
    /// variance, and 27 of its 72 times are a minute off, so it cannot be held to the minute.
    @Test("the app's prayer service matches Adhan's reference times to the minute",
          arguments: ["Doha-Qatar", "Makkah-UmmAlQura", "London-MoonsightingCommittee"])
    func matchesReference(_ name: String) throws {
        let reference = try Self.reference(name)
        let methods: [String: CalculationMethod] = ["Qatar": .qatar, "UmmAlQura": .ummAlQura,
                                                    "MoonsightingCommittee": .moonsightingCommittee]
        let method = try #require(methods[reference.params.method])
        #expect(PrayerSettings.methods.contains(method), "the settings offer the reference's method")
        let settings = PrayerSettings(isEnabled: true, method: .fixed(method),
                                      madhab: reference.params.madhab == "Hanafi" ? .hanafi : .shafi)
        let zone = try #require(TimeZone(identifier: reference.params.timezone))
        let place = Self.place(name, reference.params.timezone, reference.params.latitude, reference.params.longitude)

        // The reference was made with the middle-of-the-night rule. The app uses Adhan's recommended rule,
        // which is the same below 48 degrees; London is above it, but the Moonsighting Committee method uses
        // its own seasonal twilight there and no high-latitude rule, so the times do not depend on it.
        let coordinates = try #require(PrayerTimesService.coordinates(of: place, in: zone))
        if method != .moonsightingCommittee {
            #expect(HighLatitudeRule.recommended(for: coordinates).rawValue.lowercased() == reference.params.highLatitudeRule.lowercased())
        }
        Self.expectMatches(reference, name: name, place: place, settings: settings)
    }

    /// One of Adhan's reference files in `Fixtures/`, by name ("Makkah-UmmAlQura").
    static func reference(_ name: String) throws -> AdhanReference {
        let url = try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
        return try JSONDecoder().decode(AdhanReference.self, from: Data(contentsOf: url))
    }

    /// Checks every prayer on every day of `reference`, worked out for `place` with `settings` through the
    /// app's own service, against the reference's times to the minute.
    static func expectMatches(_ reference: AdhanReference, name: String, place: SavedTimeZone, settings: PrayerSettings) {
        guard let zone = TimeZone(identifier: reference.params.timezone) else {
            Issue.record("\(name): unknown zone \(reference.params.timezone)"); return
        }
        #expect(!reference.times.isEmpty)
        for day in reference.times {
            let parts = day.date.split(separator: "-").compactMap { Int($0) }
            let noon = TestSupport.local(parts[0], parts[1], parts[2], 12, in: reference.params.timezone)
            let today = todaysTimes(place, at: noon, settings: settings)
            #expect(today.map(\.prayer) == Prayer.allCases, "\(name) \(day.date): six times in order")
            for scheduled in today {
                #expect(clock(scheduled.date, in: zone) == day.expected(scheduled.prayer),
                        "\(name) \(day.date) \(PrayerWording.name(scheduled.prayer))")
            }
        }
    }

    // MARK: - The next prayer

    @Test("each prayer is named Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha, in that order")
    func names() {
        #expect(Prayer.allCases.map(PrayerWording.name) == ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"])
    }

    @Test("after Isha, the next prayer is the next day's Fajr, and today's six times stay today's")
    func afterIshaIsTomorrowsFajr() throws {
        let midday = TestSupport.local(2027, 3, 15, 12, in: "Europe/London")
        let today = Self.todaysTimes(Self.london, at: midday)
        let isha = try #require(today.last)
        #expect(isha.prayer == .isha)

        let tomorrowNoon = TestSupport.local(2027, 3, 16, 12, in: "Europe/London")
        let tomorrowsFajr = try #require(Self.todaysTimes(Self.london, at: tomorrowNoon).first)

        let afterIsha = isha.date.addingTimeInterval(60)
        let outlook = PrayerTimesCache().outlook(for: Self.london, at: afterIsha, settings: Self.on)
        #expect(outlook == .times(today: today, next: ScheduledPrayer(prayer: .fajr, date: tomorrowsFajr.date), nextIsTomorrow: true))
        #expect(PrayerWording.panelLine(outlook, in: TimeZone(identifier: "Europe/London")!)?.hasSuffix(" tomorrow") == true)

        // At the minute of Isha itself, Isha has begun: the next one is still tomorrow's Fajr.
        guard case let .times(_, atIshaNext, atIshaTomorrow) = PrayerTimesCache().outlook(for: Self.london, at: isha.date, settings: Self.on) else {
            Issue.record("no times at Isha"); return
        }
        #expect(atIshaNext.prayer == .fajr && atIshaTomorrow)

        // A minute before Isha, Isha is next, today.
        guard case let .times(_, beforeNext, beforeTomorrow) = PrayerTimesCache().outlook(for: Self.london, at: isha.date.addingTimeInterval(-60), settings: Self.on) else {
            Issue.record("no times before Isha"); return
        }
        #expect(beforeNext == isha && !beforeTomorrow)
    }

    @Test("after local midnight and before Fajr, the next prayer is that day's Fajr")
    func afterMidnightIsTodaysFajr() throws {
        let earlyMorning = TestSupport.local(2027, 3, 16, 1, 30, in: "Asia/Dubai")
        let dubai = Self.place("Dubai", "Asia/Dubai", 25.20, 55.27)
        guard case let .times(today, next, isTomorrow) = PrayerTimesCache().outlook(for: dubai, at: earlyMorning, settings: Self.on) else {
            Issue.record("no times"); return
        }
        #expect(next == today.first && next.prayer == .fajr && !isTomorrow)
        #expect(PrayerTimesService.day(of: next.date, in: TimeZone(identifier: "Asia/Dubai")!).day == 16, "Fajr on the 16th, Dubai's own today")
    }

    @Test("Sunrise is never the next prayer: between Fajr and sunrise, and at sunrise, the next is Dhuhr")
    func sunriseIsNeverNext() throws {
        let midday = TestSupport.local(2027, 3, 15, 12, in: "Europe/London")
        let today = Self.todaysTimes(Self.london, at: midday)
        let fajr = try #require(today.first { $0.prayer == .fajr })
        let sunrise = try #require(today.first { $0.prayer == .sunrise })
        let dhuhr = try #require(today.first { $0.prayer == .dhuhr })
        let zone = TimeZone(identifier: "Europe/London")!

        func next(at date: Date) -> (ScheduledPrayer, Bool)? {
            guard case let .times(six, next, isTomorrow) = PrayerTimesCache().outlook(for: Self.london, at: date, settings: Self.on) else { return nil }
            #expect(six == today, "Sunrise stays in the day's six times")
            return (next, isTomorrow)
        }

        // A minute before Fajr, Fajr is next.
        let beforeFajr = try #require(next(at: fajr.date.addingTimeInterval(-60)))
        #expect(beforeFajr.0 == fajr && !beforeFajr.1)

        // Between Fajr and sunrise, and a minute before sunrise: Dhuhr, never Sunrise.
        for date in [fajr.date.addingTimeInterval(60), sunrise.date.addingTimeInterval(-60), sunrise.date] {
            let result = try #require(next(at: date))
            #expect(result.0 == dhuhr && !result.1)
        }

        // The words follow: the card and the panel speak of Dhuhr.
        let outlook = PrayerTimesCache().outlook(for: Self.london, at: sunrise.date.addingTimeInterval(-60), settings: Self.on)
        #expect(PrayerWording.panelLine(outlook, in: zone)?.hasPrefix("Dhuhr") == true)
        #expect(PrayerWording.countdown(to: dhuhr, from: sunrise.date).hasPrefix("Dhuhr in"))
        #expect(PrayerTimesService.prayersThatCanBeNext == [.fajr, .dhuhr, .asr, .maghrib, .isha])
    }

    @Test("the time left is in whole minutes, rounded up: \"Asr in 1 h 12 min\"")
    func countdown() {
        let asr = ScheduledPrayer(prayer: .asr, date: TestSupport.fixedDate)
        #expect(PrayerWording.countdown(to: asr, from: TestSupport.fixedDate.addingTimeInterval(-72 * 60)) == "Asr in 1 h 12 min")
        // The minute tick redraws a moment after the boundary: still 72 minutes, not 71.
        #expect(PrayerWording.countdown(to: asr, from: TestSupport.fixedDate.addingTimeInterval(-72 * 60 + 0.01)) == "Asr in 1 h 12 min")
        #expect(PrayerWording.countdown(to: asr, from: TestSupport.fixedDate.addingTimeInterval(-20)) == "Asr in 1 min")
        #expect(PrayerWording.countdown(to: asr, from: TestSupport.fixedDate.addingTimeInterval(-45 * 60)) == "Asr in 45 min")
        #expect(PrayerWording.spokenCountdown(to: asr, from: TestSupport.fixedDate.addingTimeInterval(-61 * 60)) == "Asr in 1 hour 1 minute")
    }

    @Test("the panel line is the next prayer and its time in the place's zone")
    func panelLine() throws {
        let zone = try #require(TimeZone(identifier: "Europe/London"))
        let midday = TestSupport.local(2027, 3, 15, 12, in: "Europe/London")
        let outlook = PrayerTimesCache().outlook(for: Self.london, at: midday, settings: Self.on)
        guard case let .times(_, next, _) = outlook else { Issue.record("no times"); return }
        #expect(PrayerWording.panelLine(outlook, in: zone) == "\(PrayerWording.name(next.prayer)) \(PrayerWording.time(next.date, in: zone))")
        #expect(PrayerWording.panelLine(.needsCity, in: zone) == nil, "a place without coordinates adds nothing to its panel row")
    }

    // MARK: - Places without coordinates

    @Test("a location without coordinates says \"Add a city to see prayer times\"")
    func noCoordinates() throws {
        let bare = SavedTimeZone(label: "Kamchatka", identifier: "Asia/Kamchatka", sortOrder: 0)
        #expect(CityTimeZoneMap.city(for: bare) == nil)
        let outlook = PrayerTimesCache().outlook(for: bare, at: TestSupport.fixedDate, settings: Self.on)
        #expect(outlook == .needsCity)
        #expect(PrayerWording.spokenSummary(outlook, in: TimeZone(identifier: "Asia/Kamchatka")!, at: TestSupport.fixedDate)
                == "Add a city to see prayer times")
        #expect(PrayerWording.needsCity == "Add a city to see prayer times")
    }

    @Test("a default place saved without coordinates takes them from the city list with its name and zone")
    func defaultPlacesUseTheCityList() {
        for zone in SavedTimeZone.defaults {
            #expect(zone.latitude == nil)
            let outlook = PrayerTimesCache().outlook(for: zone, at: TestSupport.fixedDate, settings: Self.on)
            guard case .times = outlook else { Issue.record("\(zone.label): \(outlook)"); continue }
        }
    }

    @Test("saved coordinates off the globe, NaN or infinite are ignored: the city list's are used, else none")
    func outOfRangeCoordinatesAreIgnored() throws {
        let zone = try #require(TimeZone(identifier: "Europe/London"))
        let listed = try #require(CityTimeZoneMap.city(for: Self.london))
        let bad: [(Double, Double)] = [(200, -0.13), (51.51, -400), (.nan, -0.13), (51.51, .infinity),
                                       (-.infinity, -0.13), (.greatestFiniteMagnitude, -0.13)]
        for (latitude, longitude) in bad {
            // A place on the city list falls back to the list's coordinates.
            let london = Self.place("London", "Europe/London", latitude, longitude)
            let fallback = try #require(PrayerTimesService.coordinates(of: london, in: zone), "\(latitude), \(longitude)")
            #expect(fallback.latitude == listed.latitude && fallback.longitude == listed.longitude)
            #expect(Self.todaysTimes(london, at: TestSupport.fixedDate).count == 6)

            // A place not on the list has none, and the layer asks for a city instead of crashing.
            let nowhere = Self.place("Nowhere", "Asia/Kamchatka", latitude, longitude)
            let kamchatka = try #require(TimeZone(identifier: "Asia/Kamchatka"))
            #expect(PrayerTimesService.coordinates(of: nowhere, in: kamchatka) == nil, "\(latitude), \(longitude)")
            #expect(PrayerTimesCache().outlook(for: nowhere, at: TestSupport.fixedDate, settings: Self.on) == .needsCity)
        }
    }

    @Test("valid saved coordinates, the edges of the globe included, are used as saved, and the poles give times or say none")
    func validCoordinatesAreUsed() throws {
        let zone = try #require(TimeZone(identifier: "Europe/London"))
        let own = try #require(PrayerTimesService.coordinates(of: Self.place("London", "Europe/London", 51.6, -0.2), in: zone))
        #expect(own.latitude == 51.6 && own.longitude == -0.2)
        for (latitude, longitude) in [(90.0, 180.0), (-90.0, -180.0)] {
            let edge = Self.place("Nowhere", "Europe/London", latitude, longitude)
            let coordinates = try #require(PrayerTimesService.coordinates(of: edge, in: zone))
            #expect(coordinates.latitude == latitude && coordinates.longitude == longitude)

            // The outlook at the pole, through the same cache the window uses, on a midsummer and a midwinter
            // day: Adhan either gives six times or the layer says there are none. It must not fail.
            for date in [TestSupport.fixedDate, TestSupport.utc("2027-06-21T12:00:00Z"), TestSupport.utc("2027-12-21T12:00:00Z")] {
                switch PrayerTimesCache().outlook(for: edge, at: date, settings: Self.on) {
                case let .times(today, next, _):
                    #expect(today.map(\.prayer) == Prayer.allCases, "\(latitude), \(longitude) at \(date)")
                    #expect(PrayerTimesService.prayersThatCanBeNext.contains(next.prayer))
                case .unavailable:
                    break
                case .needsCity:
                    Issue.record("\(latitude), \(longitude) at \(date): coordinates on the globe must not ask for a city")
                }
            }
        }
    }

    // MARK: - Settings

    @Test("defaults: prayer times off, Automatic (by country), Standard Asr")
    func defaults() {
        let settings = PrayerSettings()
        #expect(settings.isEnabled == false)
        #expect(settings.method == .automatic)
        #expect(settings.method.displayName == "Automatic (by country)")
        #expect(settings.madhab == .shafi)
        #expect(settings.madhab.displayName == "Standard")

        let state = TestSupport.makeState(store: TestSupport.InMemoryStore())
        #expect(state.prayerSettings == settings, "a first launch starts with the defaults")
        #expect(state.prayerOutlook(for: state.savedZones[0], at: TestSupport.fixedDate) == nil, "off: nothing to show")
        #expect(state.prayerCalculationCount == 0, "off: nothing is worked out")
    }

    @Test("the methods offered are the twelve the PRD names, Muslim World League first")
    func methods() {
        #expect(PrayerSettings.methods.map(\.displayName) == [
            "Muslim World League", "Umm al-Qura", "Egyptian", "Karachi", "North America (ISNA)", "Dubai",
            "Qatar", "Kuwait", "Singapore", "Turkey", "Tehran", "Moonsighting Committee",
        ])
        #expect(PrayerSettings.asrMethods.map(\.displayName) == ["Standard", "Hanafi"])
    }

    @Test("a launch writes nothing to the prayer keys, even when the saved settings differ from the defaults")
    func launchWritesNoPrayerKey() {
        let prayerKeys: Set = [PersistenceService.prayerEnabledKey, PersistenceService.prayerMethodKey,
                               PersistenceService.prayerAsrKey, PersistenceService.earlierPrayerMethodKey]
        let saves: [[String: Any]] = [
            [:],
            [PersistenceService.prayerEnabledKey: true, PersistenceService.prayerMethodKey: "ummAlQura",
             PersistenceService.prayerAsrKey: "hanafi"],
            // A save from task 5, with only the old method key.
            [PersistenceService.prayerEnabledKey: true, PersistenceService.earlierPrayerMethodKey: "tehran"],
        ]
        for values in saves {
            let store = TestSupport.InMemoryStore(values)
            let state = TestSupport.makeState(store: store, savedZones: [Self.london])
            #expect(store.writtenKeys.filter(prayerKeys.contains).isEmpty, "\(values.keys.sorted())")
            #expect(state.prayerSettings == PersistenceService(store: store).loadPrayerSettings(), "the loaded settings show")
        }
        // A profile's prayer settings are shown at launch, and still not saved as the person's own.
        let managedStore = TestSupport.InMemoryStore(managed: [ManagedSettings.prayerMethodKey: "turkey"])
        let managedState = TestSupport.makeState(store: managedStore)
        #expect(managedState.prayerSettings.method == .fixed(.turkey))
        #expect(managedStore.writtenKeys.filter(prayerKeys.contains).isEmpty)
    }

    @Test("the settings are saved and survive a restart")
    func settingsSurviveRestart() {
        let store = TestSupport.InMemoryStore()
        let state = TestSupport.makeState(store: store)
        state.prayerSettings.isEnabled = true
        state.prayerSettings.method = .fixed(.ummAlQura)
        state.prayerSettings.madhab = .hanafi

        let relaunched = TestSupport.makeState(store: store)
        #expect(relaunched.prayerSettings == PrayerSettings(isEnabled: true, method: .fixed(.ummAlQura), madhab: .hanafi))
        #expect(store.string(forKey: PersistenceService.prayerAsrKey) == "hanafi", "saved as a plain word")
    }

    @Test("a saved method the app does not offer, or nonsense, falls back to the default")
    func unknownSavedValues() {
        let store = TestSupport.InMemoryStore()
        store.set("other", forKey: PersistenceService.prayerMethodKey)
        store.set("shafi?", forKey: PersistenceService.prayerAsrKey)
        let settings = PersistenceService(store: store).loadPrayerSettings()
        #expect(settings.method == .automatic)
        #expect(settings.madhab == .shafi)
    }

    @Test("the high-latitude rule is Adhan's recommended one for each place, and Hanafi Asr is later")
    func parameters() throws {
        let zone = try #require(TimeZone(identifier: "Europe/London"))
        let londonCoordinates = try #require(PrayerTimesService.coordinates(of: Self.london, in: zone))
        #expect(PrayerTimesService.parameters(for: .muslimWorldLeague, madhab: .shafi, at: londonCoordinates).highLatitudeRule == .seventhOfTheNight)
        let dubai = Coordinates(latitude: 25.20, longitude: 55.27)
        #expect(PrayerTimesService.parameters(for: .muslimWorldLeague, madhab: .shafi, at: dubai).highLatitudeRule == .middleOfTheNight)

        let midday = TestSupport.local(2027, 3, 15, 12, in: "Europe/London")
        let standardAsr = Self.todaysTimes(Self.london, at: midday)[3]
        let hanafiAsr = Self.todaysTimes(Self.london, at: midday, settings: PrayerSettings(isEnabled: true, madhab: .hanafi))[3]
        #expect(standardAsr.prayer == .asr && hanafiAsr.date > standardAsr.date)
    }

    // MARK: - Worked out once per location per day

    @Test("times are worked out once per location per day, again for a new day, and again when the method changes")
    func onceADay() {
        let state = TestSupport.makeState(store: TestSupport.InMemoryStore(), savedZones: [Self.london])
        state.prayerSettings.isEnabled = true
        let zone = state.savedZones[0]
        let morning = TestSupport.local(2027, 3, 15, 9, in: "Europe/London")

        // A whole morning of minute redraws: one calculation.
        for minute in 0..<180 {
            _ = state.prayerOutlook(for: zone, at: morning.addingTimeInterval(Double(minute) * 60))
        }
        #expect(state.prayerCalculationCount == 1)

        // Turning the layer off and on again keeps what was worked out.
        state.prayerSettings.isEnabled = false
        state.prayerSettings.isEnabled = true
        _ = state.prayerOutlook(for: zone, at: morning)
        #expect(state.prayerCalculationCount == 1)

        // The next day is worked out once more.
        _ = state.prayerOutlook(for: zone, at: morning.addingTimeInterval(86_400))
        _ = state.prayerOutlook(for: zone, at: morning.addingTimeInterval(86_400 + 3_600))
        #expect(state.prayerCalculationCount == 2)

        // A new method drops what was worked out with the old one.
        state.prayerSettings.method = .fixed(.egyptian)
        _ = state.prayerOutlook(for: zone, at: morning)
        #expect(state.prayerCalculationCount == 3)
    }
}
