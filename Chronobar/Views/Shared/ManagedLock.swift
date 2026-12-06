import SwiftUI

/// The lock beside anything the organisation's configuration profile sets (`ManagedSettings`). The tooltip
/// and the spoken label say who set it, so the lock is never the only sign.
struct ManagedLock: View {
    static let text = "Set by your organisation"

    var size: CGFloat = 11

    var body: some View {
        Image(systemName: "lock.fill")
            .font(.system(size: size))
            .foregroundStyle(.secondary)
            .help(Self.text)
            .accessibilityLabel(Self.text)
    }
}
