# SESSION-08 — keep saved locations that could not be read (CB-20) — Close-out

**Type:** outcome · **Date:** 2026-12-06 · **Brief:** [`BRIEF-session-08-keep-unreadable-save.md`](./BRIEF-session-08-keep-unreadable-save.md)

**Disposition:** **DONE**, with the gaps below. A launch that cannot read the saved locations now keeps them under their own key, shows the default places, and saves nothing until the person changes the list. It is tested with fixed dates and documented. The pull request (#PRNUM) is open and nothing is merged, so CB-20 is "resolved once PR #PRNUM merges" and BUG-6 is "fixed once PR #PRNUM merges". PR #10 merged at `407523c`, so session 07's node is now Current and CB-10 is merged.

**PR:** #PRNUM — "fix(persistence): keep saved locations that could not be read"
**Effort:** not measured. This worker cannot see token totals or active time (it has no `/cost` or status line). The session's commits run from `bfdd087` (22:29) to this close-out on 6 December 2026.

## What was built — the arc
- **`ZonesLoad`** (`PersistenceService.swift`): `loadZones()` returns `.saved(zones)`, `.nothingSaved` or `.unreadable` instead of an empty list for both. Its `zones` property gives the list, or none, for callers that only want the list (five test callers use it).
- **Unreadable means** data that does not decode, or a value that is not data at all (a string or number written by hand, say). The second used to count as "nothing saved" and was overwritten; the adversarial review found it.
- **The copy.** Before `loadZones` returns `.unreadable`, `keepUnreadable` copies the value as it was. The first goes to `chronobar.savedZones.unreadable`, which is never overwritten, whatever its type. A later, different one goes to `chronobar.savedZones.unreadable.latest`, replacing an earlier one there. A value equal to either copy is not copied again. So at most two copies are ever kept. Each copy is logged in one fixed line with no data in it.
- **No save at launch.** `AppState.init` does not save after an unreadable load, with or without an organisation's profile. The defaults are saved only when the person changes the list (add, remove, rename, reorder, base), and by then the copy exists.
- **Logging.** `PersistenceService.log` is private. `reportFailure` defaults to it through an optional parameter, so tests still inject their own. Only this file's fixed messages reach the unified log in public.
- **Tests** (`AppStateTests`, fixed dates, in-memory stores): an unreadable save at launch (replaces `unreadableSaveIsOverwrittenAtLaunch`); then an add saves the new list and the copy stays; A then B (both kept); A then B then C (A and C kept); a repeat of A, and of B, copies nothing; a value that is not data; a first copy of another type kept; a new install and a good save write no copy; a profile with an unreadable save is not saved over; the log lines hold no name or coordinates and are one line each.
- **Docs:** `docs/privacy.md` names both keys and says at most two copies are kept. The session 07 brief and close-out no longer name an Orca task id, a path on this Mac or a hash of the person's settings file (the repo is public).

## Decisions & assumptions
- **Decided by the coordinator in session 08 (logged): keep at most two copies.** The spec said to keep the first copy and not overwrite it. The adversarial review found that a later, different unreadable save was then never copied, and the person's next change overwrote it, though it was probably their newer list. Options asked: (1) keep the spec and log the gap; (2) keep each distinct unreadable save; (3) refuse to save the list for the rest of that launch. The coordinator chose option 2, bounded: the first copy stays in `chronobar.savedZones.unreadable`, the latest different one goes to `chronobar.savedZones.unreadable.latest`, never more than these two keys. Reason: losing the person's newer list silently is the worse outcome, but the copies must not grow without end.
- **Decided by the coordinator (decision 32): no new screen.** The notice is CB-21, which now says it should offer both copies when both exist.
- **`log` is private** (the first of the spec's two options), with `failureMessage` still logged in public: its text is the error's type and Foundation's fixed description.
- **The failed-read path was tested only in unit tests**, on in-memory stores. Nothing damaged was written to any real settings. The built app ran only for `scripts/measure.sh`, on the person's own readable save, which this change never rewrites at launch.
- `git diff origin/main -- Chronobar/Vendor/Adhan`: empty.
- Ledger's usage guard (`npx -y ccusage`) was skipped in the loop, because it downloads a package.

## Review
- Reuse self-check: PASS, two notes (test setup repeats, kept for readability).
- Security self-check (zeroe-agentic checklist): PASS, three notes.
- gstack `/build-check`: the repo declares no checks, so it ran nothing; `scripts/test.sh` and `swift build` stand in.
- gstack `/review`: testing, maintainability, security, performance, design and simplification specialists, an adversarial pass and a red-team pass. Codex passes skipped (`codex_reviews` disabled). Fixed: the test read reports by index before checking the count; a non-data value counted as nothing saved; a first copy of another type would be replaced; the second, different unreadable save was lost (coordinator's decision above). Kept: the small `UnreadableCopy` enum (advisory, it names the outcomes the logs report).
- gstack `/qa` cannot drive a native macOS app; the evidence below stands in.

## Evidence
- `scripts/test.sh`: before 203 tests in 18 suites (195 run, 8 skipped); after 212 tests in 18 suites, all passed (204 run, 8 skipped). Every test that passed before still passes; `unreadableSaveIsOverwrittenAtLaunch` was replaced, as the spec asked.
- `swift build`: 0 warnings. `scripts/build-app.sh`: 2.0.0 built and zipped; `codesign --verify --deep --strict dist/Chronobar.app` OK; entitlements: `com.apple.security.app-sandbox` only.
- `scripts/measure.sh` on the final build: 14.4 MB peak footprint, 0 idle wake-ups in 120 s, CPU 0.03% (ps), 0.1% (top), and 0.125% from CPU time, just over the 0.1% target, as `main` was on this busy Mac (0.117% in session 07). An earlier run on this branch gave 0.117% and 14.1 MB. The change adds nothing to the idle path: no timer, and it runs only at launch.
- The person's settings file was unchanged (checked by hash). Its contents were never printed. The person's own Chronobar was left running.

## Known gaps / still open
- **Nothing reads the copies** and nothing on screen says they exist (CB-21).
- **An unreadable preferences file** (the system gives back nothing) still looks like "nothing saved"; no copy is possible there.
- **A change that changes nothing** (the base set again, the same name, a move to the same place) still counts as a change and saves the defaults over the unreadable original. The copy exists by then.
- **An older build** of Chronobar launched on the same Mac still saves the defaults over an unreadable save.
- **The copy write is not read back**; `DataStore` cannot report a failed write.
- **A configuration profile that forces `chronobar.savedZones` itself** (not one of the five managed keys) would shadow the person's list and be copied instead of it. Profiles are not meant to set that key; red-team rated it 3 of 10.
- **An Xcode build was not checked** (Command Line Tools only).
- CB-9 still carries the real-app walks; CB-22 carries PR #10's review notes.

## What's next
The coordinator reviews and merges this pull request. CB-21 (the notice) and CB-22 (PR #10's notes) wait for the coordinator's call.
