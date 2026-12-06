import Foundation

/// How offsets and gaps are written in words, in one place: "UTC+5:30", "9 h 30 min", "1 hour 30 minutes".
/// `TimeConversionResult` and the daylight-saving view both use it, so the two never word a gap differently.
enum OffsetWording {
    /// An offset from UTC as people write it: "UTC+4", "UTC-4", "UTC+5:30", "UTC".
    static func utc(_ seconds: Int) -> String {
        guard seconds != 0 else { return "UTC" }
        let minutes = abs(seconds) / 60
        let sign = seconds > 0 ? "+" : "-"
        let clock = minutes % 60 == 0 ? "\(minutes / 60)" : "\(minutes / 60):" + String(format: "%02d", minutes % 60)
        return "UTC\(sign)\(clock)"
    }

    /// A length of time without its sign, in short form: "4 h", "30 min", "9 h 30 min". Zero is "0 min".
    static func duration(_ seconds: Int) -> String {
        let minutes = abs(seconds) / 60
        var parts: [String] = []
        if minutes >= 60 { parts.append("\(minutes / 60) h") }
        if minutes % 60 != 0 { parts.append("\(minutes % 60) min") }
        return parts.isEmpty ? "0 min" : parts.joined(separator: " ")
    }

    /// The same length in words for VoiceOver: "4 hours", "1 hour 30 minutes". Zero is "0 minutes".
    static func spokenDuration(_ seconds: Int) -> String {
        let minutes = abs(seconds) / 60
        var parts: [String] = []
        if minutes >= 60 { parts.append("\(minutes / 60) \(minutes / 60 == 1 ? "hour" : "hours")") }
        if minutes % 60 != 0 { parts.append("\(minutes % 60) \(minutes % 60 == 1 ? "minute" : "minutes")") }
        return parts.isEmpty ? "0 minutes" : parts.joined(separator: " ")
    }
}
