import Foundation

enum TimeZoneService {
    /// How far `zone`'s clock is ahead of (+) or behind (-) the base zone's at `date`, in seconds.
    /// The daylight-saving view measures its gaps with this too.
    static func offsetFromBase(of zone: TimeZone, base: TimeZone, at date: Date) -> Int {
        zone.secondsFromGMT(for: date) - base.secondsFromGMT(for: date)
    }

    /// A formatter for a time in `zone` in the Mac's short time style: "3:12 PM" or "15:12". The clocks
    /// (`convert`) and the prayer times (`PrayerWording.time`) both use it, so the two are always written alike.
    static func shortTimeFormatter(in zone: TimeZone) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        formatter.timeZone = zone
        return formatter
    }

    static func convert(date: Date, zones: [SavedTimeZone]) -> [TimeConversionResult] {
        let sorted = zones.sorted { $0.sortOrder < $1.sortOrder }

        // Base zone used as the reference day for offset calculation
        let baseZone = sorted.first(where: { $0.isBaseZone }) ?? sorted.first
        let baseTZ = baseZone.flatMap { TimeZone(identifier: $0.identifier) } ?? .current

        var baseCal = Calendar(identifier: .gregorian)
        baseCal.timeZone = baseTZ

        // Use UTC noon as a neutral anchor to compare calendar dates without
        // timestamp arithmetic skewing the result (e.g. a 20-hour gap that
        // spans two calendar days should still count as 1 day offset)
        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = TimeZone(secondsFromGMT: 0)!

        let baseDay = baseCal.dateComponents([.year, .month, .day], from: date)
        guard let baseNoon = utcCal.date(from: DateComponents(
            year: baseDay.year, month: baseDay.month, day: baseDay.day, hour: 12
        )) else { return [] }

        // One formatter for the whole batch; each zone sets its own time zone on it below.
        let timeFormatter = shortTimeFormatter(in: baseTZ)

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "EEE, MMM d"

        return sorted.compactMap { zone in
            guard let tz = TimeZone(identifier: zone.identifier) else { return nil }

            var targetCal = Calendar(identifier: .gregorian)
            targetCal.timeZone = tz

            // Get the calendar date in the target timezone and anchor to UTC noon
            let targetDay = targetCal.dateComponents([.year, .month, .day], from: date)
            guard let targetNoon = utcCal.date(from: DateComponents(
                year: targetDay.year, month: targetDay.month, day: targetDay.day, hour: 12
            )) else { return nil }

            // Compare calendar days, not timestamps
            let dayOffset = utcCal.dateComponents([.day], from: baseNoon, to: targetNoon).day ?? 0

            timeFormatter.timeZone = tz
            dateFormatter.timeZone = tz

            return TimeConversionResult(
                zone: zone,
                convertedDate: date,
                formattedTime: timeFormatter.string(from: date),
                formattedDate: dateFormatter.string(from: date),
                dayOffset: dayOffset,
                utcOffsetSeconds: tz.secondsFromGMT(for: date),
                offsetFromBaseSeconds: offsetFromBase(of: tz, base: baseTZ, at: date)
            )
        }
    }
}
