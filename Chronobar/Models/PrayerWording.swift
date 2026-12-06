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
    /// "3:12 PM" or "15:12". The same formatter settings as `TimeZoneService.convert` on purpose, so a prayer
    /// time and a clock are always written alike; that one keeps its own formatter for a whole batch of zones.
    static func time(_ date: Date, in zone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        formatter.timeZone = zone
        return formatter.string(from: date)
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

    /// The method a card names under Automatic, for VoiceOver: "Calculation method: Umm al-Qura". The card
    /// shows the method's name alone (`CalculationMethod.displayName`).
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
