# BRIEF — Session 08: keep saved locations that could not be read (CB-20)

**Type:** intent · **Date:** 2026-12-06 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec "Chronobar CB-20: never overwrite saved locations that could not be read", scheduled on 6 December 2026 under Zeroe decision 32. This brief restates it. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it. Ledger's usage guard (`npx -y ccusage`) is skipped in the loop because it downloads a package. The session also marks session 07's node Current, since PR #10 merged at `407523c`.

## Goal
A person's saved locations are never lost because one launch could not read them (BUG-6, CB-20).

## Scope
- `PersistenceService.loadZones` tells "nothing saved" apart from "could not read", in its return value; callers that only want the list keep working.
- On a failed read, the raw bytes are copied to `chronobar.savedZones.unreadable` before anything else is saved. The same bytes there already: left alone. Different bytes there: the existing copy is kept, not overwritten. The copy is logged in one line with no data in it.
- After a failed read, `AppState` shows the default places and does not save them at launch; they are saved only when the person changes the list (add, remove, rename, reorder, base).
- `PersistenceService.log` becomes private, so a later caller cannot write a place name or coordinates to the unified log in public.
- Records: BUG-6 fixed and CB-20 resolved in the close-out; a new open item CB-21 (a notice in the window when the saved list could not be read; trigger at the coordinator's call; not built); one line in `docs/privacy.md` about the new key.
- No new screen (decision 32; Fasi can change it).

## Constraints
- Touch only the files the spec lists: `PersistenceService.swift`, `AppState.swift`, any other Swift under `Chronobar/` that must follow the new load result (never `Chronobar/Vendor/Adhan/`), `Tests/`, the one line in `docs/privacy.md`, Ledger files, `docs/bugs/bugs_log.md`, `CHRONOBAR_OPEN_ITEMS.md`.
- The failed-read path is tested only in unit tests, on their own in-memory store. Never write a damaged value into the person's settings; the person's settings file is unchanged (checked by hash), and its contents are never printed.
- Write files with the Write and Edit tools; delete nothing; no installs; never quit a process I did not start; nothing into `/Applications`.
- Stop at the open pull request. Never merge, release, tag or deploy.

**Amended** (2026-12-06, the coordinator's decision during the session): a later unreadable save that differs from the first copy is kept under `chronobar.savedZones.unreadable.latest`, at most two copies in all; see the close-out.

## Done criteria
- `scripts/test.sh`: before 203 tests in 18 suites (8 skipped); after given, every test that passed still passes. New tests with fixed dates: unreadable save at launch (defaults shown, nothing saved under `chronobar.savedZones`, the copy holds the original bytes; replaces `unreadableSaveIsOverwrittenAtLaunch`); then an add saves the new list and the copy stays; a second failed launch with different bytes keeps the first copy; a new install writes no copy; a good save writes no copy; the failed-read log line holds no name or coordinates.
- `scripts/build-app.sh`, `codesign --verify --deep --strict`, entitlements only the sandbox; `swift build` with 0 warnings; `scripts/measure.sh` within task 2's targets; `git diff origin/main -- Chronobar/Vendor/Adhan` empty.
- Reuse review, build-check, review with the security checklist, `/ledger close`, then the pull request "fix(persistence): keep saved locations that could not be read".
