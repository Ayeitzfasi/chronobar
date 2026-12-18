import AppKit
import SwiftUI
import Testing
@testable import Chronobar

/// The window's notice for a saved list that could not be read (CB-21): when it shows, what it counts, how
/// Dismiss holds, the text Copy to Clipboard puts on the pasteboard (built here without the pasteboard), and
/// that no path changes a kept copy. Each test runs on its own in-memory store.
@Suite("Unreadable save notice")
@MainActor
struct UnreadableSaveNoticeTests {
    typealias Saves = AppStateTests

    private static func copy(_ which: KeptUnreadableSave.Which, _ bytes: Data) -> KeptUnreadableSave {
        KeptUnreadableSave(which: which, bytes: bytes)
    }

    // MARK: - When it shows

    @Test("the notice shows when a kept copy exists, and not otherwise")
    func showsOnlyWithAKeptCopy() {
        // A first launch, and a launch with a save that reads: no copy, no notice.
        #expect(TestSupport.makeState(store: TestSupport.InMemoryStore()).unreadableSaveNotice == nil)
        let readable = TestSupport.InMemoryStore()
        _ = TestSupport.makeState(store: readable, savedZones: SnapshotTests.sampleLocations())
        #expect(TestSupport.makeState(store: readable).unreadableSaveNotice == nil)

        // The launch that finds the save unreadable keeps a copy and shows the notice at once.
        let store = TestSupport.InMemoryStore()
        let launch = Saves.failedLaunch(store, saved: Saves.unreadable)
        #expect(launch.state.unreadableSaveNotice?.copies == [Self.copy(.first, Saves.unreadable)])

        // Once the person changes the list the save reads again, but the copy is still kept, so the notice stays.
        launch.state.addZone(identifier: "Asia/Tokyo", label: "Tokyo")
        #expect(TestSupport.makeState(store: store).unreadableSaveNotice?.copies.count == 1)

        // A copy kept by a build before this one (with nothing dismissed) shows it too.
        let earlier = TestSupport.InMemoryStore([PersistenceService.unreadableZonesKey: Saves.unreadable])
        #expect(TestSupport.makeState(store: earlier).unreadableSaveNotice != nil)
    }

    @Test("a kept value that is not data shows the notice, with its bytes as the preferences file holds it")
    func keptValueThatIsNotData() throws {
        let store = TestSupport.InMemoryStore([PersistenceService.zonesKey: "written by hand"])
        let notice = try #require(TestSupport.makeState(store: store).unreadableSaveNotice)
        let text = try #require(String(data: notice.copies[0].bytes, encoding: .utf8))
        #expect(text.contains("<string>written by hand</string>"), "an XML property list")
    }

    @Test("the notice counts one copy or two, and says which")
    func countsCopies() throws {
        let store = TestSupport.InMemoryStore()
        let one = try #require(Saves.failedLaunch(store, saved: Saves.unreadable).state.unreadableSaveNotice)
        #expect(!one.isTwoCopies)
        #expect(one.message.hasPrefix("Chronobar started with the default places. The old data is kept"))

        let two = try #require(Saves.failedLaunch(store, saved: Saves.otherUnreadable).state.unreadableSaveNotice)
        #expect(two.copies == [Self.copy(.first, Saves.unreadable), Self.copy(.latest, Saves.otherUnreadable)])
        #expect(two.isTwoCopies)
        #expect(two.message.hasPrefix("Chronobar started with the default places. Two copies of the old data are kept"))
    }

    // MARK: - Its words

    private static let oneCopy = UnreadableSaveNotice(copies: [copy(.first, AppStateTests.unreadable)])
    private static let twoCopies = UnreadableSaveNotice(copies: [copy(.first, AppStateTests.unreadable),
                                                                 copy(.latest, AppStateTests.otherUnreadable)])

    @Test("the message says who the copied text is for, for one copy and for two")
    func messages() {
        #expect(UnreadableSaveNotice.title == "Your saved places could not be read")
        #expect(Self.oneCopy.message == "Chronobar started with the default places. The old data is kept on this Mac, unchanged. You can copy it as text to share with someone who can help recover your list. It cannot be loaded back as places.")
        #expect(Self.twoCopies.message == "Chronobar started with the default places. Two copies of the old data are kept on this Mac, unchanged. You can copy both as text to share with someone who can help recover your list. They cannot be loaded back as places.")
    }

    @Test("the Dismiss tooltip says the notice will not offer the data again")
    func dismissTooltip() {
        #expect(UnreadableSaveNotice.dismissHelp
                == "Hide this notice. The old data stays on this Mac, but this notice will not offer it again.")
    }

    @Test("the Copy button's spoken name starts with its visible text, before and after a copy, and the longer wording is its tooltip")
    func copySpokenName() {
        for notice in [Self.oneCopy, Self.twoCopies] {
            for didCopy in [false, true] {
                let button = UnreadableSaveNoticeView.CopyButton(notice: notice, didCopy: didCopy) {}
                #expect(button.title == "Copy to Clipboard", "the visible text does not change with a copy")
                #expect(button.spokenName.hasPrefix(button.title), "Voice Control: \"Click Copy to Clipboard\"")
            }
        }
        #expect(Self.oneCopy.copyHelp == "Copy the old data to the clipboard as text")
        #expect(Self.twoCopies.copyHelp == "Copy both copies of the old data to the clipboard as text")
    }

    /// The size the window lays the Copy button out at: the standard push button at the large size, as in the notice.
    private static func copyButtonSize(_ notice: UnreadableSaveNotice, didCopy: Bool) -> CGSize {
        NSHostingView(rootView: UnreadableSaveNoticeView.CopyButton(notice: notice, didCopy: didCopy) {}
            .controlSize(.large)).fittingSize
    }

    @Test("the Copy button is the same size before and after a copy, so Dismiss never moves under the pointer")
    func copyButtonKeepsItsSize() {
        for notice in [Self.oneCopy, Self.twoCopies] {
            let before = Self.copyButtonSize(notice, didCopy: false)
            #expect(before.width > 0)
            #expect(Self.copyButtonSize(notice, didCopy: true) == before)
        }
    }

    // MARK: - Dismiss

    @Test("Dismiss hides the notice, across launches, until a new, different unreadable save is kept")
    func dismissHoldsUntilADifferentSave() throws {
        let store = TestSupport.InMemoryStore()
        let first = Saves.failedLaunch(store, saved: Saves.unreadable).state
        first.dismissUnreadableSaveNotice()
        #expect(first.unreadableSaveNotice == nil)
        #expect(TestSupport.makeState(store: store).unreadableSaveNotice == nil, "still hidden at the next launch")
        // The same save, still unreadable, is already kept: nothing new, so nothing to say.
        #expect(Saves.failedLaunch(store, saved: Saves.unreadable).state.unreadableSaveNotice == nil)

        // A different unreadable save is kept as the latest copy, and the notice is back, with both.
        let second = Saves.failedLaunch(store, saved: Saves.otherUnreadable).state
        #expect(try #require(second.unreadableSaveNotice).isTwoCopies)
        second.dismissUnreadableSaveNotice()
        #expect(Saves.failedLaunch(store, saved: Saves.otherUnreadable).state.unreadableSaveNotice == nil)

        // A third, different again, replaces the latest copy: the notice is back once more.
        let third = Saves.failedLaunch(store, saved: Saves.thirdUnreadable).state
        #expect(third.unreadableSaveNotice?.copies.last == Self.copy(.latest, Saves.thirdUnreadable))
    }

    @Test("the dismissed fingerprint names the copies without holding their data")
    func fingerprintHoldsNoData() throws {
        let notice = UnreadableSaveNotice(copies: [Self.copy(.first, Saves.unreadable), Self.copy(.latest, Saves.otherUnreadable)])
        #expect(notice.fingerprint.hasPrefix("first copy:"))
        #expect(notice.fingerprint.contains(",latest copy:"))
        for secret in ["Secret Place", "Other Place", "51.5072"] {
            #expect(!notice.fingerprint.contains(secret))
        }
        #expect(UnreadableSaveNotice.current(copies: notice.copies, dismissedFingerprint: notice.fingerprint) == nil)
        #expect(UnreadableSaveNotice.current(copies: [], dismissedFingerprint: nil) == nil)
        let onlyFirst = [Self.copy(.first, Saves.unreadable)]
        #expect(UnreadableSaveNotice.current(copies: onlyFirst, dismissedFingerprint: notice.fingerprint) != nil)
    }

    // MARK: - Copy to Clipboard

    /// The text after a section's label line.
    private static func body(of section: String) -> Substring {
        section[section.index(after: section.firstIndex(of: "\n")!)...]
    }

    @Test("a copy that is valid UTF-8 goes on the clipboard as its stored bytes, unchanged, under a label that says so")
    func utf8BytesUnchanged() {
        // A newline, a non-ASCII name and a trailing newline: all kept as they were.
        let bytes = Data("[{\"label\":\"São Paulo\"}\n]\n".utf8)
        let section = UnreadableSaveNotice.clipboardSection(Self.copy(.first, bytes))
        #expect(section.hasPrefix("Chronobar saved places that could not be read, first copy, as UTF-8 text:\n"))
        #expect(Data(Self.body(of: section).utf8) == bytes)
    }

    @Test("a copy that is not valid UTF-8 goes on the clipboard as base64, which decodes back to the stored bytes")
    func base64RoundTrip() throws {
        let bytes = Data([0xFF, 0xFE, 0x00, 0x80, 0x7F])
        let section = UnreadableSaveNotice.clipboardSection(Self.copy(.latest, bytes))
        #expect(section.hasPrefix("Chronobar saved places that could not be read, latest copy, as base64:\n"))
        #expect(try #require(Data(base64Encoded: String(Self.body(of: section)))) == bytes)
    }

    /// Foundation drops a leading UTF-8 byte-order mark when it decodes on macOS 26, and keeps it on macOS 15 (the
    /// checks workflow). Either way the section must give back the very bytes: as text when the text keeps them,
    /// else as base64.
    @Test("a copy that starts with a byte-order mark comes back as its exact bytes, as text or as base64")
    func byteOrderMarkKept() throws {
        let bytes = Data([0xEF, 0xBB, 0xBF]) + Data("[]".utf8)
        let section = UnreadableSaveNotice.clipboardSection(Self.copy(.first, bytes))
        let body = String(Self.body(of: section))
        if section.contains(", as base64:\n") {
            #expect(try #require(Data(base64Encoded: body)) == bytes)
        } else {
            #expect(section.contains(", as UTF-8 text:\n"))
            #expect(Data(body.utf8) == bytes)
        }
    }

    @Test("with two copies, one paste holds both, each under its own label, the first copy first")
    func bothCopiesLabelled() {
        let notice = UnreadableSaveNotice(copies: [Self.copy(.first, Saves.unreadable), Self.copy(.latest, Data([0xFF]))])
        let sections = notice.clipboardText.components(separatedBy: "\n\n")
        #expect(sections.count == 2)
        #expect(sections[0] == "Chronobar saved places that could not be read, first copy, as UTF-8 text:\n"
                + String(decoding: Saves.unreadable, as: UTF8.self))
        #expect(sections[1] == "Chronobar saved places that could not be read, latest copy, as base64:\n/w==")
    }

    // MARK: - The kept copies stay as they are

    @Test("no path deletes or changes a kept copy: the launches, Dismiss, Copy to Clipboard and every change to the list")
    func keptCopiesNeverChange() throws {
        let store = TestSupport.InMemoryStore()
        Saves.failedLaunch(store, saved: Saves.unreadable)
        let state = Saves.failedLaunch(store, saved: Saves.otherUnreadable).state
        let keptKeys = [PersistenceService.unreadableZonesKey, PersistenceService.latestUnreadableZonesKey]
        let writesBefore = store.writtenKeys.count

        _ = try #require(state.unreadableSaveNotice).clipboardText
        state.dismissUnreadableSaveNotice()
        state.addZone(identifier: "Asia/Tokyo", label: "Tokyo")
        state.updateLabel(try #require(state.savedZones.first { $0.label == "Tokyo" }), label: "Office")
        state.moveZones(from: IndexSet(integer: 0), to: 2)
        state.setBaseZone(state.orderedZones[1])
        state.removeZones(at: IndexSet(integer: 0))
        _ = TestSupport.makeState(store: store)   // a launch after the list reads again

        let written = store.writtenKeys.dropFirst(writesBefore)
        #expect(!written.contains { keptKeys.contains($0) }, "nothing writes a kept copy's key")
        #expect(written.contains(PersistenceService.dismissedUnreadableNoticeKey), "Dismiss writes its own key")
        #expect(store.data(forKey: PersistenceService.unreadableZonesKey) == Saves.unreadable)
        #expect(store.data(forKey: PersistenceService.latestUnreadableZonesKey) == Saves.otherUnreadable)
    }
}
