import SwiftUI

/// The Chronobar window: every saved location as a card, with the controls to add, rename, reorder,
/// remove and choose the base. It changes the saved locations only through AppState, so the menu bar
/// panel shows each change at once and each one is saved.
///
/// Keyboard: Tab moves between the controls; in the list the arrow keys move the selection, Return
/// renames it and Delete removes it (not while a name is being edited, when Delete edits the text); Option-Command with the up or down arrow moves it; Command-N adds.
struct WorldClockWindowView: View {
    @EnvironmentObject var appState: AppState

    @State private var selection: UUID?
    @State private var renamingID: UUID?
    @State private var isAdding = false

    /// `selection` is for screenshots and tests; the window opens with nothing selected.
    init(selection: UUID? = nil) {
        _selection = State(initialValue: selection)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            // The times move on at each whole minute (and only while this window is on screen), on the same
            // minute timeline as the panel, and stop while a time is picked.
            TimelineView(appState.timelineSchedule) { _ in
                locations
            }
            Divider()
            actionBar
        }
        .frame(minWidth: 460, minHeight: 420)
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
            .accessibilityLabel("Locations")
            .onDeleteCommand {
                if let id = Self.locationToRemove(selection: selection, renamingID: renamingID) { remove(id) }
            }
        }
    }

    /// The location the Delete key removes: the selected one, and none while a name is being edited.
    /// Delete and Backspace then belong to the text, because removing a location cannot be undone yet (CB-10).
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
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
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
        if canEdit(zone) { renamingID = zone.id }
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

    /// Removes the location and selects its neighbour, so the keyboard carries on from where it was.
    private func remove(_ id: UUID) {
        let zones = appState.orderedZones
        guard let index = zones.firstIndex(where: { $0.id == id }), canEdit(zones[index]) else { return }
        appState.removeZones(at: IndexSet(integer: index))
        let remaining = appState.orderedZones
        selection = remaining.isEmpty ? nil : remaining[min(index, remaining.count - 1)].id
        if renamingID == id { renamingID = nil }
    }
}
