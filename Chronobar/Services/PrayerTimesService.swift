import Foundation

/// One prayer and the instant it falls.
struct ScheduledPrayer: Equatable, Identifiable {
    var id: Prayer { prayer }
    let prayer: Prayer
    let date: Date
}

/// What the prayer layer shows for one location at one moment.
enum PrayerOutlook: Equatable {
    /// A bare time zone with no coordinates. The window says "Add a city to see prayer times".
    case needsCity
    /// Adhan could not work out times for this place and day. With its default polar-circle resolution
    /// this should not happen for a real place; it is here so a failure shows words, not a blank.
    case unavailable
    /// The location's six times for its own today (Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha, in order),
    /// and the next one after the moment asked about. After Isha, the next one is the next day's Fajr.
    case times(today: [ScheduledPrayer], next: ScheduledPrayer, nextIsTomorrow: Bool)
}

/// Works out prayer times with the vendored Adhan library (`Chronobar/Vendor/Adhan/`), on the Mac, with no
/// network. It holds no state; `PrayerTimesCache` remembers results so each is worked out once per day.
enum PrayerTimesService {
    /// Where a saved location is, for Adhan: its own coordinates when it was added from the city list, or
    /// those of the list's city with the same name and zone (the default places and 1.0's saves carry none).
    /// Nil for a bare time zone. The zone goes in too, so Adhan's day is the location's own day.
    /// Saved coordinates count only when they are on the globe (latitude -90...90, longitude -180...180,
    /// which also rules out NaN and infinity): a damaged or managed value must not reach Adhan, which can
    /// crash on one far out of range. Such a place is treated as having none.
    static func coordinates(of location: SavedTimeZone, in zone: TimeZone) -> Coordinates? {
        if let latitude = location.latitude, let longitude = location.longitude,
           (-90...90).contains(latitude), (-180...180).contains(longitude) {
            return Coordinates(latitude: latitude, longitude: longitude, timeZone: zone)
        }
        guard let city = CityTimeZoneMap.city(for: location) else { return nil }
        return Coordinates(latitude: city.latitude, longitude: city.longitude, timeZone: zone)
    }

    /// Adhan's parameters for the settings at a place: the method's preset, the Asr choice, and Adhan's
    /// recommended high-latitude rule for the place's latitude.
    static func parameters(for settings: PrayerSettings, at coordinates: Coordinates) -> CalculationParameters {
        var parameters = settings.method.params
        parameters.madhab = settings.madhab
        parameters.highLatitudeRule = HighLatitudeRule.recommended(for: coordinates)
        return parameters
    }

    /// The times for one calendar day (year, month and day) at a place. Nil if Adhan cannot work them out.
    static func times(at coordinates: Coordinates, on day: DateComponents, settings: PrayerSettings) -> PrayerTimes? {
        PrayerTimes(coordinates: coordinates, date: day, calculationParameters: parameters(for: settings, at: coordinates))
    }

    /// The calendar day `date` falls on in `zone`: the location's "today". It uses Adhan's own calendar
    /// helper, `Calendar.gregorian(in:)`, so the day the app hands Adhan is read the way Adhan reads it.
    static func day(of date: Date, in zone: TimeZone) -> DateComponents {
        Calendar.gregorian(in: zone).dateComponents([.year, .month, .day], from: date)
    }

    /// The day after `day`, in `zone`'s calendar.
    static func day(after day: DateComponents, in zone: TimeZone) -> DateComponents? {
        let calendar = Calendar.gregorian(in: zone)
        guard let start = calendar.date(from: day),
              let next = calendar.date(byAdding: .day, value: 1, to: start) else { return nil }
        return calendar.dateComponents([.year, .month, .day], from: next)
    }

    /// The five prayers that can be "next". Sunrise marks the end of Fajr's time but is not a prayer, so it
    /// stays in the day's six times and is never next (Fasi's decision on OQ-3, 6 December 2026).
    static let prayersThatCanBeNext: [Prayer] = Prayer.allCases.filter { $0 != .sunrise }

    /// Today's six times in order, and the next of the five prayers after `date`. `tomorrow` is asked for
    /// only after Isha. At the exact minute of a prayer, that prayer has begun, so the next one is the one
    /// after it. Adhan's own `nextPrayer(at:)` is not used: it counts Sunrise.
    static func outlook(today: PrayerTimes, at date: Date, tomorrow: () -> PrayerTimes?) -> PrayerOutlook {
        let schedule = Prayer.allCases.map { ScheduledPrayer(prayer: $0, date: today.time(for: $0)) }
        if let prayer = prayersThatCanBeNext.first(where: { today.time(for: $0) > date }) {
            return .times(today: schedule, next: ScheduledPrayer(prayer: prayer, date: today.time(for: prayer)),
                          nextIsTomorrow: false)
        }
        guard let tomorrow = tomorrow() else { return .unavailable }
        return .times(today: schedule, next: ScheduledPrayer(prayer: .fajr, date: tomorrow.fajr), nextIsTomorrow: true)
    }
}

/// Remembers each place's times for each day and settings, so the times are worked out once per location
/// per day (and again when the settings change). Each minute's redraw only looks them up and counts down.
/// AppState owns one; it lives on the main thread with the views that ask it.
final class PrayerTimesCache {
    private struct Key: Hashable {
        let latitude: Double
        let longitude: Double
        let zone: String
        let year: Int
        let month: Int
        let day: Int
        let method: CalculationMethod
        let madhab: Madhab
    }

    /// Nil values are remembered too, so a day Adhan cannot work out is not retried every minute.
    private var entries: [Key: PrayerTimes?] = [:]
    /// Never more than this many days kept. Scrubbing through many dates fills it; then it starts again.
    private let capacity = 256
    /// How many times Adhan has been asked. For the tests that check nothing is worked out twice.
    private(set) var calculationCount = 0

    /// What the layer shows for `location` at `date`.
    func outlook(for location: SavedTimeZone, at date: Date, settings: PrayerSettings) -> PrayerOutlook {
        guard let zone = TimeZone(identifier: location.identifier),
              let coordinates = PrayerTimesService.coordinates(of: location, in: zone) else { return .needsCity }
        let today = PrayerTimesService.day(of: date, in: zone)
        guard let todays = times(at: coordinates, zone: zone, on: today, settings: settings) else { return .unavailable }
        return PrayerTimesService.outlook(today: todays, at: date) {
            PrayerTimesService.day(after: today, in: zone).flatMap {
                times(at: coordinates, zone: zone, on: $0, settings: settings)
            }
        }
    }

    /// Forgets everything, when the settings change.
    func removeAll() {
        entries.removeAll()
    }

    private func times(at coordinates: Coordinates, zone: TimeZone, on day: DateComponents, settings: PrayerSettings) -> PrayerTimes? {
        guard let year = day.year, let month = day.month, let dayOfMonth = day.day else { return nil }
        let key = Key(latitude: coordinates.latitude, longitude: coordinates.longitude, zone: zone.identifier,
                      year: year, month: month, day: dayOfMonth, method: settings.method, madhab: settings.madhab)
        if let cached = entries[key] { return cached }
        if entries.count >= capacity { entries.removeAll() }
        calculationCount += 1
        let result = PrayerTimesService.times(at: coordinates, on: day, settings: settings)
        entries[key] = .some(result)
        return result
    }
}
