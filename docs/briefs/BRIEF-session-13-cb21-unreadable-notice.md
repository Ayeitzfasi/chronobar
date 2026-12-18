# BRIEF — Session 13: a notice when the saved list could not be read (CB-21)

**Type:** intent · **Date:** 2026-12-07 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec "Chronobar session 13: a notice when the saved list could not be read (CB-21)", with the coordinator's answer to one question asked at the start (below). This brief restates them. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it. Ledger's usage guard (`npx -y ccusage`) is skipped in the loop because it downloads a package.

## Goal
Close CB-21. Session 08 (CB-20) keeps a save that could not be read under `chronobar.savedZones.unreadable` (the first) and `chronobar.savedZones.unreadable.latest` (the latest different one). It then shows the default places and says nothing on screen. Add a short notice in the Chronobar window, above the list, that says so and offers the kept data.

## Decisions (the coordinator's, decision 32; Fasi can change them)
- The notice sits inside the Chronobar window, above the list. It is not a modal alert, not a notification, and not in the menu bar panel.
- In plain words it says that the saved places could not be read, that Chronobar started with the default places, and that the old data is kept and was not changed. When both copies exist, it says there are two.
- **Copy to Clipboard, not Save a Copy (asked at the start of this session).** The spec's "Save a Copy…" needs the system save panel. A sandboxed app can only show that panel with the `com.apple.security.files.user-selected.read-write` entitlement. The checks workflow allows the App Sandbox alone, and `docs/privacy.md` promises no file access. The coordinator chose to keep the sandbox and that promise. "Copy to Clipboard" puts the kept data on the pasteboard as text: the stored bytes as they are when they are valid UTF-8, otherwise base64, under a one-line label that says which. When both copies exist, both go in one paste, labelled "first copy" and "latest copy". The notice says the copied text is for recovery help and cannot be loaded back as places. There is no Restore button.
- "Dismiss" hides the notice until a new, different unreadable save is kept. It never deletes a kept copy.
- Nothing in this session deletes or changes a kept copy.
- The entitlements, the workflow, `docs/privacy.md` and the Xcode project are not touched.

## Scope
- The notice in `WorldClockWindowView`, with its wording, both buttons and VoiceOver labels.
- Reading the kept copies back (`PersistenceService`), the notice's model, the text for the clipboard, and remembering a dismissal under its own key.
- Tests that fail before and pass after: the notice shows when a kept copy exists and not otherwise; it counts one or two copies; Dismiss hides it until a different unreadable save appears; the clipboard text keeps UTF-8 bytes unchanged, round-trips base64, and labels both copies; no path deletes or changes a kept copy.
- Screenshots, light and dark, of the window with the notice for one copy and for two copies (`scripts/snapshots.sh`).
- A new open item (CB-25, severity low, trigger "at the coordinator's call"): the Undo button's 32-point height is set per macOS version, so a build made with an SDK older than 26 and run on macOS 26 would draw it 26 high.
- Four checks added to CB-9's walk: ⌘Z selects the place it brings back; VoiceOver reads the message for a refused Undo; the Undo button looks right on macOS 13 and 14; the CB-21 notice appears after a launch with an unreadable save, and Copy to Clipboard and Dismiss work.
- Ledger: this brief, the close-out, the scoreboard and the open items.

## Constraints
- Files: the Swift files under `Chronobar/` and `Tests/` that CB-21 needs, `docs/screenshots/`, `CHRONOBAR_OPEN_ITEMS.md`, `docs/CHRONOBAR_BUILD_STATUS.md` and this session's Ledger files. Nothing else.
- No subagents. No live drive of the app (the guard refuses it); live checks go to CB-9.
- Stop at the open pull request. The coordinator merges.

## Done criteria
- `scripts/test.sh` passes. Every test that passed on `main` (218 tests in 18 suites, 209 run, 9 skipped) still passes, and the counts before and after are given.
- `scripts/snapshots.sh` writes the four new screenshots. No other screenshot changes.
- super-designer Build, then Ship gate; zeroe-agentic reuse-review, security-review and qa-review on the diff.
- The checks workflow passes on the pull request.
- The pull request "feat(window): say when the saved places could not be read (CB-21)" is open, and the close-out and scoreboard name it.
