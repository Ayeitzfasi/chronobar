import SwiftUI

/// The "Coming changes" part of the Chronobar window: the next 12 months of daylight-saving changes and
/// shifting gaps, one line each, in date order. It is a section of the window's list, so it scrolls with
/// the locations. Its rows are not tagged, so they can never be selected, moved or removed.
struct ComingChangesSection: View {
    let changes: [ComingChange]

    var body: some View {
        Section {
            if changes.isEmpty {
                Text("No daylight-saving changes in the next 12 months")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 6)
            } else {
                ForEach(Array(changes.enumerated()), id: \.element.id) { index, change in
                    // The date is shown once for a run of lines on the same date.
                    ComingChangeRow(change: change, showsDate: index == 0 || changes[index - 1].dateLabel != change.dateLabel)
                        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
                }
            }
            note
        } header: {
            Text("Coming changes")
                .font(.headline)
                .foregroundStyle(.primary)
                .padding(.top, 12)
                .accessibilityAddTraits(.isHeader)
        }
    }

    /// What the dates mean, so a reader is never unsure which calendar a date is in.
    private var note: some View {
        Text("The next 12 months. Each date is the date where the clocks change.")
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 4)
    }
}

/// One line: the date on the left, what happens on the right, wrapping rather than clipping.
struct ComingChangeRow: View {
    let change: ComingChange
    /// False for a line that follows another on the same date; the spoken line still says the date.
    let showsDate: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(showsDate ? change.dateLabel : "")
                .font(.system(size: 12, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 84, alignment: .leading)
            // The kind of line, in a symbol: the clocks change, or a gap is not its usual one. The words say it too.
            Image(systemName: change.kind == .clocksChange ? "clock.arrow.2.circlepath" : "arrow.left.arrow.right")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .frame(width: 16)
                .accessibilityHidden(true)
            Text(change.text)
                .font(.system(size: 13))
                .foregroundStyle(change.kind == .clocksChange ? .primary : .secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(change.spokenLine)
    }
}
