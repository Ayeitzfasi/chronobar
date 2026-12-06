import SwiftUI

/// The prayer layer on a card in the Chronobar window: the next prayer and the time left, over today's six
/// times in the location's own zone, with the next one marked. A place without coordinates says how to get
/// times. It draws only; the times come from `AppState.prayerOutlook` and move on with the card's minute redraw.
/// The card speaks the whole layer in one line (`PrayerWording.spokenSummary`, the method included), so
/// nothing here is spoken alone, except while the card is renaming and its children are reachable: then
/// the method's own label says "Calculation method: …".
struct PrayerTimesView: View {
    let outlook: PrayerOutlook
    /// The location's zone: every time is shown in it.
    let zone: TimeZone
    /// The time the card shows, which the countdown counts from.
    let date: Date
    /// Under Automatic, the method these times use: the next line names it. Nil when one method is set.
    var method: CalculationMethod? = nil

    var body: some View {
        switch outlook {
        case .needsCity:
            note(PrayerWording.needsCity)
        case .unavailable:
            note(PrayerWording.unavailable)
        case let .times(today, next, nextIsTomorrow):
            VStack(alignment: .leading, spacing: 4) {
                nextLine(next, isTomorrow: nextIsTomorrow)
                HStack(spacing: 4) {
                    ForEach(today) { scheduled in
                        cell(scheduled, isNext: !nextIsTomorrow && scheduled.prayer == next.prayer)
                    }
                }
            }
        }
    }

    // MARK: - Pieces

    /// "Asr in 1 h 12 min", and after Isha "Fajr in 6 h 3 min · tomorrow 5:31 AM", since tomorrow's Fajr is
    /// not one of the six shown. Under Automatic the method follows at the end of the line ("Umm al-Qura",
    /// "Dubai method": `PrayerWording.cardMethod`),
    /// and is the part that gives way when the window is narrow.
    private func nextLine(_ next: ScheduledPrayer, isTomorrow: Bool) -> some View {
        // On one baseline: the countdown is 13 points and the rest 12.
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(PrayerWording.countdown(to: next, from: date))
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.primary)
                .layoutPriority(2)
            if isTomorrow {
                Text("·")
                Text("tomorrow \(PrayerWording.time(next.date, in: zone))")
                    .layoutPriority(1)
            }
            if let method {
                Spacer(minLength: 8)
                Text(PrayerWording.cardMethod(method))
                    .truncationMode(.tail)
                    .help(PrayerWording.spokenMethod(method))
                    .accessibilityLabel(PrayerWording.spokenMethod(method))
            }
        }
        .font(.system(size: 12))
        .foregroundStyle(.secondary)
        .monospacedDigit()
        .lineLimit(1)
    }

    /// One prayer: its name over its time. The next one sits on an accent tint with its name in semibold; one
    /// already past today is quieter. The words say which is next too (the line above). Its time keeps the
    /// regular weight: the tint and the name already mark it.
    private func cell(_ scheduled: ScheduledPrayer, isNext: Bool) -> some View {
        let isPast = scheduled.date <= date
        let (clock, period) = LocationRowView.splitTime(PrayerWording.time(scheduled.date, in: zone))
        return VStack(spacing: 2) {
            Text(PrayerWording.name(scheduled.prayer))
                .font(.system(size: 11, weight: isNext ? .semibold : .regular))
                .foregroundStyle(isNext ? Color.primary : Color.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(clock)
                    .font(.system(size: 13))
                if let period {
                    Text(period)
                        .font(.system(size: 10))
                }
            }
            .monospacedDigit()
            .foregroundStyle(isPast && !isNext ? Color.secondary : Color.primary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isNext ? Color.accentColor.opacity(0.18) : Color.clear)
        )
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
    }
}
