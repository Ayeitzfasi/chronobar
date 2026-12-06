import CryptoKit
import Foundation

/// One saved list that could not be read, as `PersistenceService` keeps it (CB-20): the first such save, or
/// the latest different one.
struct KeptUnreadableSave: Equatable {
    enum Which: Equatable {
        case first, latest
    }

    let which: Which
    /// The kept value's bytes, exactly as stored: the data itself, or, for a value that is not data (a string
    /// or number written by hand), the value as an XML property list, as the preferences file holds it.
    let bytes: Data

    /// The name the clipboard text gives this copy.
    var name: String {
        switch which {
        case .first: return "first copy"
        case .latest: return "latest copy"
        }
    }
}

/// The notice the Chronobar window shows when a save that could not be read is kept (CB-21): what it says,
/// and the text "Copy to Clipboard" puts on the pasteboard. It never changes a kept copy.
struct UnreadableSaveNotice: Equatable {
    /// One or two copies, the first before the latest.
    let copies: [KeptUnreadableSave]

    /// The notice for the copies kept, or nil when none is kept or the person dismissed these very copies.
    /// A dismissal holds until a new, different unreadable save is kept, which changes the fingerprint.
    static func current(copies: [KeptUnreadableSave], dismissedFingerprint: String?) -> UnreadableSaveNotice? {
        guard !copies.isEmpty else { return nil }
        let notice = UnreadableSaveNotice(copies: copies)
        return notice.fingerprint == dismissedFingerprint ? nil : notice
    }

    /// Names these copies without holding their data: each copy's name and the SHA-256 of its bytes. Saved
    /// when the notice is dismissed, so a later launch with the same copies keeps it hidden, and any new copy
    /// shows it again. A digest, so the person's places are not stored a third time.
    var fingerprint: String {
        copies.map { copy in
            let digest = SHA256.hash(data: copy.bytes).map { String(format: "%02x", $0) }.joined()
            return "\(copy.name):\(digest)"
        }.joined(separator: ",")
    }

    var isTwoCopies: Bool { copies.count > 1 }

    // MARK: - Wording

    static let title = "Your saved places could not be read"

    /// Says who the copied text is for: someone who can help recover the list.
    var message: String {
        isTwoCopies
            ? "Chronobar started with the default places. Two copies of the old data are kept on this Mac, unchanged. You can copy both as text to share with someone who can help recover your list. They cannot be loaded back as places."
            : "Chronobar started with the default places. The old data is kept on this Mac, unchanged. You can copy it as text to share with someone who can help recover your list. It cannot be loaded back as places."
    }

    /// The Copy button's text, before and after a copy, and its spoken name: Voice Control finds a button by
    /// the words on it.
    static let copyButtonTitle = "Copy to Clipboard"

    /// The Copy button's tooltip, which VoiceOver reads as its hint: the longer wording, saying what is copied.
    var copyHelp: String {
        isTwoCopies
            ? "Copy both copies of the old data to the clipboard as text"
            : "Copy the old data to the clipboard as text"
    }

    /// The Dismiss button's tooltip. Dismiss is final for these copies, so it says so.
    static let dismissHelp = "Hide this notice. The old data stays on this Mac, but this notice will not offer it again."

    // MARK: - The text for the clipboard

    /// Every copy, each under its own label line, with a blank line between two copies.
    var clipboardText: String {
        copies.map(Self.clipboardSection).joined(separator: "\n\n")
    }

    /// One copy: a label line naming it and saying how its bytes are written, then the bytes. Bytes that are
    /// valid UTF-8 are written as they are, so the text after the label is the stored data unchanged; any
    /// other bytes are written as base64, which decodes back to them. The text is checked to give back the
    /// very bytes (a decoder may drop a byte-order mark, say), and base64 is used when it does not.
    static func clipboardSection(_ copy: KeptUnreadableSave) -> String {
        if let text = String(data: copy.bytes, encoding: .utf8), Data(text.utf8) == copy.bytes {
            return "Chronobar saved places that could not be read, \(copy.name), as UTF-8 text:\n\(text)"
        }
        return "Chronobar saved places that could not be read, \(copy.name), as base64:\n\(copy.bytes.base64EncodedString())"
    }
}
