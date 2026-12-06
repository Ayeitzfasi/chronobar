import SwiftUI

struct DayOffsetBadge: View {
    let dayOffset: Int
    /// Text size. The panel's rows use the default; the Chronobar window's cards set a larger one.
    var size: CGFloat = 10

    /// The tint behind the text. The text itself is the primary label colour, so it reads at AA contrast
    /// on the tint in light and dark (orange or blue text on a tint of itself does not).
    private var tint: Color {
        switch dayOffset {
        case 0:  return .secondary
        case 1...: return .blue
        default: return .orange
        }
    }

    var body: some View {
        Text(label)
            .font(.system(size: size, weight: .medium))
            .monospacedDigit()
            .foregroundStyle(dayOffset == 0 ? Color.secondary : Color.primary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(tint.opacity(dayOffset == 0 ? 0.1 : 0.2))
            )
    }

    private var label: String {
        switch dayOffset {
        case -1: return "Yesterday"
        case 0:  return "Today"
        case 1:  return "Tomorrow"
        default: return dayOffset > 0 ? "+\(dayOffset)d" : "\(dayOffset)d"
        }
    }
}
