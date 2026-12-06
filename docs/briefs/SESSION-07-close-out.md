# SESSION-07 — undo a removed location (CB-10) — Close-out

**Type:** outcome · **Date:** 2026-12-06 · **Brief:** [`BRIEF-session-07-undo-remove.md`](./BRIEF-session-07-undo-remove.md)

**Disposition:** **DONE**, with the gaps below. A removed location can come back with ⌘Z or the window's Undo control, and ⇧⌘Z removes it again. It is tested, checked live in a renamed copy of the app, and documented. The pull request (#10) is open and nothing is merged, so CB-10 is "resolved once PR #10 merges". PR #9 merged at `1f3ce27`, so session 06's node is now Current and CB-11, CB-13, CB-14, CB-16, CB-17, CB-18 and CB-19 are merged.

**PR:** #10 — "feat(window): undo a removed location"
**Effort:** not measured. This worker cannot see token totals or active time (it has no `/cost` or status line). The session's commits run from `49b9696` (21:34) to this close-out on 6 December 2026.

## What was built — the arc
- **`AppState.removeZones(at:undoManager:)`** registers an undo with the undo manager it is given, named "Remove <name>" ("Remove 2 Locations" for more than one), and returns what it removed as `RemovedLocation`s (the zone, its place in the list and its place in the saved array). With no undo manager it behaves as before.
- **`AppState.restoreZones(_:undoManager:)`** puts each location back, keeping its name, coordinates, country and base flag, at its list position and its saved-array position, then saves. It registers the redo, which removes the same locations again. It brings back only the person's own locations (`canEdit`) and skips any already in the list, by id or by `isSaved(identifier:label:)` (which uses `SavedTimeZone.isSamePlace`). Managed locations stay first.
- **The window** (`WorldClockWindowView`) passes its `@Environment(\.undoManager)` to remove. After a remove it shows "Removed <name>" and a bordered **Undo** button at the right of the action bar. The button's accessibility label is "Undo remove <name>" and its tooltip is "Put <name> back (⌘Z)". VoiceOver also announces "Removed <name>. Command-Z to undo." The control shows only while the list matches the list right after that remove (`visibleUndoOffer`), so the next change to the list hides it. Starting a rename also hides it, and so does closing the window, which frees the window and its undo manager. There is no timer. The button undoes only when the top of the undo stack is its own remove (`canUndo`). It then selects the location that came back and returns keyboard focus to the list.
- **Tests:** a new suite, "Undo on Remove" (14 tests, fixed places, an `UndoManager` with `groupsByEvent` off). It covers remove then undo (list, order, base, saved data), remove/undo/redo, removing the base, removing the base then choosing another, removing then adding the same place again, a managed location (no undo), managed-first order after undo, undo after a reorder, nothing about undo being saved, removing two, a partial restore, when the control shows, and the button undoing only its own remove. `TestSupport.savedZones(in:)` reads the saved list for this suite and for `AppStateTests`. There is also one new snapshot test, `window-undo`.
- **Docs:** README's window section and the PRD's F3 remove bullet both say "Removed a location by mistake? Press ⌘Z or click Undo." The new screenshots are `docs/screenshots/window-undo-light.png` and `-dark.png`.

## Decisions & assumptions
- **⌘Z already reaches the window.** In the built app, SwiftUI gives the accessory app a hidden main menu (Chronobar, Edit, View, Window, Help), and its Edit menu has Undo and Redo. ⌘Z and ⇧⌘Z worked in the live copy with no code change, so none was made.
- **A removed base, before and after.** Before this change, removing the base left no location marked as base. `baseZone` then fell back to the first saved location. Undo now restores the base flag only if no location is marked base at the moment of undo. If the person chose another base in between, the location comes back without the flag. Either way there is never more than one base.
- **Undo goes through the window's own undo manager**, so it is in memory only and gone after the window closes or the app quits. The removal is saved at once, as before.
- **One undo stack.** As in any Mac window, a name's typing shares the stack: while a name is being edited, ⌘Z undoes the typing first and then the last remove. The window's header comment says so.
- **Colour:** "Removed <name>" uses the primary label colour, because the secondary colour measured under 4.5:1 against the bar.
- **A bordered push button of the normal size (22 points high)**, not a 40-point target. This is the native macOS control; super-designer's 40px pointer guidance is noted and set aside for HIG consistency.

## Review pass (same session)
- **super-designer, Build then Ship gate**: the tables are in the pull request. Ship gate fixed contrast (secondary to primary) and added the VoiceOver announcement and the return of focus to the list. It checked truncation at the 460-point minimum with a long name, and dark mode. There is no animation and no timer.
- **Reuse review (zeroe-agentic):** first BLOCKED with 1 finding: a copied saved-list reader in the new tests. Fixed with `TestSupport.savedZones(in:)`, then PASS. One note was kept: `restoreZones` numbers `sortOrder` itself instead of calling `reindexZones`, because it already knows every position and sets them in one pass.
- **build-check:** "No checks declared; /build-check ran nothing" (the repo declares no gstack check). `scripts/test.sh` is the check, below.
- **Security review (zeroe-agentic checklist):** PASS, 0 blocking, 3 notes. No secrets, no new input path, nothing logged, no dependency.
- **gstack `/review`:** no blocking findings. The specialists found 4 issues, red-team 3 and the adversarial pass 8, all informational. Fixed: the Undo button now undoes only its own remove (it could have undone whatever was on top of the stack); focus returns to the list after Undo; the VoiceOver announcement; a tautological test assertion; tests for more than one location. Left open (see gaps and the PR): a stale redo name after a rename; an undo that does nothing gives no message; and after removing the last location and adding a place, undo makes the restored one the base again, because adding never marks a base. Codex passes were skipped (`CODEX_MODE` disabled).
- **`/qa`:** not run. gstack's `/qa` tests web pages and cannot drive a native macOS app, so the QA evidence is the tests, the screenshots and the live check below.

## Evidence
- `scripts/test.sh`: before, 188 tests in 17 suites passed (181 run, 7 skipped). After, **203 tests in 18 suites passed (195 run, 8 skipped, 0 failed)**. The new skipped test is the `window-undo` render, which runs under `scripts/snapshots.sh`.
- `scripts/build-app.sh`: 2.0.0. `codesign --verify --deep --strict dist/Chronobar.app` OK. Entitlements: `{"com.apple.security.app-sandbox":true}` only.
- `scripts/measure.sh` on the final build (load about 5–7): 0.03% CPU by `ps`, 0.1% by `top`, **0.117% from CPU time**, 14.4 MB peak footprint, 0 idle wake-ups in 120 s. Earlier back-to-back runs: `main` at `1f3ce27` 0.117% from CPU time and 14.3 MB; this branch 0.108% and 14.2 MB, with 0 wake-ups for both. The CPU-time figure sits just over the 0.1% target for `main` too, on a busy Mac, so this change adds no idle cost. It adds no timer.
- **Live check** in a renamed copy (`com.chronobar.app.undo-check`, ad-hoc signed, in a temporary folder, launched with `open -n`; only its own PID was quit). Tokyo and Sydney were added and Tokyo removed. "Undo remove Tokyo" appeared. ⌘Z put Tokyo back in its place, and ⇧⌘Z removed it again. The Undo button put it back, selected it and saved it with its country (Japan) and coordinates. After the review fixes: Undo selected Tokyo and ↓ moved to Sydney, so the list kept the keyboard. A remove then ⌘Z brought Tokyo back and hid the control. Starting a rename hid the control, and ⌘Z still brought Tokyo back.
- The person's preferences file (`com.chronobar.app`'s container) had SHA-256 `e1a1d58c…036352` before the first launch and after the last, `scripts/measure.sh` included. Its contents were never printed. The person's own Chronobar (from `~/Documents/Code/chronobar/dist`) was left running.
- `git diff origin/main -- Chronobar/Vendor/Adhan`: empty.

## Known gaps / still open
- **⌘Z does not select the location it brings back**; the Undo button does.
- **Renaming a location after undoing its remove** leaves the redo item with the old name ("Redo Remove <old name>") until the next remove. This is cosmetic; the redo still removes the right location.
- **An undo that finds the same place already back** leaves the list as it is and gives no message.
- **An Xcode build was not checked** (Command Line Tools only).
- **Left for the coordinator:** the test copy's container `~/Library/Containers/com.chronobar.app.undo-check` and the scratch folders, since this worker deletes nothing.
- CB-9 gains the Undo walk. CB-20 is still open.

## What's next
The coordinator reviews and merges this pull request. CB-20 (an unreadable save is overwritten at launch) comes next, at the coordinator's call.
