# BRIEF — Session 01: world clock window (CB-3)

**Type:** intent · **Date:** 2026-12-06 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec for Chronobar task 3 (PRD F3, with the F7 fixture test). This brief restates it. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it.

## Goal
Add one "Chronobar" window, like Apple's Clock app, where a person sees all their places at a glance and manages them. The menu bar panel stays the quick view.

## Scope
- At least 150 cities, each with country, latitude and longitude (2 decimal places) and IANA zone; every city already in the list stays. A saved location may carry its city's country and coordinates; zones saved by 1.0 load unchanged.
- A test of every city's longitude against its zone's standard offset (within 3 hours, with listed exceptions).
- The window: opens from "Open Chronobar" in the panel, only one ever exists, closes without quitting, replaces the settings window's zone management (Launch at Login stays in Settings).
- Each location shows name and country, large local time, Yesterday/Today/Tomorrow, UTC offset, difference from the base, a daylight-saving label, and which one is the base.
- Add (search by city or country, or any IANA zone name), remove, rename, reorder, set the base, all through AppState's existing functions.
- Accessibility labels and keyboard-only use.
- Snapshot test for the window (light and dark, six places including a half-hour zone), PNGs committed.
- super-designer design pass: Build mode, then Ship gate; both tables go in the pull request.
- Task 2 review carry-overs: the window uses `MinuteTimelineSchedule`; open and close it as `openSettings` does with no leaked close observer (same guard in `openSettings`); a "back to live" test.

## Constraints
- Touch only `Chronobar/` Swift files (new views under `Chronobar/Views/`), `Tests/`, `docs/screenshots/`, `README.md` (Features and Roadmap only), and the Ledger files.
- Reuse AppState's functions and `MinuteTimelineSchedule`; no timer of my own.
- No installs, nothing outside the repo, nothing deleted, no quitting processes I did not start.
- Stop at the open pull request. Never merge.

## Done criteria
- `scripts/test.sh` passes, nothing that passed fails; before and after counts given (before: 55 tests, 51 run and 4 skipped).
- `scripts/build-app.sh` builds `dist/Chronobar.app`; it launches with `open -n` and only that PID is quit.
- `scripts/snapshots.sh` writes the new window PNGs.
- `scripts/measure.sh` idle numbers stay within task 2's targets with the window closed.
- Reuse review, security review and build-check done; the pull request describes each acceptance criterion with evidence.
- CB-3 resolved in the close-out.
