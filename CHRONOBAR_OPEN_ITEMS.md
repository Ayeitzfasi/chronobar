# Chronobar — Open Items Ledger

The settled work queue: deferred scope, hardening, open questions, and forward
records future sessions must know. IDs are stable (`CB-#` work, `OQ-#` open
questions); items move from **Open** to the **Resolved (carried for trail)** section
but keep their ID and a one-line resolution. `CB-1` to `CB-6` are the PRD's tasks 1 to 6
(`docs/2026-12-06-prd-chronobar-2.md`, "Tasks, in order"), so the number matches the task.

**Related:** `docs/CHRONOBAR_BUILD_STATUS.md` (scoreboard) ·
`CHRONOBAR_VARIANCE_LOG.md` (what diverged) · `CHRONOBAR-OVERVIEW.md` (frame) ·
`docs/briefs/` (per-session intent + close-out).

**Last reconciled:** 6 December 2026 (post session 02).

---

## Open — in the PRD's order

### CB-5 — Prayer times layer (F5)  · severity: medium
Off by default. Fajr, Sunrise, Dhuhr, Asr, Maghrib and Isha per location with coordinates, the next prayer and the time left; method and Asr settings; calculated on the Mac with the Adhan library (MIT), vendored under `Chronobar/Vendor/Adhan/` with its licence. Spec: PRD F5.
**Trigger:** CB-4 merged (the PRD's task order). CB-4's pull request is open (PR #TBD), so this is not yet triggered.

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
Task 3 covers Tab, Return (rename), Delete, the arrow keys, ⌥⌘↑/↓ and ⌘N in code and unit tests only; a person has not yet tried them in the running app, and nobody has confirmed at UI level that `TimelineView` starts ticking again after "Now" is pressed (the schedule and `isUsingNow` are tested). Task 4 adds two more to the walk: **Delete and Backspace while a name is being edited must edit the text and leave the location in the list** (the guard `locationToRemove` is unit-tested, but whether macOS even sends Delete to the list while the field has focus is unchecked), and the Coming changes section scrolls with the list and wraps at the 460-wide minimum. Someone with the app open walks the list in the pull request's manual checklist; if a key does nothing, that is a defect to log.
**Trigger:** the person who merges PR #TBD, or any later task that has a way to open the menu bar panel from a script. (PR #4 is merged; the trigger moved to the newest pull request.)

### CB-11 — Small cleanups after the daylight-saving view  · severity: low
From the design review and the reuse review of task 4. (1) London's winter offset reads "UTC" while summer reads "UTC+1"; "UTC+0" may read better, but the cards say "UTC" too, so change both together in `OffsetWording`. (2) A date can break across lines in the Coming changes list ("until 7 / Nov 2027"); no-break spaces would stop it, and the tests' expected strings then change. (3) `TimeConversionResult.isDaylightSaving` is no longer read by the card (it reads `DaylightSavingService`), so "DST on" has two sources. (4) `AppState.scheduleTitleTimer` asks Foundation for the next change directly; it could call `DaylightSavingService.status(for:at:).nextChange`.
**Trigger:** at the coordinator's call; fits with CB-6 (polish).

### CB-10 — Undo on Remove in the Chronobar window  · severity: low
Removing a location is immediate and cannot be undone; the design pass suggested an Undo for it (a reversible action should have Undo, not a confirm). Not built in task 3 because it needs a place to hold the removed zone and its position.
**Trigger:** at the coordinator's call; fits with CB-6 (polish) or a later window task.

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

### CB-4 — Daylight-saving view (F4) — RESOLVED (once PR #TBD merges)
Built in session 02 (the session spanned a handoff) and opened as PR #TBD, "feat(dst): show daylight-saving changes and shifting gaps". A no-UI service (`DaylightSavingService`) on Foundation's `TimeZone`, the shared `OffsetWording`, the card text ("DST on until", "DST starts", "No daylight saving"), a "Coming changes" section for the next 12 months, a 7-day marker in the panel, Delete guarded while a name is edited, the `../x` zone-search test, Coming changes screenshots, and the design review (Review mode). Resolved here means the pull request is open and checked; it counts as merged only when PR #TBD is. Left open: CB-9 (live keyboard and window check), CB-11 (small cleanups), VAR-4 (the PRD's test wording). Scoreboard: Current once PR #TBD merges.

### CB-3 — World clock window (F3) — RESOLVED (merged 6 December 2026)
Merged as PR #4, "feat(window): add a world clock window like Apple's Clock", merge commit `7ef5030`. 195 cities with country and coordinates, one "Chronobar" window (add, remove, rename, reorder, set base), "Open Chronobar" in the panel, accessibility labels, window snapshots, the task 2 carry-overs (`MinuteTimelineSchedule`, the close-observer guard in `openSettings` and the window, a "back to live" test). Left open: CB-9 (live keyboard check), CB-10 (Undo on Remove). Scoreboard: Current (merged, not in a release).

### CB-2 — Light on resources (F2) — RESOLVED (merged 6 December 2026)
Merged as PR #2, "perf: idle with almost no CPU or memory", merge commit `c914bd5` (`c914bd55ab402452aaa3d2a59f08e82519200358`). Adds `scripts/measure.sh`, the minute-boundary refresh and the stable row ids. Resolved means merged; it is not in a release (scoreboard: Current).
