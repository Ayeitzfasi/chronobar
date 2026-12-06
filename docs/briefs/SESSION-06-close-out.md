# SESSION-06 — clear the small open items from earlier reviews — Close-out

**Type:** outcome · **Date:** 2026-12-06 · **Brief:** [`BRIEF-session-06-review-cleanup.md`](./BRIEF-session-06-review-cleanup.md)

**Disposition:** **DONE**, with the gaps below. CB-11, CB-13, CB-14, CB-16, CB-17, CB-18, CB-19 and the PR #8 review notes are done, tested and documented, and the pull request is open. Nothing is merged, so each is "resolved once PR #TBD merges". PR #8 merged at `ba87de5`, so session 05's node is now Current and CB-15 merged.

**PR:** #TBD — "refactor: clear the small open items from earlier reviews"
**Effort:** not measured. Token totals and active time are not visible to this worker (no `/cost` or status line); the session's commits run from `ba1aa73` (brief) to this close-out on 6 December 2026.

## What was built — the arc
- **CB-11:** (1) "UTC" kept for a zero offset (the coordinator's decision). (2) `DaylightSavingWording.listDate` joins a Coming changes date's day, month and year with no-break spaces; the cards' own "DST on until 7 Nov 2027" keeps plain spaces. (3) `TimeConversionResult.isDaylightSaving` removed; the one reader left (a test) reads `DaylightSavingService`. (4) `AppState.titleTimerDelay` takes the next change from `DaylightSavingService.status(forIdentifier:at:)`.
- **CB-13:** `TimeZoneService.shortTimeFormatter(in:)`, used by `convert`, `PrayerWording.time` and `TestSupport.hourAndMinute`.
- **CB-14:** `TestSupport.calendar(_:)` and `TestSupport.local(...)` replace `PrayerTimesTests.local`, `RefreshScheduleTests.calendar` and the builder in `hourAndMinute`.
- **CB-16:** in both build configurations of `Chronobar.xcodeproj/project.pbxproj`, location and calendars `NO`, user-selected files removed: six lines, nothing else. `docs/privacy.md`'s Xcode paragraph updated.
- **CB-17:** `AppState.isSaved` on `SavedTimeZone.isSamePlace`; the managed-first rule as `AppState.canEdit` / `canMove(from:to:)`, used by the window (`canEdit`, `canMove`, through one `oneStep` helper shared with `move`) and by `moveZones`, `removeZones`, `updateLabel`; `AppState.defaultLabel` removed; `SnapshotTests` on `TestSupport.repositoryRoot`; `Bundle.isAppBundle`.
- **Saved locations:** `PersistenceService` reports a failed decode or encode to the unified log (`Logger`, the bundle id, category `persistence`) with the error's type and description only; a failed encode keeps the last good save. Chronobar wrote nothing to the unified log before (one `print` in `LaunchAtLoginService`).
- **Pole test:** the coordinate-edge test works out the outlook at (90, 180) and (-90, -180) on three days with `PrayerTimesCache().outlook`, and accepts six times or `.unavailable`.
- **CB-18:** `PrayerWording.cardMethod` and `placeNamedMethods`: "Dubai method" and the other seven place names; the rest bare. Screenshots regenerated, a new `window-prayer-evening-narrow` pair, super-designer Review.
- **CB-19:** `AppState.isApplyingLaunchSettings` around the launch assignment; `prayerSettingsDidChange` saves nothing while it is set.
- **PR #8 notes:** `savePrayerSettings` removes `chronobar.prayer.method` (and `docs/privacy.md` says so); README's `ManagedLocations` row says `country` must match the city list's spelling, with a link to the research note; the F5 row names Automatic as the default; `PrayerMethodByCountryTests.automatic` is `PrayerTimesTests.on`, its "Nowhere" zone and line 37's place use `TestSupport.zone` (which gained `country:`); launch checks proved not to change the person's settings (Evidence). Done: all six; the CB-9 walk items were appended as before.

## Decisions & assumptions
- **The coordinator's product calls (Zeroe decision 32), recorded in `CHRONOBAR_OPEN_ITEMS.md`:** keep "UTC" (CB-11 (1)); Zeroe staff for now (OQ-2, resolved); no code for OQ-4 until a Mac with a profile can check it; "method" after place-named methods only (CB-18); CB-10 scheduled as its own task.
- **No new Swift files under `Chronobar/`:** the Xcode project lists its files and only six of its lines could change, so `Bundle.isAppBundle` lives in `ReleasesService.swift` and the logger in `PersistenceService.swift`.
- **`isSamePlace(identifier:label:)`:** `AddLocationView` checks a place before it exists, so `SavedTimeZone` gained this form, and `isSamePlace(as:)` forwards to it: one comparison, no throwaway zones.
- **A failed decode (CB-20, new):** the app reads it as no locations, starts from the default places and saves them at once, over the person's unreadable data. Not changed (the spec said so); a test records it, and CB-20 holds the one-line fix.
- **The "cut-off" CB-18 expected at 460 points does not happen** in English with a 12-hour clock: London's evening line shows "Moonsighting Committee" whole. The new narrow evening screenshot shows it.
- **No-break spaces in the spoken text too:** VoiceOver reads them as spaces, and one rule for the whole list is simpler than two.
- **gstack:** see Review pass.

## Review pass (same session)
- **Design (super-designer, Review mode)** on the 10 changed screenshots: 0 High, 0 Medium, 3 Low, all left open by design (the mixed "Dubai method" / "Umm al-Qura" wording is the decision; about 8 points to spare on London's evening line at 460; the "Now" row wraps with its date whole).
- **Reuse review:** PASS, 0 blocking, 2 notes (the title-timer test restates the former formula as its reference, on purpose; the app-side zone calendars predate this task).

## Evidence
- `scripts/test.sh`: before, 178 tests in 17 suites passed (171 run, 7 skipped); after, **188 tests in 17 suites passed (181 run, 7 skipped)**.
- `swift build` from a fresh scratch path: 0 warnings before, 0 after. The test build's warnings went from three kinds to two (the two `@Test` macro isolation warnings are gone; the one about `PrayerTimesTests.on` was there before).
- `scripts/build-app.sh`: 2.0.0 (arm64, x86_64); `codesign --verify --deep --strict` OK; entitlements: `com.apple.security.app-sandbox` only.
- `scripts/measure.sh`, two runs of 120 s: peak footprint 14.1 and 14.3 MB (target ≤ 60 MB); 0 idle wake-ups (target ≤ 1 a minute); CPU 0.03% and 0.01% by `ps`, 0.1% by `top`, but **0.125% and 0.133% from CPU time used, over the 0.1% target**. Session 05 measured 0.092% the same way. No change here adds idle work (the formatters are made as often as before; the title timer fires at the same moment, which a test checks), so this looks like machine noise; it was not proved by measuring `main` again, because launching `main`'s build could write the person's settings (CB-19 is the bug that does that).
- Launch checks leave the person's settings alone: the container's preferences file had SHA-256 `e1a1d58c…036352` and the same modification time (6 Dec 19:58:10) before and after each `scripts/measure.sh` run. Its contents were never printed.
- `git diff origin/main -- Chronobar/Vendor/Adhan`: empty.
- Security review (zeroe-agentic checklist): PASS, 0 blocking. gstack `/review`: no blocking findings. `/qa`: not run, it tests web pages and cannot drive a native app; the QA evidence is the tests, the snapshots and the measurement above.

## Known gaps / still open
- **An Xcode build was not checked** (CB-16): this Mac has only the Command Line Tools.
- **Not seen in the running app** beyond `scripts/measure.sh`'s launch: CB-9 carries the walk.
- **CB-20** (an unreadable save is overwritten at launch) is open.
- **Idle CPU from CPU time** measured 0.125% and 0.133%, over the 0.1% target (see Evidence); the other figures are within target.

## What's next
The coordinator's review and merge of this pull request; then CB-10 (Undo on Remove), which the coordinator scheduled as its own task, and CB-20 at the coordinator's call.
