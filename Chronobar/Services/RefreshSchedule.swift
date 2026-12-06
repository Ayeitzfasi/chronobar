import Foundation
import SwiftUI

/// When something on screen next needs to change. Worked out in one place so it can be tested.
enum RefreshSchedule {
    /// The first whole minute strictly after `date`: the next moment a clock shows a new minute.
    ///
    /// It counts in whole minutes since 1970 in UTC, with no calendar. Every time zone in use
    /// today, with or without daylight saving, sits a whole number of minutes from UTC, and a
    /// daylight-saving change moves the clock by whole minutes too. So a minute boundary falls on
    /// the same instant in every zone, and on a change day the next boundary is still exactly one
    /// minute after the last, never skipped or repeated.
    static func nextMinute(after date: Date) -> Date {
        let minutes = (date.timeIntervalSince1970 / 60).rounded(.down)
        return Date(timeIntervalSince1970: (minutes + 1) * 60)
    }
}

/// Updates a `TimelineView` on each minute boundary, for views that show the time.
///
/// The first update is the start date itself, then one at every whole minute. With `isLive` false
/// (a time has been picked, so the clock is not following the Mac) there is only the first update,
/// and nothing ever wakes the view. A `TimelineView` also stops updating while its view is not on
/// screen, which is what keeps a closed panel idle.
struct MinuteTimelineSchedule: TimelineSchedule {
    var isLive: Bool = true

    func entries(from startDate: Date, mode: TimelineScheduleMode) -> Entries {
        Entries(pending: startDate, repeats: isLive)
    }

    struct Entries: Sequence, IteratorProtocol {
        var pending: Date?
        let repeats: Bool

        mutating func next() -> Date? {
            guard let current = pending else { return nil }
            pending = repeats ? RefreshSchedule.nextMinute(after: current) : nil
            return current
        }
    }
}
