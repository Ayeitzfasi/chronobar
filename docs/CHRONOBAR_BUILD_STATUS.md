# Chronobar — Build Status Map

**Last updated:** 6 December 2026 (session 02 — daylight-saving view built; its pull request is open, nothing from it is merged. PRs #3 and #4 are now merged)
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

Chronobar 1.0 is Live (the v1.0.0 release, published 14 April 2026 with `Chronobar.dmg`). Three of the six Chronobar 2.0 tasks are merged to `main` and Current (command-line build, tests and screenshots; light on resources; the world clock window); nothing from 2.0 is in a release yet. The daylight-saving view (task 4) is built and its pull request is open: it becomes Current once PR #TBD merges. The other two tasks (prayer times, ready for companies) are Planned, and 2.0.0 is not released.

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
| F7. Nothing that works today breaks (1.0 saves load unchanged) | **Current** | — | Baseline test in `Version1CompatibilityTests.swift` passes. Re-checked on the task 3 branch (session 01) and passing on the task 4 branch (session 02): the 1.0 fixture still loads and the saved keys are unchanged. The rest of F7 is re-checked as tasks 5 and 6 land. |
| F3. World clock window: 195 cities with country and coordinates, one "Chronobar" window (add, remove, rename, reorder, set base), "Open Chronobar" in the panel, accessibility labels, window snapshots | **Current** | 01 | Task 3, PR #4, merge commit `7ef5030`. 85 tests in 11 suites passed on the task 3 branch. Not driven live by keyboard in the real app (CB-9). Not in a release. |

### Chronobar 2.0, built, pull request open (not merged)
| Node | Status | Session | Notes |
|---|---|---|---|
| F4. Daylight-saving view: a service for changes and shifting gaps (no UI), "DST on until / DST starts / No daylight saving" on each card, a "Coming changes" section for the next 12 months, a 7-day marker in the panel, Delete guarded while renaming | **Planned** until PR #TBD merges; **Current once PR #TBD merges** | 02 | Task 4, branch `session-02-cb4-dst-view`; the session spanned a handoff. `scripts/test.sh`: 116 tests in 13 suites pass (110 run, 6 skipped). Idle: 0.0% CPU, 14.1 MB, 0 wake-ups. Not driven live in the real window (CB-9). |

### Process
| Node | Status | Session | Notes |
|---|---|---|---|
| Project Ledger set up for the pilot (Contract, scoreboard, queue and the other Ledger files) | **Current** | 00 | PR #3, merge commit `7259c2c`, on `main`. Not part of a release (it is process, not product). |

### Planned / not built
| Node | Status | Tracked as |
|---|---|---|
| F5. Prayer times layer | **Planned** | CB-5 |
| F6. Ready for companies (managed settings, privacy, README, release checklist, version 2.0.0 everywhere) | **Planned** | CB-6 |
| The pull request that adds the loop's rules files (`CLAUDE.md`, `hooks/`, CI workflow, with Ledger's section) | **Planned** | CB-7 |
| The checklist test (does gstack `/review` follow Zeroe's checklist?) | **Planned** | CB-8 |
| Chronobar 2.0.0 release (Developer ID signing, notarisation, publishing) | **Planned** | Fasi only, after CB-6; documented by the release checklist in CB-6 |

---

## Live operational state (carry between sittings)

- **Host / box:** none. Chronobar is a desktop app; nothing runs on a server.
- **App / image:** the latest GitHub release is v1.0.0 (`Chronobar.dmg`, 14 April 2026). Version 2.0.0 is built locally by `scripts/build-app.sh` into `dist/` and is not published.
- **DB:** none. Saved zones are in the app's user defaults on each Mac.
- **Access:** `gh release list` (releases) · `scripts/build-app.sh` (local build) · `scripts/test.sh` (tests).
- **Last verify:** `scripts/test.sh` on 6 December 2026, on the task 4 branch: 116 tests in 13 suites passed, 110 run and 6 skipped (Command Line Tools only; Xcode is not installed on this Mac). `scripts/measure.sh` on the same branch: 0.0% CPU (0.058% from CPU time), 14.1 MB peak footprint, 0 idle wake-ups, with the window closed.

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
