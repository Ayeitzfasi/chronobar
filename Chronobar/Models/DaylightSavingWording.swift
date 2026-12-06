import Foundation

/// One line of the "Coming changes" list.
struct ComingChange: Equatable, Identifiable {
    enum Kind: Equatable {
        /// The clocks change at one or more locations.
        case clocksChange
        /// A stretch when a location's gap to the base is not its usual one.
        case gapPeriod
    }

    let id: String
    let date: Date
    /// "28 Mar 2027", or "Now" for a period already under way when the list was made from the live time.
    let dateLabel: String
    /// "London moves to UTC+1 · London is now 5 h ahead of Toronto".
    let text: String
    /// The same for VoiceOver: gaps in words ("5 hours ahead of Toronto").
    let spokenText: String
    let kind: Kind

    /// The whole line as one piece of text: "28 Mar 2027 · London moves to UTC+1 · London is now 5 h ahead of Toronto".
    var line: String { "\(dateLabel) · \(text)" }
    var spokenLine: String { "\(dateLabel). \(spokenText)" }
}

/// The words for the daylight-saving view, in one place, so the window, the menu bar panel and the tests
/// say the same thing. Gaps and offsets are worded by `OffsetWording`. No UI and no state.
enum DaylightSavingWording {
    // MARK: - One location

    /// "DST on until 28 Mar 2027", "DST starts 14 Mar 2027" or "No daylight saving". The date is the date in `zone`.
    static func statusLine(_ status: DaylightSavingStatus, in zone: TimeZone) -> String {
        guard let change = status.nextChange else { return status.isOn ? "DST on" : "No daylight saving" }
        let date = shortDate(change, in: zone)
        return status.isOn ? "DST on until \(date)" : "DST starts \(date)"
    }

    /// The same for VoiceOver: "Daylight saving is on until 28 Mar 2027".
    static func spokenStatusLine(_ status: DaylightSavingStatus, in zone: TimeZone) -> String {
        guard let change = status.nextChange else { return status.isOn ? "Daylight saving is on" : "No daylight saving" }
        let date = shortDate(change, in: zone)
        return status.isOn ? "Daylight saving is on until \(date)" : "Daylight saving starts \(date)"
    }

    /// "28 Mar 2027": day, month and year in `zone`, in English whatever the Mac's language, as every other word in the app is.
    static func shortDate(_ date: Date, in zone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = zone
        formatter.dateFormat = "d MMM yyyy"
        return formatter.string(from: date)
    }

    /// The same date for the Coming changes list, its day, month and year joined by no-break spaces, so a
    /// line that wraps never splits a date ("until 7 / Nov 2027").
    static func listDate(_ date: Date, in zone: TimeZone) -> String {
        shortDate(date, in: zone).replacingOccurrences(of: " ", with: "\u{00A0}")
    }

    // MARK: - Coming changes

    /// The next 12 months in plain words, in date order, from the outlook for `base` and `others`.
    ///
    /// - A change at another location says what it moves to and how far from the base it now is:
    ///   "London moves to UTC+1 · London is now 5 h ahead of Toronto". Locations in one zone that change
    ///   together (Chicago, Dallas and Houston) share one line.
    /// - A change at the base says how the gaps move.
    /// - A gap period says "Toronto is 4 h behind London instead of 5 h, until 28 Mar 2027".
    ///
    /// Every date is the date where the clocks change (a gap period's start and end are the dates of the
    /// changes that bound it), so a line reads as the people there would say it. Only the start and the end
    /// of the whole 12 months are in the base's calendar.
    static func comingChanges(_ outlook: DaylightSavingOutlook, base: SavedTimeZone, others: [SavedTimeZone],
                              isLive: Bool = true) -> [ComingChange] {
        let baseZone = TimeZone(identifier: base.identifier) ?? .current
        let measured = others.filter { $0.id != base.id }.compactMap { location in
            TimeZone(identifier: location.identifier).map { (location: location, zone: $0) }
        }
        var entries: [ComingChange] = []

        // Changes: one line per instant and move, however many locations share it.
        for group in grouped(outlook.changes, by: { "\($0.date.timeIntervalSince1970)|\($0.offsetBeforeSeconds)|\($0.offsetAfterSeconds)" }) {
            let first = group[0]
            let zone = TimeZone(identifier: first.location.identifier) ?? .current
            let names = group.map(\.location.label)
            let isBase = group.contains { $0.location.id == base.id }

            func phrase(spoken: Bool) -> String {
                let move = "\(list(names)) \(names.count == 1 ? "moves" : "move") to \(OffsetWording.utc(first.offsetAfterSeconds))"
                let clause: String?
                if isBase {
                    clause = baseGapClause(base: base, baseZone: baseZone, others: measured, at: first.date, spoken: spoken)
                } else {
                    let gap = TimeZoneService.offsetFromBase(of: zone, base: baseZone, at: first.date)
                    clause = "\(list(names)) \(names.count == 1 ? "is" : "are") now \(relation(gap, to: base.label, spoken: spoken))"
                }
                return [move, clause].compactMap { $0 }.joined(separator: " · ")
            }
            entries.append(ComingChange(
                id: "change|\(first.id)", date: first.date, dateLabel: listDate(first.date, in: zone),
                text: phrase(spoken: false), spokenText: phrase(spoken: true), kind: .clocksChange
            ))
        }

        // Gap periods: one line per stretch, however many locations share it.
        for group in grouped(outlook.gapPeriods, by: { "\($0.start.timeIntervalSince1970)|\($0.end.timeIntervalSince1970)|\($0.gapSeconds)|\($0.usualGapSeconds)" }) {
            let first = group[0]
            let names = group.map(\.location.label)
            let underway = first.start == outlook.window.start
            let ends = first.end < outlook.window.end
            // A boundary is a change of someone's clocks: date it where that change is dated, so the lines agree.
            // The start and the end of the whole window are in the base's calendar.
            func boundaryDate(_ instant: Date) -> String {
                let changer = outlook.changes.first { $0.date == instant && ($0.location.id == base.id || $0.location.id == first.location.id) }
                return listDate(instant, in: changer.flatMap { TimeZone(identifier: $0.location.identifier) } ?? baseZone)
            }
            func phrase(spoken: Bool) -> String {
                let verb = names.count == 1 ? "is" : "are"
                var text = "\(list(names)) \(verb) \(relation(first.gapSeconds, to: base.label, spoken: spoken)) instead of "
                // "instead of 5 h" when the gap keeps its direction, "instead of 5 h ahead" when it turns round.
                let sameWay = (first.gapSeconds > 0) == (first.usualGapSeconds > 0) && first.usualGapSeconds != 0
                text += sameWay ? duration(first.usualGapSeconds, spoken: spoken)
                                : usualRelation(first.usualGapSeconds, spoken: spoken)
                text += ends ? ", until \(boundaryDate(first.end))" : ", until at least \(boundaryDate(first.end))"
                return text
            }
            entries.append(ComingChange(
                id: "gap|\(first.id)", date: first.start,
                dateLabel: underway && isLive ? "Now" : boundaryDate(first.start),
                text: phrase(spoken: false), spokenText: phrase(spoken: true), kind: .gapPeriod
            ))
        }

        // By instant; at the same instant the change comes before the period it starts. The sort is stable.
        return entries.enumerated().sorted { a, b in
            if a.element.date != b.element.date { return a.element.date < b.element.date }
            if a.element.kind != b.element.kind { return a.element.kind == .clocksChange }
            return a.offset < b.offset
        }.map(\.element)
    }

    // MARK: - Pieces

    /// What a change of the base's own clocks does to the gaps: the gaps that moved, in words.
    private static func baseGapClause(base: SavedTimeZone, baseZone: TimeZone, others: [(location: SavedTimeZone, zone: TimeZone)],
                                      at date: Date, spoken: Bool) -> String? {
        guard !others.isEmpty else { return nil }   // alone, there is no gap to word
        let moved = others.compactMap { other -> (name: String, gap: Int, gapBefore: Int)? in
            let before = TimeZoneService.offsetFromBase(of: other.zone, base: baseZone, at: date.addingTimeInterval(-1))
            let after = TimeZoneService.offsetFromBase(of: other.zone, base: baseZone, at: date)
            return before == after ? nil : (other.location.label, after, before)
        }
        guard !moved.isEmpty else { return "no gap to \(base.label) changes" }
        let byGap = grouped(moved, by: { String($0.gap) })
        if byGap.count == 1 {
            let names = byGap[0].map(\.name)
            return "\(list(names)) \(names.count == 1 ? "is" : "are") now \(relation(byGap[0][0].gap, to: base.label, spoken: spoken))"
        }
        // Several different gaps moved: one short clause, not a paragraph. Each gap is in the period lines and on the cards.
        let steps = Set(moved.map { $0.gap - $0.gapBefore })
        guard steps.count == 1, let step = steps.first else { return "the gaps to \(base.label) change" }
        return "gaps to \(base.label) change by \(duration(step, spoken: spoken))"
    }

    /// "5 h ahead of Toronto", "4 h behind Toronto", "the same time as Toronto". `gap` is the other location's clock minus the base's.
    private static func relation(_ gap: Int, to base: String, spoken: Bool) -> String {
        guard gap != 0 else { return "the same time as \(base)" }
        return "\(duration(gap, spoken: spoken)) \(gap > 0 ? "ahead of" : "behind") \(base)"
    }

    /// A usual gap that points the other way (or is zero): "5 h ahead", "4 h behind", "the same time".
    private static func usualRelation(_ gap: Int, spoken: Bool) -> String {
        guard gap != 0 else { return "the same time" }
        return "\(duration(gap, spoken: spoken)) \(gap > 0 ? "ahead" : "behind")"
    }

    private static func duration(_ seconds: Int, spoken: Bool) -> String {
        spoken ? OffsetWording.spokenDuration(seconds) : OffsetWording.duration(seconds)
    }

    /// "London", "London and Dubai", "Chicago, Dallas and Houston".
    private static func list(_ names: [String]) -> String {
        switch names.count {
        case 0: return ""
        case 1: return names[0]
        default: return names.dropLast().joined(separator: ", ") + " and " + names[names.count - 1]
        }
    }

    /// Items that share a key, in the order the first of each appeared.
    private static func grouped<T>(_ items: [T], by key: (T) -> String) -> [[T]] {
        var order: [String] = []
        var groups: [String: [T]] = [:]
        for item in items {
            let k = key(item)
            if groups[k] == nil { order.append(k) }
            groups[k, default: []].append(item)
        }
        return order.compactMap { groups[$0] }
    }
}
