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

    /// Set by a copy, so the button's icon turns to a checkmark, in place. It stays until the notice goes: a
    /// second click copies again and needs no other answer.
    @State private var didCopy: Bool

    /// `didCopy` is for screenshots; the notice opens with nothing copied.
    init(notice: UnreadableSaveNotice, didCopy: Bool = false, onDismiss: @escaping () -> Void) {
        self.notice = notice
        self.onDismiss = onDismiss
        _didCopy = State(initialValue: didCopy)
    }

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
                    CopyButton(notice: notice, didCopy: didCopy, action: copy)

                    Button("Dismiss", action: onDismiss)
                        .accessibilityLabel("Dismiss this notice")
                        .help(UnreadableSaveNotice.dismissHelp)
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

    /// "Copy to Clipboard", the same size before and after a copy, so Dismiss never moves under the pointer. A
    /// copy changes only the icon, to a checkmark; the words stay, so the button, its spoken name and what Voice
    /// Control listens for never change.
    struct CopyButton: View {
        let notice: UnreadableSaveNotice
        let didCopy: Bool
        let action: () -> Void

        var title: String { UnreadableSaveNotice.copyButtonTitle }
        /// What VoiceOver reads and Voice Control answers to: the words on the button. The longer wording is the
        /// tooltip, which VoiceOver reads as the hint.
        var spokenName: String { title }

        var body: some View {
            Button(action: action) {
                Label {
                    Text(title)
                } icon: {
                    // Both symbols in one place, the unused one hidden, so the icon takes the larger of the two
                    // in both states: the checkmark is narrower and shorter than the documents.
                    ZStack {
                        Image(systemName: "doc.on.doc").opacity(didCopy ? 0 : 1)
                        Image(systemName: "checkmark").opacity(didCopy ? 1 : 0)
                    }
                }
            }
            .accessibilityLabel(spokenName)
            // After a copy VoiceOver reads "Copied" as the button's value, as the checkmark shows it.
            .accessibilityValue(didCopy ? "Copied" : "")
            .help(notice.copyHelp)
        }
    }

    /// Puts the kept data on the pasteboard and says so in place and to VoiceOver.
    private func copy() {
        // The same two calls as the panel's Copy button; not shared, as a helper would wrap two system calls and save nothing.
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(notice.clipboardText, forType: .string)
        didCopy = true
        WorldClockWindowView.announce("Copied to the clipboard.")
    }
}
