# Chronobar — Bugs Log

> A running log of defects found, reported, and fixed. Distinct from the Variance Log:
> the Variance Log (`V-#` / `VAR-#`) is "the plan or system surprised us" at a design or
> doc level; this is "a defect was found and fixed." Stable IDs `BUG-#`, never recycled.
> Reconciled on `close` — new bugs added under **Open**, fixed bugs moved to **Fixed**
> keeping their ID + a one-line resolution.

**Last updated:** 6 December 2026 (session 08).

---

## Open

None.

---

## Fixed (carried for the trail)

### BUG-6 — An unreadable saved-locations value is overwritten by the default places at launch — FIXED (session 08, once PR #PRNUM merges; tracked as CB-20)
Found in session 06: if `chronobar.savedZones` could not be decoded, `AppState` started from the default places and saved them at once, over the person's unreadable data. Fixed in session 08: the unreadable value is copied to `chronobar.savedZones.unreadable` (or, if a different one is kept there already, to `.unreadable.latest`) before anything is saved, and a launch after a failed read saves nothing. A value that is not data at all is treated the same way, where it used to count as nothing saved. Tests: `unreadableSaveIsKeptAtLaunch` (which replaces `unreadableSaveIsOverwrittenAtLaunch`) and the other CB-20 tests in `AppStateTests`.

BUG-1 to BUG-3 were fixed before the Ledger existed, so they carry no session number. They are taken from the commit messages on `main`, not re-tested. BUG-4 and BUG-5 were found in session 01 while building the Chronobar window; they are fixed on the task 3 branch and count as fixed on `main` once PR #4 merges.

### BUG-5 — The old settings trash button could remove the wrong zone after a reorder — FIXED (session 01, once PR #4 merges)
The removed `ManageTimeZonesView` passed a row's index in the sorted list straight to `removeZones(at:)`, which counted positions in the stored array. After a reorder the two orders differ, so it could remove a different zone. Found by reading the code; not reproduced on the old build. `AppState.removeZones` itself was right (it counts positions in `sortOrder` order, and an existing test, "removing is by position in the sorted list, not in the stored array", pins that); the fault was the caller. The screen is gone, and the new window looks the position up in `AppState.orderedZones` (the same order) before calling `removeZones` or `moveZones`.

### BUG-4 — Opening settings again while it was minimised made a second window and leaked a close observer — FIXED (session 01, once PR #4 merges)
`openSettings` built a new window whenever the stored one was not visible, and added a new close observer without removing the earlier one. Asking again while the window was minimised left two windows and a stale observer. Found by reading `openSettings` while adding the second window. Both windows now use `SingleWindow`: one window at most, reused when hidden or minimised, the stored observer removed before a new one is added, the window released on close. Covered by unit tests with a never-shown window and by the gated real-window tests (`MEMORY_PROBE=1`).

### BUG-1 — A failed `swift build` could still produce a packaged app — FIXED (before the Ledger, 6 December 2026)
`scripts/build-app.sh` carried on after a failed build, because `set -e` does not apply inside command substitution, so an older binary could be packaged. Fixed in `5458187` (PR #1).

### BUG-2 — The menu bar panel's memory grew on every redraw — FIXED (before the Ledger, 6 December 2026)
Each conversion made a new UUID per row, so every redraw rebuilt every row; over 1,250 redraws the footprint grew by about 14 MB. Fixed by giving each row the zone's id, in `24f467f` (PR #2).

### BUG-3 — `scripts/measure.sh` could signal an unrelated process — FIXED (before the Ledger, 6 December 2026)
If the app quit on its own and the system reused its pid, the cleanup trap could have signalled an unrelated process. It now signals only a pid whose command is still the binary it launched. Fixed in `1127b01` (PR #2).
