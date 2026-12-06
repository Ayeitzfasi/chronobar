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

    var dayLabel: String {
        switch dayOffset {
        case -1: return "Yesterday"
        case 0:  return "Today"
        case 1:  return "Tomorrow"
        default: return dayOffset > 0 ? "+\(dayOffset)d" : "\(dayOffset)d"
        }
    }
}
