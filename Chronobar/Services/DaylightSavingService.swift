import Foundation

/// Where one zone stands with daylight saving at a moment.
struct DaylightSavingStatus: Equatable {
    /// Whether daylight saving is in force now.
    let isOn: Bool
    /// The zone's offset from UTC now, in seconds, daylight saving included.
    let utcOffsetSeconds: Int
    /// The next time the clocks change, or nil when the zone has no change coming ("No daylight saving").
    let nextChange: Date?
    /// The zone's offset from UTC once that change has happened; nil when there is none.
    let offsetAfterChangeSeconds: Int?

    /// False for a zone that never changes its clocks, such as Asia/Dubai or Asia/Kolkata.
    var observesDaylightSaving: Bool { nextChange != nil }
}

/// One change of the clocks at one saved location.
struct DaylightSavingChange: Equatable, Identifiable {
    var id: String { "\(location.id)|\(date.timeIntervalSince1970)" }
    /// The instant the clocks change. The new offset is in force from this instant.
    let date: Date
    let location: SavedTimeZone
    let offsetBeforeSeconds: Int
    let offsetAfterSeconds: Int
    /// True when this change starts daylight saving, false when it ends it.
    let isDaylightSavingAfter: Bool
}

/// A stretch of time when the gap between the base location and another one is not its usual value.
struct GapPeriod: Equatable, Identifiable {
    var id: String { "\(location.id)|\(start.timeIntervalSince1970)" }
    /// The other location (not the base).
    let location: SavedTimeZone
    /// From this instant (or the start of the window, if the period was already under way) ...
    let start: Date
    /// ... until this one (or the end of the window).
    let end: Date
    /// How far the other location's clock is ahead of (+) or behind (-) the base's during the period, in seconds.
    let gapSeconds: Int
    /// The usual gap, in seconds: the gap between the two locations' standard times (neither on daylight saving).
    let usualGapSeconds: Int
}

/// Everything that changes with daylight saving over a stretch of time, for a base and other locations.
struct DaylightSavingOutlook: Equatable {
    /// The stretch covered: from the start date for 12 months, by default.
    let window: DateInterval
    /// Every change of the clocks at the base or at any other location, in date order
    /// (locations that change at the same instant in saved order).
    let changes: [DaylightSavingChange]
    /// Every period when another location's gap to the base is not its usual one, in date order.
    let gapPeriods: [GapPeriod]
}

/// Works out daylight-saving facts from Foundation's `TimeZone` (`nextDaylightSavingTimeTransition(after:)`,
/// `secondsFromGMT(for:)`, `isDaylightSavingTime(for:)`). It holds no rules of its own: it asks the Mac's
/// time zone database, so a government's change reaches Chronobar with the next macOS update.
/// It has no UI and keeps no state.
enum DaylightSavingService {
    /// Never ask for more than this many changes of one zone: two a year over a few years is all that is
    /// ever needed, and a zone that answered endlessly would otherwise hang the loop.
    private static let maxChangesPerZone = 64

    // MARK: - One zone

    /// Whether daylight saving is on in the zone at `date`, when it next changes and the offset after that.
    static func status(for zone: TimeZone, at date: Date) -> DaylightSavingStatus {
        let change = zone.nextDaylightSavingTimeTransition(after: date)
        return DaylightSavingStatus(
            isOn: zone.isDaylightSavingTime(for: date),
            utcOffsetSeconds: zone.secondsFromGMT(for: date),
            nextChange: change,
            // The new offset is in force from the change instant itself.
            offsetAfterChangeSeconds: change.map { zone.secondsFromGMT(for: $0) }
        )
    }

    /// The same, for an IANA zone name; nil when this Mac does not know the name.
    static func status(forIdentifier identifier: String, at date: Date) -> DaylightSavingStatus? {
        TimeZone(identifier: identifier).map { status(for: $0, at: date) }
    }

    /// Whether the clocks change within `days` days after `date`, for the marker in the menu bar panel.
    /// A change exactly `days` days away counts; one in the past, or none coming, does not.
    static func changesSoon(_ status: DaylightSavingStatus, from date: Date, withinDays days: Int = 7) -> Bool {
        guard let change = status.nextChange else { return false }
        let wait = change.timeIntervalSince(date)
        return wait > 0 && wait <= Double(days) * 86_400
    }

    // MARK: - Base and other zones

    /// The changes and the gap periods for `base` and `others` over the `months` after `start` (12 by default).
    /// A location that is the base is not measured against itself, and a location this Mac has no zone for is skipped.
    static func outlook(base: SavedTimeZone, others: [SavedTimeZone], from start: Date, months: Int = 12) -> DaylightSavingOutlook {
        let baseTimeZone = TimeZone(identifier: base.identifier)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = baseTimeZone ?? .current
        let end = calendar.date(byAdding: .month, value: months, to: start) ?? start.addingTimeInterval(Double(months) * 31 * 86_400)
        let window = DateInterval(start: start, end: max(start, end))

        let measured = others.filter { $0.id != base.id }
        var changes: [DaylightSavingChange] = []
        var periods: [GapPeriod] = []

        var baseChanges: [Date] = []
        if let baseTimeZone {
            baseChanges = transitions(of: baseTimeZone, in: window)
            changes += baseChanges.map { change(at: $0, of: baseTimeZone, location: base) }
        }

        for location in measured {
            guard let zone = TimeZone(identifier: location.identifier) else { continue }
            let zoneChanges = transitions(of: zone, in: window)
            changes += zoneChanges.map { change(at: $0, of: zone, location: location) }
            if let baseTimeZone {
                periods += gapPeriods(of: location, zone: zone, base: baseTimeZone, window: window,
                                      breakpoints: baseChanges + zoneChanges)
            }
        }

        return DaylightSavingOutlook(
            window: window,
            changes: changes.sorted { $0.date < $1.date },   // stable: equal dates stay in the order given
            gapPeriods: periods.sorted { $0.start < $1.start }
        )
    }

    // MARK: - Pieces

    /// Every change of the clocks in the window, in date order. A change exactly at the start is already
    /// in force at the start, so it is not listed; one exactly at the end belongs to the next window.
    private static func transitions(of zone: TimeZone, in window: DateInterval) -> [Date] {
        var found: [Date] = []
        var cursor = window.start
        while found.count < maxChangesPerZone,
              let next = zone.nextDaylightSavingTimeTransition(after: cursor),
              next > cursor, next < window.end {
            found.append(next)
            cursor = next
        }
        return found
    }

    private static func change(at date: Date, of zone: TimeZone, location: SavedTimeZone) -> DaylightSavingChange {
        DaylightSavingChange(
            date: date,
            location: location,
            offsetBeforeSeconds: zone.secondsFromGMT(for: date.addingTimeInterval(-1)),
            offsetAfterSeconds: zone.secondsFromGMT(for: date),
            isDaylightSavingAfter: zone.isDaylightSavingTime(for: date)
        )
    }

    /// A zone's offset from UTC with daylight saving taken out: what its clock would say in standard time.
    private static func standardOffset(of zone: TimeZone, at date: Date) -> Int {
        zone.secondsFromGMT(for: date) - Int(zone.daylightSavingTimeOffset(for: date))
    }

    /// The periods when `zone`'s gap to `base` is not its usual one.
    ///
    /// The gap can only change when one of the two zones changes its clocks, so the window is cut at those
    /// instants (`breakpoints`) and the gap is read once in each piece. Neighbouring pieces with the same
    /// gap are joined. The usual gap is the one between the two zones' standard times, taken at the start
    /// of the window. It does not depend on which months the window covers, so "usual" means the same
    /// thing whenever the app is opened.
    private static func gapPeriods(of location: SavedTimeZone, zone: TimeZone, base: TimeZone,
                                   window: DateInterval, breakpoints: [Date]) -> [GapPeriod] {
        guard !breakpoints.isEmpty else { return [] }   // neither zone changes: the gap never moves
        let usual = standardOffset(of: zone, at: window.start) - standardOffset(of: base, at: window.start)
        let starts = Array(Set([window.start] + breakpoints)).sorted()
        var pieces: [(start: Date, end: Date, gap: Int)] = []
        for (index, start) in starts.enumerated() {
            let end = index + 1 < starts.count ? starts[index + 1] : window.end
            let gap = TimeZoneService.offsetFromBase(of: zone, base: base, at: start)
            if let last = pieces.last, last.gap == gap {
                pieces[pieces.count - 1].end = end
            } else {
                pieces.append((start, end, gap))
            }
        }

        return pieces.filter { $0.gap != usual }.map {
            GapPeriod(location: location, start: $0.start, end: $0.end, gapSeconds: $0.gap, usualGapSeconds: usual)
        }
    }
}
