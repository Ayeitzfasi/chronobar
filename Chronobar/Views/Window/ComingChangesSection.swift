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
                ForEach(changes) { change in
                    ComingChangeRow(change: change)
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

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(change.dateLabel)
                .font(.system(size: 12, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 84, alignment: .leading)
            Text(change.text)
                .font(.system(size: 13))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(change.spokenLine)
    }
}
