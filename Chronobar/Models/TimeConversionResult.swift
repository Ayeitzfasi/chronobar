import Foundation

struct TimeConversionResult: Identifiable {
    /// The saved zone's id, so a row keeps its identity from one redraw to the next. A fresh UUID per
    /// conversion made SwiftUI throw away and rebuild every row (and its focus and typed text) on each redraw.
    var id: UUID { zone.id }
    let zone: SavedTimeZone
    let convertedDate: Date
    let formattedTime: String
    let formattedDate: String
    // Relative to the base zone's day: -1 = yesterday, 0 = same day, 1 = tomorrow
    let dayOffset: Int
    /// The zone's offset from UTC at `convertedDate`, in seconds, daylight saving included.
    var utcOffsetSeconds: Int = 0
    /// How far the zone's clock is ahead of (+) or behind (-) the base zone's, in seconds, at `convertedDate`.
    var offsetFromBaseSeconds: Int = 0
    /// Whether daylight saving is in force in the zone at `convertedDate`.
    var isDaylightSaving: Bool = false

    var dayLabel: String {
        switch dayOffset {
        case -1: return "Yesterday"
        case 0:  return "Today"
        case 1:  return "Tomorrow"
        default: return dayOffset > 0 ? "+\(dayOffset)d" : "\(dayOffset)d"
        }
    }

    /// The offset from UTC as people write it: "UTC+4", "UTC-4", "UTC+5:30", "UTC".
    var utcOffsetLabel: String {
        guard utcOffsetSeconds != 0 else { return "UTC" }
        let minutes = abs(utcOffsetSeconds) / 60
        let sign = utcOffsetSeconds > 0 ? "+" : "-"
        let clock = minutes % 60 == 0 ? "\(minutes / 60)" : "\(minutes / 60):" + String(format: "%02d", minutes % 60)
        return "UTC\(sign)\(clock)"
    }

    /// The gap to the base zone: "+4 h", "-30 min", "+5 h 30 min", or "Same time" when there is none.
    /// For the base zone itself this is "Same time" too; a row says "Base" instead.
    var differenceFromBaseLabel: String {
        guard offsetFromBaseSeconds != 0 else { return "Same time" }
        let minutes = abs(offsetFromBaseSeconds) / 60
        let sign = offsetFromBaseSeconds > 0 ? "+" : "-"
        var parts: [String] = []
        if minutes >= 60 { parts.append("\(minutes / 60) h") }
        if minutes % 60 != 0 { parts.append("\(minutes % 60) min") }
        return sign + parts.joined(separator: " ")
    }

    /// The same gap in words for VoiceOver: "1 hour 30 minutes ahead of the base", "same time as the base".
    var spokenDifferenceFromBase: String {
        guard offsetFromBaseSeconds != 0 else { return "same time as the base" }
        let minutes = abs(offsetFromBaseSeconds) / 60
        var parts: [String] = []
        if minutes >= 60 { parts.append("\(minutes / 60) \(minutes / 60 == 1 ? "hour" : "hours")") }
        if minutes % 60 != 0 { parts.append("\(minutes % 60) \(minutes % 60 == 1 ? "minute" : "minutes")") }
        return parts.joined(separator: " ") + (offsetFromBaseSeconds > 0 ? " ahead of the base" : " behind the base")
    }
}
