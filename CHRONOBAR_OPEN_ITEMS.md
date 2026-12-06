# Chronobar — Open Items Ledger

The settled work queue: deferred scope, hardening, open questions, and forward
records future sessions must know. IDs are stable (`CB-#` work, `OQ-#` open
questions); items move from **Open** to the **Resolved (carried for trail)** section
but keep their ID and a one-line resolution. `CB-1` to `CB-6` are the PRD's tasks 1 to 6
(`docs/2026-12-06-prd-chronobar-2.md`, "Tasks, in order"), so the number matches the task.

**Related:** `docs/CHRONOBAR_BUILD_STATUS.md` (scoreboard) ·
`CHRONOBAR_VARIANCE_LOG.md` (what diverged) · `CHRONOBAR-OVERVIEW.md` (frame) ·
`docs/briefs/` (per-session intent + close-out).

**Last reconciled:** 6 December 2026 (post session 03).

---

## Open — in the PRD's order

### CB-6 — Ready for companies (F6)  · severity: medium
Managed settings by configuration profile with a sample in `docs/`, `docs/privacy.md`, a README covering install, build, test, managed settings and privacy, `docs/release-checklist.md` (person-only steps), version 2.0.0 everywhere. Rewrites the README's old `## Roadmap` (see VAR-1) and its idle-numbers claim if needed (see VAR-2). Spec: PRD F6.
**Trigger:** CB-3, CB-4 and CB-5 merged.

### CB-7 — The pull request that adds the loop's rules files  · severity: high
`CLAUDE.md` (including the exact Ledger section rendered at bootstrap, quoted in the Ledger setup pull request description under "For the CLAUDE.md task"), `hooks/` and the CI workflow. The coordinator opens it and Fasi merges it, because it changes the rules.
**Trigger:** the Ledger setup pull request is merged, then at the coordinator's call.

### CB-8 — The checklist test  · severity: low
Does gstack's `/review` follow Zeroe's checklist? The coordinator runs it.
**Trigger:** the coordinator's call, once a worker pull request exists to review.

### CB-9 — Drive the Chronobar window by keyboard in the real app  · severity: medium
Task 3 covers Tab, Return (rename), Delete, the arrow keys, ⌥⌘↑/↓ and ⌘N in code and unit tests only; a person has not yet tried them in the running app, and nobody has confirmed at UI level that `TimelineView` starts ticking again after "Now" is pressed (the schedule and `isUsingNow` are tested). Task 4 adds two more to the walk: **Delete and Backspace while a name is being edited must edit the text and leave the location in the list** (the guard `locationToRemove` is unit-tested, but whether macOS even sends Delete to the list while the field has focus is unchecked), and the Coming changes section scrolls with the list and wraps at the 460-wide minimum. Someone with the app open walks the list in the pull request's manual checklist; if a key does nothing, that is a defect to log. Task 5 adds: **with "Show prayer times" on in Settings, each card shows six times with the next marked and the countdown moves on at the minute; each panel row shows its next prayer; a bare zone says "Add a city to see prayer times"; the settings survive a restart.** These were checked by tests and offscreen screenshots only.
**Trigger:** the person who merges PR #6, or any later task that has a way to open the menu bar panel from a script. (PR #5 is merged; the trigger moved to the newest pull request.)

### CB-11 — Small cleanups after the daylight-saving view  · severity: low
From the design review and the reuse review of task 4. (1) London's winter offset reads "UTC" while summer reads "UTC+1"; "UTC+0" may read better, but the cards say "UTC" too, so change both together in `OffsetWording`. (2) A date can break across lines in the Coming changes list ("until 7 / Nov 2027"); no-break spaces would stop it, and the tests' expected strings then change. (3) `TimeConversionResult.isDaylightSaving` is no longer read by the card (it reads `DaylightSavingService`), so "DST on" has two sources. (4) `AppState.scheduleTitleTimer` asks Foundation for the next change directly; it could call `DaylightSavingService.status(for:at:).nextChange`.
**Trigger:** at the coordinator's call; fits with CB-6 (polish).

### CB-10 — Undo on Remove in the Chronobar window  · severity: low
Removing a location is immediate and cannot be undone; the design pass suggested an Undo for it (a reversible action should have Undo, not a confirm). Not built in task 3 because it needs a place to hold the removed zone and its position.
**Trigger:** at the coordinator's call; fits with CB-6 (polish) or a later window task.

### CB-12 — Silence SwiftPM's "unhandled files" warning for the vendored Adhan  · severity: low
Since task 5, `swift build` warns "found 2 file(s) which are unhandled" for `Chronobar/Vendor/Adhan/LICENSE` and `VENDOR.md`. Adding both to the Chronobar target's `exclude` in `Package.swift` silences it. Not done in task 5: `Package.swift` was on its file list only for fixtures. Harmless; the build and tests pass.
**Trigger:** at the coordinator's call; fits with CB-6.

### CB-13 — One short-time formatter for a zone  · severity: low
`PrayerWording.time` repeats the short-time formatter in `TimeZoneService.convert`; one shared function could make the formatter for a zone (reuse note from PR #6's review).
**Trigger:** at the coordinator's call; fits with CB-6 or CB-11.

### CB-14 — One zone-calendar builder for the tests  · severity: low
`local(...)` in `PrayerTimesTests.swift` is the third copy of a zone-calendar builder in the tests (with `RefreshScheduleTests.calendar(_:)` and `TestSupport.hourAndMinute`); one `TestSupport` helper could serve all three (reuse note from PR #6's review).
**Trigger:** at the coordinator's call; with the next task that touches those tests.

### OQ-3 — Should Sunrise count as the "next prayer"?  · open question
Task 5 follows Adhan's `nextPrayer`, which counts Sunrise, so before sunrise a card reads "Sunrise in 1 h" and the panel "Sunrise 7:30 AM". Sunrise is not a prayer but marks the end of Fajr's time, and the spec lists it among the six. If only the five prayers should count, the next after Fajr becomes Dhuhr: a one-line change in `PrayerTimesService.outlook`.
**Owner decision:** Fasi.

### OQ-1 — Should the prayer method default by country?  · open question
For example Umm al-Qura for Saudi cities. This does not change what gets built: one global setting now (Muslim World League by default), per location later. If the answer is yes, a later task adds a per-location method and a country-to-method table.
**Owner decision:** Fasi.

### OQ-2 — Is Chronobar for Zeroe staff only, or also for clients?  · open question
This does not change what gets built in this pilot. If clients are in, the release checklist, privacy statement and managed-settings story need a wider audience.
**Owner decision:** Fasi.

---

## Resolved (carried for the resolution trail)

### CB-1 — Build, test and screenshot from the command line (F1, with baseline tests for F7) — RESOLVED (merged 6 December 2026)
Merged as PR #1, "build: add a command-line build, tests and screenshots", merge commit `bdb4beb` (`bdb4bebf39c92ae0fb3807f3bf03d9218dcf8918`). Adds `scripts/test.sh`, `scripts/build-app.sh`, `scripts/snapshots.sh`, the Swift package and the baseline tests. Resolved means merged; it is not in a release (scoreboard: Current).

### CB-5 — Prayer times layer (F5) — RESOLVED (once PR #6 merges)
Built in session 03 and opened as PR #6, "feat(prayer): add a prayer times layer per location". Adhan vendored at `2afede7` (MIT) under `Chronobar/Vendor/Adhan/`; "Show prayer times" (off), twelve methods (Muslim World League default), Standard or Hanafi Asr, saved across restarts; today's six times, the next marked and the time left on each window card; the next prayer in each panel row; "Add a city to see prayer times" for a bare zone; times worked out once per place per day, no new timer; three Adhan reference cases match to the minute; screenshots; super-designer Build and Ship gate. Resolved here means the pull request is open and checked; it counts as merged only when PR #6 is. Left open: CB-9 (seen live), CB-12 (SwiftPM warning), OQ-3 (Sunrise as next). Scoreboard: Current once PR #6 merges.

### CB-4 — Daylight-saving view (F4) — RESOLVED (merged 6 December 2026)
Merged as PR #5, merge commit `2e29ab2` (seen on `main` in session 03). Built in session 02 (the session spanned a handoff) and opened as PR #5, "feat(dst): show daylight-saving changes and shifting gaps". A no-UI service (`DaylightSavingService`) on Foundation's `TimeZone`, the shared `OffsetWording`, the card text ("DST on until", "DST starts", "No daylight saving"), a "Coming changes" section for the next 12 months, a 7-day marker in the panel, Delete guarded while a name is edited, the `../x` zone-search test, Coming changes screenshots, and the design review (Review mode). Left open: CB-9 (live keyboard and window check), CB-11 (small cleanups), VAR-4 (the PRD's test wording). Scoreboard: Current (merged, not in a release).

### CB-3 — World clock window (F3) — RESOLVED (merged 6 December 2026)
Merged as PR #4, "feat(window): add a world clock window like Apple's Clock", merge commit `7ef5030`. 195 cities with country and coordinates, one "Chronobar" window (add, remove, rename, reorder, set base), "Open Chronobar" in the panel, accessibility labels, window snapshots, the task 2 carry-overs (`MinuteTimelineSchedule`, the close-observer guard in `openSettings` and the window, a "back to live" test). Left open: CB-9 (live keyboard check), CB-10 (Undo on Remove). Scoreboard: Current (merged, not in a release).

### CB-2 — Light on resources (F2) — RESOLVED (merged 6 December 2026)
Merged as PR #2, "perf: idle with almost no CPU or memory", merge commit `c914bd5` (`c914bd55ab402452aaa3d2a59f08e82519200358`). Adds `scripts/measure.sh`, the minute-boundary refresh and the stable row ids. Resolved means merged; it is not in a release (scoreboard: Current).
