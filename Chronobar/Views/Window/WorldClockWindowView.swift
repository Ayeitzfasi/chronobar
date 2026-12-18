import SwiftUI

/// The Chronobar window: every saved location as a card, with the controls to add, rename, reorder,
/// remove and choose the base. It changes the saved locations only through AppState, so the menu bar
/// panel shows each change at once and each one is saved.
///
/// Keyboard: Tab moves between the controls; in the list the arrow keys move the selection, Return
/// renames it and Delete removes it (not while a name is being edited, when Delete edits the text); Option-Command with the up or down arrow moves it; Command-N adds.
/// Command-Z undoes a remove, and selects the location it brings back; Shift-Command-Z redoes it, on the
/// window's undo manager. As in any Mac window, that one undo stack also holds a name's typing: while a name
/// is edited, Command-Z undoes the typing first, then the last remove.
struct WorldClockWindowView: View {
    @EnvironmentObject var appState: AppState
    /// The window's undo manager: a remove is registered here, so Command-Z (Edit > Undo) puts it back.
    /// It goes with the window, so an undo never outlives the window, nor a quit.
    @Environment(\.undoManager) private var undoManager

    @State private var selection: UUID?
    @State private var renamingID: UUID?
    @State private var isAdding = false
    /// The last remove, for the Undo control in the action bar.
    @State private var undoOffer: UndoOffer?
    /// The list has the keyboard: set after the Undo button, which goes away as it is pressed, so the arrow
    /// keys and Delete carry on in the list.
    @FocusState private var isListFocused: Bool

    /// `selection` and `undoOffer` are for screenshots and tests; the window opens with nothing selected
    /// and nothing to undo.
    init(selection: UUID? = nil, undoOffer: UndoOffer? = nil) {
        _selection = State(initialValue: selection)
        _undoOffer = State(initialValue: undoOffer)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            // A saved list that could not be read (CB-21): above the list, until dismissed.
            if let notice = appState.unreadableSaveNotice {
                UnreadableSaveNoticeView(notice: notice) { appState.dismissUnreadableSaveNotice() }
                Divider()
            }
            // The times move on at each whole minute (and only while this window is on screen), on the same
            // minute timeline as the panel, and stop while a time is picked.
            TimelineView(appState.timelineSchedule) { _ in
                locations
            }
            Divider()
            actionBar
        }
        .frame(minWidth: 460, minHeight: 420)
        // An undo of a remove, by Command-Z or the Undo control, selects what came back, and ends any refusal
        // the Undo control was showing.
        .onReceive(appState.zonesRestored) { restored in
            if let id = Self.selectionAfterRestore(restored, in: appState.orderedZones) { selection = id }
            undoOffer = Self.offerAfterRestore(undoOffer)
        }
        .sheet(isPresented: $isAdding) {
            AddLocationView { selection = $0 }
                .environmentObject(appState)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("World Clock")
                    .font(.title2.weight(.semibold))
                HStack(spacing: 5) {
                    Image(systemName: appState.isUsingNow ? "circle.fill" : "clock.badge.exclamationmark")
                        .font(.caption2)
                        .foregroundStyle(appState.isUsingNow ? Color.green : Color.orange)
                        .accessibilityHidden(true)
                    Text(appState.isUsingNow ? "Live" : "Showing a time you picked")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }

            Spacer()

            if !appState.isUsingNow {
                Button {
                    appState.resetToNow()
                } label: {
                    Label("Now", systemImage: "clock.arrow.circlepath")
                }
                .accessibilityLabel("Back to live time")
                .help("Back to live time")
            }

            Button {
                isAdding = true
            } label: {
                Label("Add Location", systemImage: "plus")
            }
            .keyboardShortcut("n")
            .accessibilityLabel("Add a location")
            .help("Add a location (\u{2318}N)")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    // MARK: - Locations

    @ViewBuilder
    private var locations: some View {
        let rows = appState.conversionResults
        if rows.isEmpty {
            emptyState
        } else {
            List(selection: $selection) {
                Section {
                    ForEach(rows) { result in
                        LocationRowView(
                            result: result,
                            isBase: result.id == appState.baseZone?.id,
                            isBaseLocked: appState.isBaseLocked,
                            isRenaming: renamingID == result.id,
                            onRename: { rename(result.zone, to: $0) },
                            onCancelRename: { renamingID = nil },
                            prayer: appState.prayerOutlook(for: result.zone, at: result.convertedDate),
                            prayerMethod: appState.automaticPrayerMethod(for: result.zone)
                        )
                        .tag(result.id)
                        // Separators start at the card's left edge, whatever the facts line holds.
                        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
                        .contextMenu { actions(for: result.zone) }
                        // VoiceOver offers only the actions that can work on this card, as the bar and menu do.
                        .accessibilityActions { accessibilityActions(for: result.zone) }
                    }
                    .onMove { appState.moveZones(from: $0, to: $1) }
                }
                // Worked out once for the whole window at each redraw (the minute timeline around it).
                ComingChangesSection(changes: appState.comingChanges)
            }
            .listStyle(.inset)
            .focused($isListFocused)
            .accessibilityLabel("Locations")
            .onDeleteCommand {
                if let id = Self.locationToRemove(selection: selection, renamingID: renamingID) { remove(id) }
            }
        }
    }

    /// The location the Delete key removes: the selected one, and none while a name is being edited.
    /// Delete and Backspace then belong to the text, which is what a person editing a name means by them.
    /// The Remove button and the context menu are deliberate clicks and do not use this.
    static func locationToRemove(selection: UUID?, renamingID: UUID?) -> UUID? {
        renamingID == nil ? selection : nil
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "globe.europe.africa")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("No locations yet")
                .font(.title3.weight(.semibold))
            Text("Add the places you work with to see the time in each.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Add Location") { isAdding = true }
                .buttonStyle(.borderedProminent)
                .padding(.top, 4)
                .accessibilityLabel("Add a location")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Actions on the selected location

    private var actionBar: some View {
        HStack(spacing: 4) {
            actionButtons
            Spacer(minLength: 12)
            if let offer = Self.visibleUndoOffer(undoOffer, zones: appState.savedZones, renamingID: renamingID) {
                undoControl(offer)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    // MARK: - Undo the last remove

    /// What the Undo control offers: the location the last remove took, the list as that remove left it, and
    /// the name of the undo action the remove registered ("Remove London").
    struct UndoOffer: Equatable {
        let zone: SavedTimeZone
        let listAfterRemove: [SavedTimeZone]
        let actionName: String
        /// Set when a click on Undo found something else on top of the undo stack and so undid nothing: the
        /// bar then says why, in place of the button (CB-22).
        var isRefused = false
    }

    /// What the bar says after a click on Undo that undid nothing, and what VoiceOver hears.
    static let refusedUndoMessage = "Can\u{2019}t undo: something was done after the remove. Use Edit > Undo."

    /// What a click on Undo leaves in the bar. When this remove is the next undo, the click undoes it and the
    /// offer is left as it is: the undo changes the list, so `visibleUndoOffer` ends it, and a redo brings it
    /// back. When something else is on top of the undo stack (a name's typing, say), the click undoes nothing
    /// and the offer stays, refused, so the bar says so instead of going blank (CB-22). Like the offer, the
    /// message ends at the next change to the list, so it needs no timer.
    static func offerAfterUndoClick(_ offer: UndoOffer, canUndo: Bool) -> UndoOffer {
        var after = offer
        if !canUndo { after.isRefused = true }
        return after
    }

    /// The offer once an undo has put locations back: no longer refused, so if a redo removes the location
    /// again, the bar offers Undo again rather than a message that no longer holds.
    static func offerAfterRestore(_ offer: UndoOffer?) -> UndoOffer? {
        guard var offer else { return nil }
        offer.isRefused = false
        return offer
    }

    /// The offer while it still stands: only while the list is as the remove left it (any other change to it,
    /// undo included, ends the offer) and no name is being edited (the name's typing is on the same undo stack).
    /// A rename that is cancelled changes nothing, so the offer shows again.
    /// Worked out at each redraw from what is on screen, so it needs no timer and no observer.
    static func visibleUndoOffer(_ offer: UndoOffer?, zones: [SavedTimeZone], renamingID: UUID?) -> UndoOffer? {
        guard let offer, renamingID == nil, zones == offer.listAfterRemove else { return nil }
        return offer
    }

    /// "Removed London" and a standard Undo button, at the trailing end of the bar the Remove button is in; or,
    /// after a click on Undo that undid nothing, why, in their place. Each appears at once, with no animation:
    /// it follows a click or the Delete key.
    @ViewBuilder
    private func undoControl(_ offer: UndoOffer) -> some View {
        // In the primary label colour: the secondary one is under 4.5:1 on the window background, and these
        // are the only words that say what was removed, or why nothing was put back.
        if offer.isRefused {
            // Wraps rather than truncates: at the narrowest window it takes two lines, within the bar's row.
            Text(Self.refusedUndoMessage)
                .font(.callout)
                .multilineTextAlignment(.trailing)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            HStack(spacing: 8) {
                Text("Removed \(offer.zone.label)")
                    .font(.callout)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .accessibilityHidden(true)   // the button's label names the place
                UndoButton(place: offer.zone.label) { undo(offer) }
            }
        }
    }

    /// The Undo button: a standard bordered push button, at least as large as the bar's 40 by 32 targets
    /// (CB-22), and 32 high, the bar's own row height, so the bar does not grow when the offer appears.
    struct UndoButton: View {
        let place: String
        let action: () -> Void

        /// The label height that makes the button 32 high. The bordered style pads its label by 4 points above
        /// and below on macOS 26 and by 1 on macOS 15, as `undoButtonSize` measured on each (on this repo's Mac
        /// and on the checks workflow's runner). Earlier versions are taken to draw as macOS 15 does.
        static var labelHeight: CGFloat {
            if #available(macOS 26, *) { return 24 }
            return 30
        }

        var body: some View {
            Button(action: action) {
                Text("Undo")
                    .frame(minWidth: 40, minHeight: Self.labelHeight)
            }
            .buttonStyle(.bordered)
            .fixedSize()
            .accessibilityLabel("Undo remove \(place)")
            .help("Put \(place) back (\u{2318}Z)")
        }
    }

    /// Undoes this remove on the window's undo manager, as Command-Z would when it is the last thing done; then
    /// the location is selected (through `zonesRestored`, as after Command-Z) and the list has the keyboard
    /// again. If something else is on top of the undo stack, the button undoes nothing it does not name: the
    /// bar and VoiceOver say so instead (`offerAfterUndoClick`), and the list still gets the keyboard back.
    private func undo(_ offer: UndoOffer) {
        let canUndo = undoManager.map { Self.canUndo(offer, with: $0) } ?? false
        undoOffer = Self.offerAfterUndoClick(offer, canUndo: canUndo)
        if canUndo {
            undoManager?.undo()
        } else {
            Self.announce(Self.refusedUndoMessage)
        }
        isListFocused = true
    }

    /// The location to select after an undo puts locations back (`AppState.zonesRestored`): the first of them
    /// in the order shown, so the next Delete takes what came back, not its neighbour. Nil if none is listed.
    static func selectionAfterRestore(_ restored: [UUID], in zones: [SavedTimeZone]) -> UUID? {
        zones.first { restored.contains($0.id) }?.id
    }

    /// True when the next undo is this offer's remove.
    static func canUndo(_ offer: UndoOffer, with undoManager: UndoManager) -> Bool {
        undoManager.canUndo && undoManager.undoActionName == offer.actionName
    }

    /// Tells VoiceOver what a remove, an Undo click or a copy from the notice did, without moving its focus.
    static func announce(_ announcement: String) {
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [
            .announcement: announcement,
            .priority: NSAccessibilityPriorityLevel.high.rawValue,
        ])
    }

    @ViewBuilder
    private var actionButtons: some View {
        let selected = selectedZone
        barButton("Set as Base", systemImage: "star", spoken: "Set the selected location as base",
                  help: "Make the selected location the base") {
            if let selected { appState.setBaseZone(selected) }
        }
        .disabled(!canSetBase(selected))

        barButton("Rename", systemImage: "pencil", spoken: "Rename the selected location",
                  help: "Rename the selected location (Return)") {
            if let selected { startRenaming(selected) }
        }
        .keyboardShortcut(.defaultAction)
        .disabled(!canEdit(selected))

        barButton("Move Up", systemImage: "arrow.up", spoken: "Move the selected location up",
                  help: "Move the selected location up (\u{2325}\u{2318}\u{2191})") {
            if let selected { move(selected.id, by: -1) }
        }
        .keyboardShortcut(.upArrow, modifiers: [.option, .command])
        .disabled(!canMove(selected, by: -1))

        barButton("Move Down", systemImage: "arrow.down", spoken: "Move the selected location down",
                  help: "Move the selected location down (\u{2325}\u{2318}\u{2193})") {
            if let selected { move(selected.id, by: 1) }
        }
        .keyboardShortcut(.downArrow, modifiers: [.option, .command])
        .disabled(!canMove(selected, by: 1))

        barButton("Remove", systemImage: "trash", spoken: "Remove the selected location",
                  help: "Remove the selected location (Delete)") {
            if let selected { remove(selected.id) }
        }
        .disabled(!canEdit(selected))
    }

    // MARK: - What the organisation's profile allows (the rule is AppState's, which refuses the rest too)

    /// One of the person's own locations: it can be renamed and removed. A managed one cannot.
    private func canEdit(_ zone: SavedTimeZone?) -> Bool {
        appState.canEdit(zone)
    }

    /// The base can move to `zone` unless it is already there or the profile sets the base.
    private func canSetBase(_ zone: SavedTimeZone?) -> Bool {
        guard let zone else { return false }
        return zone.id != appState.baseZone?.id && !appState.isBaseLocked
    }

    /// A person's own location can move one place, but not past either end or into the managed locations at the top.
    private func canMove(_ zone: SavedTimeZone?, by step: Int) -> Bool {
        guard let zone, let move = oneStep(zone.id, by: step) else { return false }
        return appState.canMove(from: move.source, to: move.destination)
    }

    private func startRenaming(_ zone: SavedTimeZone) {
        guard canEdit(zone) else { return }
        (renamingID, undoOffer) = Self.startRename(zone.id, undoOffer: undoOffer)
    }

    /// What starting a rename leaves: the name being edited, and the Undo offer as it was (CB-22). The offer
    /// needs no clearing here: it is hidden while a name is edited and ends if the rename changes the list
    /// (`visibleUndoOffer`), and the button undoes only its own remove, never the name's typing above it
    /// (`canUndo`). So a rename that is cancelled brings the offer back.
    static func startRename(_ id: UUID, undoOffer: UndoOffer?) -> (renamingID: UUID?, undoOffer: UndoOffer?) {
        (id, undoOffer)
    }

    /// An icon button for the bar. Its hit area is 40 by 32, larger than its 16-point symbol.
    private func barButton(_ title: String, systemImage: String, spoken: String, help: String,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
                .frame(width: 40, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(spoken)
        .help(help)
    }

    /// The same actions as the bar, for a right-click on a card.
    @ViewBuilder
    private func actions(for zone: SavedTimeZone) -> some View {
        Button("Set as Base") { appState.setBaseZone(zone) }
            .disabled(!canSetBase(zone))
        Button("Rename") { startRenaming(zone) }
            .disabled(!canEdit(zone))
        Button("Move Up") { move(zone.id, by: -1) }
            .disabled(!canMove(zone, by: -1))
        Button("Move Down") { move(zone.id, by: 1) }
            .disabled(!canMove(zone, by: 1))
        Divider()
        Button("Remove") { remove(zone.id) }
            .disabled(!canEdit(zone))
    }

    /// The card's VoiceOver actions: the same as the menu, leaving out the ones that cannot work.
    @ViewBuilder
    private func accessibilityActions(for zone: SavedTimeZone) -> some View {
        if canSetBase(zone) { Button("Set as base") { appState.setBaseZone(zone) } }
        if canEdit(zone) { Button("Rename") { startRenaming(zone) } }
        if canMove(zone, by: -1) { Button("Move up") { move(zone.id, by: -1) } }
        if canMove(zone, by: 1) { Button("Move down") { move(zone.id, by: 1) } }
        if canEdit(zone) { Button("Remove") { remove(zone.id) } }
    }

    // MARK: - Changes, all through AppState

    private var selectedZone: SavedTimeZone? {
        guard let selection else { return nil }
        return appState.savedZones.first { $0.id == selection }
    }

    private func rename(_ zone: SavedTimeZone, to name: String) {
        appState.updateLabel(zone, label: name.trimmingCharacters(in: .whitespaces))
        renamingID = nil
    }

    /// One place up (-1) or down (+1).
    private func move(_ id: UUID, by step: Int) {
        guard let move = oneStep(id, by: step) else { return }
        appState.moveZones(from: move.source, to: move.destination)
    }

    /// A move of one place, as SwiftUI's `onMove` gives it, or nil past either end. The destination is the
    /// index to insert before, so a move down is two on.
    private func oneStep(_ id: UUID, by step: Int) -> (source: IndexSet, destination: Int)? {
        let zones = appState.orderedZones
        guard let index = zones.firstIndex(where: { $0.id == id }) else { return nil }
        let target = index + step
        guard zones.indices.contains(target) else { return nil }
        return (IndexSet(integer: index), step < 0 ? target : target + 1)
    }

    /// Removes the location, registers its undo with the window, offers Undo in the bar and selects its
    /// neighbour, so the keyboard carries on from where it was.
    private func remove(_ id: UUID) {
        let zones = appState.orderedZones
        guard let index = zones.firstIndex(where: { $0.id == id }), canEdit(zones[index]) else { return }
        // Offered only when there is an undo manager to undo it with.
        let removed = appState.removeZones(at: IndexSet(integer: index), undoManager: undoManager)
        if let zone = removed.first?.zone, undoManager != nil {
            undoOffer = UndoOffer(zone: zone, listAfterRemove: appState.savedZones,
                                  actionName: AppState.removeActionName(for: removed))
            Self.announce("Removed \(zone.label). Command-Z to undo.")
        }
        let remaining = appState.orderedZones
        selection = remaining.isEmpty ? nil : remaining[min(index, remaining.count - 1)].id
        if renamingID == id { renamingID = nil }
    }
}
