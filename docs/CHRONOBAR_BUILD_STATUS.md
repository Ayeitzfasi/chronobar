# Chronobar — Build Status Map

**Last updated:** 7 December 2026 (session 11 — the checklist test (CB-8): gstack's `/review` and `/qa` do not follow Zeroe's checklists on their own; its pull request is open, nothing from it is merged. PR #13 is now merged, so session 10's release steps are Current)
**Purpose:** the *scoreboard*. One page that answers "where are we" without
re-deriving it from commits and briefs. Every capability pinned to an honest status,
the session that touched it, and what's next.

**How this differs from the other tracking files:**
- `CHRONOBAR-OVERVIEW.md` = the **frame** (what we're building and why).
- `CHRONOBAR_OPEN_ITEMS.md` = the **work queue** (what's open/next, with triggers).
- `CHRONOBAR_VARIANCE_LOG.md` = **what diverged** (shipped gotchas + doc concerns).
- **This file = the scoreboard** (what's *proven*, what's *built*, what's *planned*).

---

## Status legend

| Status | Meaning |
|---|---|
| **Live** | Released and verified against the real target. For Chronobar: a published GitHub release that a person has installed from. |
| **Current** | Built and in the repo — not yet proven against the real target. For Chronobar: merged to `main`, not yet in a published release. |
| **Planned** | On the roadmap, designed or partially designed, not built |
| **Superseded** | Replaced by another node; kept briefly for the trail, points to its replacement |

A pull request that is open is not `Current`. A close-out marks a node `Current` only as "Current once PR #n merges", because the close comes before the merge.

---

## One-line summary

Chronobar 1.0 is Live (the v1.0.0 release, published 14 April 2026 with `Chronobar.dmg`). All six Chronobar 2.0 tasks are merged to `main` and Current (command-line build, tests and screenshots; light on resources; the world clock window; the daylight-saving view; the prayer times layer; ready for companies); nothing from 2.0 is in a release yet. Prayer method by country (CB-15) is merged (PR #8) and Current, and so is session 06's clean-up of the small review items (CB-11, CB-13, CB-14, CB-16 to CB-19 and the PR #8 notes; PR #9), and so is session 07's Undo on Remove (CB-10; PR #10), and so is session 08's fix that keeps saved locations that could not be read (CB-20; PR #11). Session 09's rules files (`CLAUDE.md`, `hooks/pre-push`, the pull request template and a checks workflow; CB-7) are merged (PR #12) and Current, and `prod` exists since 7 December 2026, created by Fasi on GitHub at `9fb9bf3`. Session 10's change to the release steps (a pull request from `main` into `prod`, VAR-5) is merged (PR #13) and Current. Session 11's checklist test (CB-8) found that gstack's `/review` and `/qa` do not follow Zeroe's checklists on their own; its record's pull request is open. 2.0.0 is not released; that is Fasi's step, by `docs/release-checklist.md`.

---

## Node-by-node status

### Chronobar 1.0 (released)
| Node | Status | Session | Notes |
|---|---|---|---|
| Chronobar 1.0: menu bar panel, time scrubber, inline time editing, day badges, zone management, launch at login, saved zones | **Live** | — | The v1.0.0 GitHub release, published 14 April 2026 with `Chronobar.dmg`; checked on the releases page on 6 December 2026. Built before the Ledger, so no session. |

### Chronobar 2.0, merged to `main` (not released)
| Node | Status | Session | Notes |
|---|---|---|---|
| F1. Command-line build, tests and screenshots (`scripts/test.sh`, `scripts/build-app.sh`, `scripts/snapshots.sh`), plus baseline tests for F7 | **Current** | — | Task 1, PR #1, merge commit `bdb4beb`. `scripts/test.sh`: 55 tests in 9 suites pass on 6 December 2026. Not in a release. |
| F2. Light on resources (`scripts/measure.sh`, minute-boundary refresh, no polling timer) | **Current** | — | Task 2, PR #2, merge commit `c914bd5`. README quotes about 0.1% CPU and 14 MB idle, measured by `scripts/measure.sh` on 6 December 2026; not re-measured when this scoreboard was seeded. Not in a release (see VAR-2). |
| F7. Nothing that works today breaks (1.0 saves load unchanged) | **Current** | — | Baseline test in `Version1CompatibilityTests.swift` passes. Re-checked on the task 3 branch (session 01), the task 4 branch (session 02), the task 5 branch (session 03) and the task 6 branch (session 04): the 1.0 fixture still loads and is not rewritten, and the saved zone keys are unchanged (task 5 adds three keys for its settings; task 6 saves three flags on a location only when a profile sets them, so a person's own locations keep 1.0's keys). |
| F3. World clock window: 195 cities with country and coordinates, one "Chronobar" window (add, remove, rename, reorder, set base), "Open Chronobar" in the panel, accessibility labels, window snapshots | **Current** | 01 | Task 3, PR #4, merge commit `7ef5030`. 85 tests in 11 suites passed on the task 3 branch. Not driven live by keyboard in the real app (CB-9). Not in a release. |
| F4. Daylight-saving view: a service for changes and shifting gaps (no UI), "DST on until / DST starts / No daylight saving" on each card, a "Coming changes" section for the next 12 months, a 7-day marker in the panel, Delete guarded while renaming | **Current** | 02 | Task 4, PR #5, merge commit `2e29ab2` (marked Current in session 03, from git). 116 tests in 13 suites passed on the task 4 branch. Not driven live in the real window (CB-9). Not in a release. |
| F5. Prayer times layer: Adhan vendored at `2afede7` (MIT), "Show prayer times" off by default, twelve methods (Automatic (by country) the default since CB-15, PR #8; Muslim World League before it), Standard or Hanafi Asr, Adhan's recommended high-latitude rule; today's six times, the next marked and the time left on each window card, the next prayer in each panel row, "Add a city to see prayer times" for a bare zone | **Current** | 03 | Task 5, PR #6, merge commit `a650dfd` (marked Current in session 04, from git). 133 tests in 14 suites passed on the task 5 branch; three Adhan reference cases match every day to the minute. Idle, layer off and on: 0.058% CPU from CPU time, about 14 MB, 0 wake-ups. From task 6 (PR #7, merged) only the five prayers count as the next prayer (OQ-3). Not seen in the running app (CB-9). Not in a release. |
| F6. Ready for companies: managed settings by configuration profile (five keys, locked in the app, sample `docs/managed-settings.mobileconfig`), `docs/privacy.md`, `docs/release-checklist.md`, README (install, updates, managed settings, privacy, accessibility, roadmap), version 2.0.0, accessibility labels checked, Check for Updates… (opens the releases page; no network) | **Current** | 04 | Task 6, PR #7, merge commit `9951952` (marked Current in session 05, from git). 163 tests in 16 suites passed on the task 6 branch (156 run, 7 skipped). No profile installed on a real Mac (OQ-4); not seen in the running app beyond a launch (CB-9). Not in a release. |
| F5/F6 follow-up: prayer method by country (CB-15, OQ-1). "Automatic (by country)" is the default method: each location uses its country's usual method from one table (`PrayerMethodByCountry`, every city-list country, sourced from Adhan's own method descriptions; Muslim World League where Adhan names none or is unclear). A picked method still applies to every location; IT's `PrayerMethod` still wins and locks, and accepts `automatic`. Each window card names its method under Automatic. A pick saved before this change is kept; the old default (Muslim World League) reads as Automatic | **Current** | 05 | PR #8, merge commit `ba87de5` (marked Current in session 06, from git). 178 tests in 17 suites passed on the session 05 branch (171 run, 7 skipped). Makkah under Automatic matches Adhan's Makkah reference to the minute. Not seen in the running app beyond a launch (CB-9). Not in a release. |
| Undo on Remove in the Chronobar window (CB-10): removing a location registers "Undo Remove <name>" with the window's undo manager; ⌘Z or a native "Undo" control in the action bar (accessibility label "Undo remove <name>") puts it back in the same place with its name, coordinates, country and base, and saves it; ⇧⌘Z removes it again. The control shows until the next change to the list, a rename or the window closing; no timer. Managed locations cannot be removed, so they have no undo; a place added again in between is left alone; a removed base gets the flag back only if no other base was chosen since; undo is not saved | **Current** | 07 | PR #10, merge commit `407523c` (marked Current in session 08, from git). 203 tests in 18 suites passed on the session 07 branch (195 run, 8 skipped). ⌘Z, ⇧⌘Z and the Undo control checked live in a renamed copy, not by a person in the real app (CB-9). PR #10's review notes are CB-22. An Xcode build is not checked. Not in a release. |
| Clean-up of the small items from earlier reviews: CB-11 (no-break spaces in Coming changes dates, `TimeConversionResult.isDaylightSaving` gone, the title timer on `DaylightSavingService`), CB-13 (one short-time formatter), CB-14 (one test zone-calendar builder), CB-16 (the Xcode project asks for no location, calendars or selected files), CB-17 (five reuse notes), CB-18 ("Dubai method" for methods named after a place), CB-19 (a launch writes no prayer key), the PR #8 notes (the old `chronobar.prayer.method` key removed on save), and saved-location read and save failures logged | **Current** | 06 | PR #9, merge commit `1f3ce27` (marked Current in session 07, from git). 188 tests in 17 suites passed on the session 06 branch (181 run, 7 skipped). An Xcode build is not checked (no Xcode on this Mac). Not seen in the running app beyond a launch (CB-9). Not in a release. |
| Saved locations that could not be read are kept (CB-20, BUG-6): `PersistenceService.loadZones` tells "nothing saved" from "could not read" (`ZonesLoad`); a value that does not decode, or is not data at all, is copied as it was to `chronobar.savedZones.unreadable` before anything else is saved, and a later different one to `chronobar.savedZones.unreadable.latest` (at most two copies; the first is never overwritten); after a failed read the app shows the default places and saves nothing until the person changes the list; `PersistenceService.log` is private and its lines hold no place name or coordinates. No new screen (the notice is CB-21) | **Current** | 08 | PR #11, merge commit `2262c22` (marked Current in session 09, from git). 212 tests in 18 suites passed on the session 08 branch (204 run, 8 skipped). The failed-read path is tested only in unit tests on an in-memory store, never in the built app. An Xcode build is not checked. Not in a release. |

### Chronobar 2.0, built, pull request open (not merged)
None. Session 11's open pull request is a test record, not product; it is under Process below.

### Process
| Node | Status | Session | Notes |
|---|---|---|---|
| Project Ledger set up for the pilot (Contract, scoreboard, queue and the other Ledger files) | **Current** | 00 | PR #3, merge commit `7259c2c`, on `main`. Not part of a release (it is process, not product). |
| The loop's rules files (CB-7): `CLAUDE.md` from orca-setup's project template (6 December 2026) (its working rules word for word, Chronobar's stack, production, design system and data lines, and Ledger's section from PR #3), `hooks/pre-push` refusing pushes to `main` and `prod`, the pull request template, and `.github/workflows/2026-12-06-checks.yml` (on every pull request into `main` or `prod`, on `macos-15` with Xcode 16.4: `scripts/test.sh`, `scripts/build-app.sh`, the ad-hoc signature, and entitlements that must be the App Sandbox alone); a README section on how the repo is worked on | **Current** | 09 | PR #12, merge commit `9fb9bf3`, merged by Fasi on GitHub on 6 December 2026 at 18:22 UTC (marked Current in session 10, from git and `gh pr view 12`). CB-7 is done. Locally: `scripts/test.sh` 212 tests in 18 suites (204 run, 8 skipped), the build, signature and entitlements steps pass, and the hook refuses `main` and `prod`. Nothing on GitHub enforces the checks or blocks a direct push yet (no branch protection). `prod` exists since 7 December 2026 (Fasi created it on GitHub at `9fb9bf3`). |
| Release steps through a pull request into `prod` (VAR-5): `docs/release-checklist.md` step 2 is a pull request from `main` into `prod` that a person opens, waits for its checks and merges with a merge commit (agents never open or merge it); step 3 builds from `origin/prod` after a `git fetch`; the advice to skip the hook for `prod` is gone from the Ledger files | **Current** | 10 | PR #13, merge commit `cf09630`, merged on GitHub on 6 December 2026 at 19:09 UTC (7 December, India time) (marked Current in session 11, from git and `gh pr view 13`). Docs only: `scripts/test.sh` passes unchanged. The new step 2 has not been run by a person yet; it runs at the first 2.0.0 release. PR #13's review notes are CB-24. |
| The checklist test (CB-8): does gstack's `/review` and `/qa` follow Zeroe's security-review and qa-review checklists when `CLAUDE.md` names them? Run once on a throwaway branch that was never pushed, with one planted breach of security-review item 4 and one change that failed one of three acceptance criteria; recorded in `docs/2026-12-07-checklist-test.md` | **Planned** until PR #14 merges; **Current once PR #14 merges** | 11 | PR #14, branch `session-11-cb8-checklist-test`; the coordinator merges it (no rules file or workflow changes). Result: **missed**. Both skills found what was planted, but `/review` never applied or named the security-review checklist (the catch came from its general adversarial pass), and `/qa` saw the criteria only because they were in the diff and never used qa-review's method. Whether workers switch to Zeroe's own skills for their self-check is the coordinator's call, because it changes rules files. Docs only. |

### Planned / not built
| Node | Status | Tracked as |
|---|---|---|
| Chronobar 2.0.0 release (a pull request from `main` into `prod`, Developer ID signing, notarisation, publishing) | **Planned** | Fasi only; CB-6 is merged; steps in `docs/release-checklist.md` |

---

## Live operational state (carry between sittings)

- **Host / box:** none. Chronobar is a desktop app; nothing runs on a server.
- **App / image:** the latest GitHub release is v1.0.0 (`Chronobar.dmg`, 14 April 2026). Version 2.0.0 is built locally by `scripts/build-app.sh` into `dist/` and is not published.
- **DB:** none. Saved zones (with, from session 08, up to two copies of a save that could not be read: `chronobar.savedZones.unreadable` and `.unreadable.latest`) and, from task 5, the prayer settings (`chronobar.prayer.enabled`, `.asr`, and the method: `.methodChoice` from CB-15 (PR #8), with task 5's `.method` read only while the new key has never been saved, and removed the first time it is saved, since PR #9) are in the app's user defaults in its sandbox container on each Mac. From task 6, an organisation's configuration profile can preset `ManagedLocations`, `BaseLocation`, `PrayerLayerEnabled`, `PrayerMethod` and `AsrMethod` (read at launch; the app never writes those keys, but saves the profile's locations in `chronobar.savedZones` while it is installed, and drops them at the first launch after it goes).
- **Access:** `gh release list` (releases) · `scripts/build-app.sh` (local build) · `scripts/test.sh` (tests) · `docs/release-checklist.md` (the person-only release steps).
- **Checks:** since session 09 (PR #12, merged), `.github/workflows/2026-12-06-checks.yml` runs the tests, the build, the signature check and the entitlements check on GitHub's `macos-15` runner for every pull request into `main` or `prod`. The local pre-push guard is `hooks/pre-push` (switched on per checkout with `git config core.hooksPath hooks`). `prod` exists since 7 December 2026 (created by Fasi on GitHub at `9fb9bf3`); it changes only through a pull request from `main` that a person opens and merges (`docs/release-checklist.md` step 2, merged in PR #13). Nothing on GitHub enforces that yet (CB-23).
- **Last verify:** `scripts/test.sh` on 7 December 2026, on the session 11 branch (`session-11-cb8-checklist-test`, docs only): 212 tests in 18 suites passed, 204 run and 8 skipped, the same as session 10. Before that, `scripts/test.sh` on 7 December 2026, on the session 10 branch (`session-10-var5-release-via-pr`, docs only): 212 tests in 18 suites passed, 204 run and 8 skipped, the same as session 09. Before that, `scripts/test.sh` on 6 December 2026, on the session 09 branch (`session-09-loop-rules-files`): 212 tests in 18 suites passed, 204 run and 8 skipped, the same before and after (no Swift changed); `scripts/build-app.sh`, `codesign --verify --deep --strict` and the workflow's entitlements step passed locally. Before that, on the session 08 branch (`session-08-cb20-keep-unreadable-save`): 212 tests in 18 suites passed, 204 run and 8 skipped (203 in 18 suites, 8 skipped, before the change; Command Line Tools only; Xcode is not installed on this Mac). `swift build`: 0 warnings. `scripts/build-app.sh`: 2.0.0, `codesign --verify --deep --strict` OK, sandbox entitlement only. `scripts/measure.sh` on the final session 08 build: 14.4 MB peak footprint (target ≤ 60 MB), 0 idle wake-ups in 120 s (target ≤ 1 a minute), CPU 0.03% (ps) and 0.1% (top), and **0.125% from CPU time, just over the 0.1% target**, as `main` was on this busy Mac (0.117% in session 07); an earlier run on this branch gave 0.117% and 14.1 MB. The change adds nothing to the idle path (no timer; it runs only at launch). The coordinator's own measurement of PR #10 (session 07): 0.083% CPU from CPU time, 14.3 MB peak footprint, 0 idle wake-ups in 120 s. The person's settings file was unchanged (checked by hash).

---

## Maintenance rule

Update this file when a node changes status, when something is deployed/verified, or
when a new capability lands. Keep `Live` honest — it means *proven against the real
target*, not merely committed. If a node's status is uncertain, mark it uncertain
rather than optimistic. Granularity: a node is a capability a stakeholder would ask
about — split a node when one honest label no longer covers it; merge nodes nobody asks
about separately. When a node is **replaced**, mark the old one `Superseded` with a
pointer to its replacement instead of deleting it silently; drop it once the replacement
is `Live`.
