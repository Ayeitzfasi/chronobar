# BRIEF — Session 07: undo a removed location (CB-10)

**Type:** intent · **Date:** 2026-12-06 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec "Chronobar CB-10: Undo on Remove" (task `task_c2ece1aeab37`), scheduled on 6 December 2026 under Zeroe decision 32. This brief restates it. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it. Ledger's usage guard (`npx -y ccusage`) is skipped in the loop because it downloads a package. The session also marks session 06's node Current, since PR #9 merged at `1f3ce27`.

## Goal
A person who removes a location in the Chronobar window by mistake can get it back, with ⌘Z or a visible Undo control.

## Scope
- Removing a location registers an undo action with the window's undo manager, named "Undo Remove <name>". Undo puts back the same location (name, coordinates, country, base) at the same position and saves it; redo (⇧⌘Z) removes it again.
- Check whether ⌘Z reaches the window in the built app (a menu bar app may have no Edit menu); if not, the smallest change that makes it work, and say what was found.
- A small "Undo" control in the window, native style, after a remove, until the next change to the list or the window closes, with the accessibility label "Undo remove <name>". super-designer Build, then Ship gate.
- Rules kept: managed locations cannot be removed, so no undo; if the same place (`SavedTimeZone.isSamePlace(as:)`) was added again, undo leaves the list alone; a removed base comes back as the base only if no other base was chosen since (consistent with what a removed base did before); undo does not survive quitting.
- README's window section gets one line; the PRD's F3 remove bullet says the same.
- One screenshot of the window with the Undo control, from `scripts/snapshots.sh`.

## Constraints
- Touch only the files the spec lists: Swift under `Chronobar/` (never `Chronobar/Vendor/Adhan/`), `project.pbxproj` only for a new file's lines, `Tests/`, `docs/screenshots/`, the PRD's F3 remove bullet, README's one line, Ledger files, `CHRONOBAR_OPEN_ITEMS.md`.
- Anything that changes the list in the built app runs in a renamed copy (`com.chronobar.app.undo-check`) in a temporary folder; the person's preferences file has the same SHA-256 before the first launch and after the last.
- No timer for the Undo control. Leave CB-20 and the other open items alone.
- Write files with the Write and Edit tools; delete nothing; no installs; never quit a process I did not start; nothing into `/Applications`.
- Stop at the open pull request. Never merge, release, tag or deploy.

## Done criteria
- `scripts/test.sh`: before 188 tests in 17 suites (181 run, 7 skipped); after given, every test that passed still passes. New tests with fixed dates: remove then undo (list, order, base, saved); remove, undo, redo; remove the base, undo; remove, add the same place, undo; a managed location registers no undo.
- `scripts/build-app.sh`, `codesign --verify --deep --strict`, entitlements only the sandbox; `scripts/measure.sh` within task 2's targets, and the "Last verify" line corrected with it; `git diff origin/main -- Chronobar/Vendor/Adhan` empty.
- Live check in the renamed copy: ⌘Z and the Undo control each bring a removed location back.
- Reuse review, build-check, review with the security checklist, `/ledger close`, then the pull request "feat(window): undo a removed location".
