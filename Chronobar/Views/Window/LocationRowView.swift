import SwiftUI

/// One saved location in the Chronobar window, as a card like a row in Apple's Clock: the place and
/// its facts on the left, the local time large on the right.
struct LocationRowView: View {
    let result: TimeConversionResult
    /// Whether this is the base location. `AppState.baseZone`, not the stored flag: with no flagged zone
    /// (the base was removed) the first one is the base, and the gaps are measured from it.
    let isBase: Bool
    /// True when the organisation's profile sets the base: the base badge shows a lock.
    var isBaseLocked = false
    /// While true the name is a text field. Return saves it, Escape leaves the name as it was.
    let isRenaming: Bool
    let onRename: (String) -> Void
    let onCancelRename: () -> Void
    /// The prayer layer for this place at the time shown, or nil while the layer is off.
    var prayer: PrayerOutlook? = nil
    /// Under Automatic, the method this place's times use, which the prayer line names. Nil otherwise.
    var prayerMethod: CalculationMethod? = nil

    @State private var draftName = ""
    @FocusState private var nameFieldFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            placeAndTime
            if let prayer, let zone = TimeZone(identifier: result.zone.identifier) {
                PrayerTimesView(outlook: prayer, zone: zone, date: result.convertedDate, method: prayerMethod)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .contentShape(Rectangle())
        // One spoken line per card. While renaming, the text field must stay reachable on its own.
        .accessibilityElement(children: isRenaming ? .contain : .ignore)
        .accessibilityLabel(isRenaming ? "" : spokenDescription)
    }

    // MARK: - Pieces

    /// The place and its facts on the left, the local time large on the right.
    private var placeAndTime: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    if isRenaming {
                        nameField
                    } else {
                        Text(result.zone.label)
                            .font(.system(size: 17, weight: .semibold))
                            .lineLimit(1)
                    }
                    if result.zone.isManaged {
                        ManagedLock(size: 12)
                    }
                    if isBase {
                        BaseBadge(isLocked: isBaseLocked)
                    }
                }
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                facts
            }

            Spacer(minLength: 12)

            VStack(alignment: .trailing, spacing: 4) {
                localTime
                DayOffsetBadge(dayOffset: result.dayOffset, size: 12)
            }
        }
    }

    private var nameField: some View {
        TextField("Name", text: $draftName)
            .textFieldStyle(.roundedBorder)
            .font(.system(size: 17, weight: .semibold))
            .frame(maxWidth: 220)
            .focused($nameFieldFocused)
            .accessibilityLabel("Location name")
            .onSubmit { onRename(draftName) }
            .onExitCommand { onCancelRename() }
            .onAppear {
                draftName = result.zone.label
                nameFieldFocused = true
            }
    }

    /// The country when the location came from the city list, or can be matched to it (a location saved
    /// by 1.0 has no country of its own); otherwise the time zone's name.
    private var subtitle: String {
        CityTimeZoneMap.country(of: result.zone) ?? result.zone.identifier
    }

    private var facts: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 8) {
                Text(result.utcOffsetLabel)
                Text("·").accessibilityHidden(true)
                Text(isBase ? "Base time" : result.differenceFromBaseLabel)
            }
            .lineLimit(1)
            // On its own line, so "DST on until 28 Mar 2027" is never cut off at the window's smallest width.
            if let daylightSaving {
                HStack(spacing: 4) {
                    // The one semantic colour on a card: orange means daylight saving is on. The words say it too.
                    if daylightSaving.status.isOn {
                        Image(systemName: "sun.max.fill")
                            .foregroundStyle(.orange)
                            .accessibilityHidden(true)
                    }
                    Text(daylightSaving.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .font(.system(size: 12))
        .monospacedDigit()
        .foregroundStyle(.secondary)
    }

    /// "4:30 PM" as a large "4:30" with a smaller "PM"; a 24-hour time has no suffix and stays whole.
    private var localTime: some View {
        let (clock, period) = Self.splitTime(result.formattedTime)
        return HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(clock)
                .font(.system(size: 36, weight: .light))
                .monospacedDigit()
            if let period {
                Text(period)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    /// Splits a formatted short time at its last space (a plain or a narrow no-break space) when what
    /// follows is not a digit: "4:30 PM" gives ("4:30", "PM"); "16:30" gives ("16:30", nil).
    static func splitTime(_ formatted: String) -> (clock: String, period: String?) {
        guard let space = formatted.lastIndex(where: { $0.isWhitespace }) else { return (formatted, nil) }
        let period = formatted[formatted.index(after: space)...]
        guard let first = period.first, !first.isNumber else { return (formatted, nil) }
        return (String(formatted[..<space]).trimmingCharacters(in: .whitespaces), String(period))
    }

    /// Where the location stands with daylight saving, and the words for it, as of the time the card shows.
    /// Nil for a zone name this Mac does not know.
    private var daylightSaving: (status: DaylightSavingStatus, text: String, spoken: String)? {
        guard let zone = TimeZone(identifier: result.zone.identifier) else { return nil }
        let status = DaylightSavingService.status(for: zone, at: result.convertedDate)
        return (status, DaylightSavingWording.statusLine(status, in: zone), DaylightSavingWording.spokenStatusLine(status, in: zone))
    }

    private var spokenDescription: String {
        var parts = [result.zone.label + ", " + subtitle,
                     "\(result.formattedTime), \(result.dayLabel)",
                     result.utcOffsetLabel]
        parts.append(isBase ? "Base location" : result.spokenDifferenceFromBase)
        if result.zone.isManaged || (isBase && isBaseLocked) { parts.append(ManagedLock.text) }
        if let daylightSaving { parts.append(daylightSaving.spoken) }
        if let prayer, let zone = TimeZone(identifier: result.zone.identifier) {
            parts.append(PrayerWording.spokenSummary(prayer, in: zone, at: result.convertedDate, method: prayerMethod))
        }
        return parts.joined(separator: ". ")
    }
}

/// Marks the location the other differences are measured from.
struct BaseBadge: View {
    /// The organisation's profile sets the base: a lock follows the word.
    var isLocked = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "star.fill")
                .foregroundStyle(Color.accentColor)
            Text("Base")
                .foregroundStyle(.primary)
            if isLocked {
                ManagedLock(size: 9)
            }
        }
        .font(.system(size: 11, weight: .medium))
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .background(Capsule().fill(Color.accentColor.opacity(0.18)))
    }
}
