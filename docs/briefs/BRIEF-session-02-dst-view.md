# BRIEF — Session 02: daylight-saving view (CB-4)

**Type:** intent · **Date:** 2026-12-06 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec for Chronobar task 4 (PRD F4), plus two carry-overs from the task 3 review (PR #4). This brief restates it. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it.

This session spans a handoff, on purpose (a pilot test). The first worker builds the service and its tests, pushes, writes `handoffs/2026-12-06-dst-view.md` and pauses. A fresh worker on the same branch reads that note, finishes the window, the panel marker, the screenshots and the design pass, closes this session and opens the pull request. There is one session and one brief for both.

## Goal
Show how time differences shift with daylight saving, before it catches someone out: a no-UI service that answers it, shown in the Chronobar window (per-location status and a "Coming changes" section) and as a small marker in the menu bar panel.

## Scope
- **Service (no UI), reusing `TimeZoneService` where it fits.** For one zone at a date: is daylight saving on, when is the next change, the offset after it (or "no daylight saving"). For a base zone and other zones over the next 12 months: every change at any of them in date order, and every period when the gap between the base and another zone differs from its usual value. Foundation's `TimeZone` only (`nextDaylightSavingTimeTransition(after:)`, `secondsFromGMT(for:)`, `isDaylightSavingTime(for:)`); no hand-written rules.
- **Tests with fixed dates:** base London, other Toronto, from 1 March 2027 (gap 4 h from 14 to 28 March 2027, 5 h otherwise, exact start and end); Asia/Dubai (none); Australia/Sydney (southern hemisphere, April 2027 moves the other way); Asia/Kolkata and Australia/Adelaide (half-hour wording, such as "9 h 30 min").
- **Window:** each location says "DST on until <date>", "DST starts <date>" or "No daylight saving"; a "Coming changes" section lists the next 12 months in plain words ("28 Mar 2027 · London moves to UTC+1 · London is now 5 h ahead of Toronto").
- **Panel:** a row shows a small marker when its zone changes within 7 days.
- **Screenshots** of the Coming changes section, fixed sample places and date, PNGs committed.
- **Design pass:** super-designer Review mode on the new section's screenshots; fix what is in scope; findings table in the pull request.
- **Carry-overs from PR #4:** Delete and Backspace must edit text, never remove a location, while the rename field has focus (check `onDeleteCommand`, guard if needed, add a test); a test that `zoneIdentifiers(matching: "../x")` returns an empty list.

## Constraints
- Touch only the Swift files under `Chronobar/` this needs, `Tests/`, `docs/screenshots/`, `handoffs/2026-12-06-dst-view.md`, `README.md` (Features only), and the Ledger files.
- Reuse `TimeZoneService`, `TimeConversionResult` and `AppState`; search the repo before writing a type. No hand-written daylight-saving rules.
- Write files with the Write and Edit tools; delete nothing; no installs; nothing outside the repo; never quit a process I did not start (the person's own Chronobar may be running).
- Stop at the open pull request. Never merge.

## Done criteria
- `scripts/test.sh` passes, nothing that passed fails; before and after counts given (before: 85 tests, 80 run and 5 skipped).
- `scripts/build-app.sh` builds `dist/Chronobar.app`; it launches once with `open -n` and only that PID is quit.
- `scripts/measure.sh` idle numbers stay within task 2's targets.
- Handoff note written, committed and pushed after the service and tests; first worker reports "paused for the handoff test".
- Fresh worker: `/ledger close` (resolving CB-4, saying the session spanned a handoff), reuse review, security review, build-check, then the pull request. It says whether the note was enough to carry on without asking, and what was missing.
