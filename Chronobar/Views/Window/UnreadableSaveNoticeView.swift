import AppKit
import SwiftUI

/// The notice above the list in the Chronobar window when a saved list could not be read (CB-21): what
/// happened, that the old data is kept unchanged, and two buttons. "Copy to Clipboard" puts the kept data on
/// the pasteboard as text (`UnreadableSaveNotice.clipboardText`); "Dismiss" hides the notice until a new,
/// different unreadable save is kept. Neither changes a kept copy. Not a modal alert and not in the menu bar
/// panel: the places shown work as they are, so nothing here blocks the window.
struct UnreadableSaveNoticeView: View {
    let notice: UnreadableSaveNotice
    let onDismiss: () -> Void

    /// Set by a copy, so the button says it worked, in place. It stays until the notice goes: a second click
    /// copies again and needs no other answer.
    @State private var didCopy = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .accessibilityHidden(true)   // the title says it
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(UnreadableSaveNotice.title)
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    // In the primary label colour: the secondary one is under 4.5:1 on the window background.
                    Text(notice.message)
                        .font(.callout)
                }
                .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Button(action: copy) {
                        Label(didCopy ? "Copied" : "Copy to Clipboard",
                              systemImage: didCopy ? "checkmark" : "doc.on.doc")
                    }
                    .accessibilityLabel(notice.copySpokenLabel)
                    .help(notice.isTwoCopies ? "Copy both copies of the old data as text" : "Copy the old data as text")

                    Button("Dismiss", action: onDismiss)
                        .accessibilityLabel("Dismiss this notice")
                        .help("Hide this notice. The old data stays kept.")
                }
                // The standard push button at its large size: about 28 points high on macOS 26 (measured from
                // the screenshots), nearer the action bar's 32-point targets than the regular size's 24. The
                // style draws it, so no height is set per macOS version.
                .controlSize(.large)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Saved places notice")
    }

    /// Puts the kept data on the pasteboard, as the panel's Copy button does, and says so in place and to
    /// VoiceOver.
    private func copy() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(notice.clipboardText, forType: .string)
        didCopy = true
        WorldClockWindowView.announce("Copied to the clipboard.")
    }
}
