# SESSION-01 — world clock window (CB-3) — Close-out

**Type:** outcome · **Date:** 2026-12-06 · **Brief:** [`BRIEF-session-01-world-clock-window.md`](./BRIEF-session-01-world-clock-window.md)

**Disposition:** **DONE**, with the gaps below. The "Chronobar" window is built, tested and has its pull request open. Nothing is merged, so the scoreboard says "Current once PR #TBD merges".

**PR:** #TBD — "feat(window): add a world clock window like Apple's Clock"
**Effort:** not measured. The active time and the token count are not visible to the worker that did this, so neither is stated. The work ran in one sitting and one context compaction.

## What was built — the arc
- City list: 195 cities (all 77 from 1.0 kept), each with country, latitude and longitude to 2 decimals and an IANA zone. Search by city, then country, then zone name, ignoring case and accents. A typed IANA name is accepted when macOS knows it.
- A saved location can carry country and coordinates. Zones saved by 1.0 load unchanged (the fixture test passes, and the saved keys are the same).
- Conversion results carry the UTC offset, the difference from the base and the daylight-saving flag, with the labels the window shows ("UTC+5:30", "+4 h", "-30 min", "Same time").
- `SingleWindow`: one window at most, reused when hidden or minimised, a stored close observer removed before a new one is added, the window released on close. `openSettings` and the new `openMainWindow` both use it.
- The window (`Chronobar/Views/Window/`): a card per location (name and country, large time, Yesterday/Today/Tomorrow, UTC offset, difference from base, daylight-saving label, base badge), an action bar (set base, rename, move up, move down, remove), a sheet to add a location, and an empty state. It uses `MinuteTimelineSchedule` through `AppState.timelineSchedule`, with no timer of its own.
- The panel gets a full-width "Open Chronobar" button; the settings window keeps only Launch at Login; `ManageTimeZonesView` is gone.
- Tests: 30 new (city list, window labels and conversion facts, persistence, "back to live", `SingleWindow`, plus a gated real-window test). Snapshots for the window in light and dark (six places including Hyderabad, UTC+5:30), the empty state and the add sheet.
- super-designer: Build mode, then Ship gate. The findings and Ship gate tables are in the pull request.

## Decisions & assumptions
- **`git rm` of `Chronobar/Views/Settings/ManageTimeZonesView.swift` and of `docs/screenshots/settings-add-zone-{light,dark}.png`.** The brief says the window replaces the settings window's zone management, so the screen and its two screenshots no longer describe anything. They stay in git history. This is the one exception to "delete nothing".
- **The longitude exception list is empty.** Every one of the 195 cities fits within 3 hours of its zone's standard offset, so no exception was needed. A test checks that any future exception is needed, so the list cannot fill up quietly.
- **Zone names the person types need 3 or more characters.** "mu" matched Antarctica/McMurdo; three characters keeps the zone section out of the way of a city search.
- **`AppState.baseZone` stays the fallback (the first zone when none is flagged).** The window follows it, so the Base badge and the gaps agree after the base is removed. I did not change `AppState`, because existing tests rely on that fallback.
- **`DayOffsetBadge` changed for both the panel and the window** (larger size option, primary label colour on a tint, for contrast). The panel screenshots were regenerated.
- **gstack `/review` ran inline**, because the worker rules forbid subagents. The specialist dispatches, the adversarial subagent pass and the outside voice are waived and said so in the pull request.
- **gstack `/qa` was not run:** it drives a browser, and Chronobar is a menu bar app with no web page. The evidence is the commands, the test counts and the screenshots in the pull request.
- **gstack `/gstack-ship` was not used.** It bumps `VERSION` and writes `CHANGELOG`, which this task's brief does not list; the pull request is opened with `gh pr create`.

## Review pass (same session)
- **Reuse review:** one sort of the zones by `sortOrder` was written three times, now `AppState.orderedZones`; a label wrapper in the add sheet was removed; the two window builders became one `makeWindow`; the test `Fixture` duplicate is explained in a comment.
- **Two latent bugs found and fixed:** BUG-4 (`openSettings` made a second window and leaked a close observer when asked again while minimised) and BUG-5 (the old settings trash button passed a stored-array index to `removeZones`, which counts sorted positions, so after a reorder it could remove the wrong zone; found by reading, not reproduced). See `docs/bugs/bugs_log.md`.
- **Base removed, no badge:** with no flagged zone, the window showed no Base badge while the gaps were still measured from the first zone. The window now uses `AppState.baseZone`.
- **Contrast:** orange and blue text on a tint of itself failed; the badge text is now the primary colour.
- **Bar buttons** read "Set as Base the selected location"; they now have explicit spoken labels.
- **Rows** were too tall and the sixth place was clipped; padding and clock size were reduced.

## Evidence
- `scripts/test.sh`: 85 tests in 11 suites pass (80 run, 5 skipped). Before: 55 tests in 9 suites (51 run, 4 skipped). The 5 skipped are the gated tests (`SNAPSHOTS=1`, `MEMORY_PROBE=1`, and the real-window ones).
- `MEMORY_PROBE=1 scripts/test.sh --filter MemoryGrowthTests`: 3 tests pass, including the Chronobar window opening once and being freed on close; 1,250 redraws added 0.31 MB.
- `scripts/snapshots.sh`: window, window-empty and window-add-location, light and dark, in `docs/screenshots/`.
- `scripts/build-app.sh` built `dist/Chronobar.app` (arm64 and x86_64, 2.0.0); `codesign --verify --strict` passed. `open -n` started pid 93550; only that pid was quit; the person's own Chronobar (pid 1201) was left running.
- `scripts/measure.sh` (120 s idle, window closed): average CPU 0.06% by `ps`, 0.092% from CPU time; peak footprint 16.6 MB; 0 idle wake-ups in the window. Targets (task 2): CPU at most 0.1%, footprint at most 60 MB, at most 1 wake-up a minute.
- Pushed to: branch `session-01-cb3-world-clock` on `Ayeitzfasi/chronobar`.

## Known gaps / still open
- **Live keyboard check is not done.** Return, Delete, arrows, ⌥⌘↑/↓ and ⌘N were not driven in the real app, because the menu bar item is not an accessibility window and could not be opened by computer-use. The code, the unit tests and a manual checklist cover it. Tracked as CB-9.
- **`TimelineView` re-subscribing when the schedule goes from custom to live** is proven for the schedule and `isUsingNow` (the "back to live" test), not at UI level. Tracked as CB-9.
- **Undo on Remove** is suggested in the design pass and not built (CB-10).
- **README "Default time zones … gear icon → Manage Time Zones" line is stale.** It is outside the sections this task may edit (VAR-3, CB-6).
- **`DayOffsetBadge.label` duplicates `TimeConversionResult.dayLabel`.** It was already there; not changed.
- **Add sheet's default "Add" button colour was not seen**, because an offscreen window draws it grey.
- CPU near 0.1% is at the edge of what `ps` can resolve; the two figures above (0.06% and 0.092%) are both under the target.

## What's next
CB-4 (daylight-saving view, PRD F4): each location shows daylight saving now, the next change date and the offset after it, plus a "Coming changes" section for the next 12 months. It can build on `TimeConversionResult.isDaylightSaving` and the window's card. The PRD does not say F4 needs the window, so the task confirms that first.
