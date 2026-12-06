import Foundation

/// The words for the prayer times layer, in one place, so the window, the panel and the tests say the same
/// thing. Lengths of time are worded by `OffsetWording`. No UI and no state.
enum PrayerWording {
    /// What a location without coordinates says.
    static let needsCity = "Add a city to see prayer times"
    /// What a location says on a day Adhan cannot work out.
    static let unavailable = "No prayer times for this place today"

    /// "Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha".
    static func name(_ prayer: Prayer) -> String {
        switch prayer {
        case .fajr: return "Fajr"
        case .sunrise: return "Sunrise"
        case .dhuhr: return "Dhuhr"
        case .asr: return "Asr"
        case .maghrib: return "Maghrib"
        case .isha: return "Isha"
        }
    }

    /// Whole minutes from `date` until `target`, rounded up. The minute tick redraws a moment after each
    /// boundary, so 71 min 59.99 s is "72 min", and a prayer under a minute away is "1 min", never "0 min".
    static func minutesLeft(until target: Date, from date: Date) -> Int {
        max(Int((target.timeIntervalSince(date) / 60).rounded(.up)), 0)
    }

    /// "Asr in 1 h 12 min".
    static func countdown(to next: ScheduledPrayer, from date: Date) -> String {
        "\(name(next.prayer)) in \(OffsetWording.duration(minutesLeft(until: next.date, from: date) * 60))"
    }

    /// The same for VoiceOver: "Asr in 1 hour 12 minutes".
    static func spokenCountdown(to next: ScheduledPrayer, from date: Date) -> String {
        "\(name(next.prayer)) in \(OffsetWording.spokenDuration(minutesLeft(until: next.date, from: date) * 60))"
    }

    /// A prayer's time in the location's zone, in the Mac's short time style, as the clocks are shown:
    /// "3:12 PM" or "15:12". The same formatter as the clocks (`TimeZoneService.shortTimeFormatter`), so a
    /// prayer time and a clock are always written alike.
    static func time(_ date: Date, in zone: TimeZone) -> String {
        TimeZoneService.shortTimeFormatter(in: zone).string(from: date)
    }

    /// The panel row's one line: "Asr 3:12 PM", or "Fajr 5:31 AM tomorrow" after Isha. Nil when there is
    /// nothing to show (no coordinates, or no times), so a panel row stays as it was.
    static func panelLine(_ outlook: PrayerOutlook, in zone: TimeZone) -> String? {
        guard case let .times(_, next, nextIsTomorrow) = outlook else { return nil }
        return "\(name(next.prayer)) \(time(next.date, in: zone))" + (nextIsTomorrow ? " tomorrow" : "")
    }

    /// The panel line for VoiceOver: "Next prayer: Asr at 3:12 PM".
    static func spokenPanelLine(_ outlook: PrayerOutlook, in zone: TimeZone) -> String? {
        guard case let .times(_, next, nextIsTomorrow) = outlook else { return nil }
        return "Next prayer: \(name(next.prayer)) at \(time(next.date, in: zone))" + (nextIsTomorrow ? " tomorrow" : "")
    }

    /// The methods whose names are also place names (or a people's, "Egyptian"). On a card "Dubai" under the
    /// place name "Dubai" would read as the place, so these get "method" after them (CB-18).
    static let placeNamedMethods: Set<CalculationMethod> = [
        .dubai, .karachi, .kuwait, .qatar, .singapore, .tehran, .turkey, .egyptian,
    ]

    /// The method a card names under Automatic: "Dubai method" for a method named after a place, and the bare
    /// name for every other ("Umm al-Qura", "Moonsighting Committee"), which already reads as a method and
    /// stays short enough not to be cut off at the window's 460-point minimum width. The coordinator's
    /// decision on CB-18, 6 December 2026 (Zeroe decision 32). The tooltip and VoiceOver say `spokenMethod`.
    static func cardMethod(_ method: CalculationMethod) -> String {
        placeNamedMethods.contains(method) ? "\(method.displayName) method" : method.displayName
    }

    /// The method a card names under Automatic, for VoiceOver and the tooltip: "Calculation method: Umm al-Qura".
    /// The card itself shows `cardMethod`.
    static func spokenMethod(_ method: CalculationMethod) -> String {
        "Calculation method: \(method.displayName)"
    }

    /// The whole layer for one card, for VoiceOver: "Next prayer: Asr in 1 hour 12 minutes. Fajr 5:31 AM,
    /// Sunrise 6:45 AM, …", then, under Automatic, the method. A location without coordinates says why there
    /// is nothing.
    static func spokenSummary(_ outlook: PrayerOutlook, in zone: TimeZone, at date: Date,
                              method: CalculationMethod? = nil) -> String {
        switch outlook {
        case .needsCity: return needsCity
        case .unavailable: return unavailable
        case let .times(today, next, nextIsTomorrow):
            let lead = "Next prayer: \(spokenCountdown(to: next, from: date))" + (nextIsTomorrow ? ", tomorrow" : "")
            let list = today.map { "\(name($0.prayer)) \(time($0.date, in: zone))" }.joined(separator: ", ")
            return "\(lead). Today: \(list)" + (method.map { ". \(spokenMethod($0))" } ?? "")
        }
    }
}
