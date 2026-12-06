# Chronobar — Open Items Ledger

The settled work queue: deferred scope, hardening, open questions, and forward
records future sessions must know. IDs are stable (`CB-#` work, `OQ-#` open
questions); items move from **Open** to the **Resolved (carried for trail)** section
but keep their ID and a one-line resolution. `CB-1` to `CB-6` are the PRD's tasks 1 to 6
(`docs/2026-12-06-prd-chronobar-2.md`, "Tasks, in order"), so the number matches the task.

**Related:** `docs/CHRONOBAR_BUILD_STATUS.md` (scoreboard) ·
`CHRONOBAR_VARIANCE_LOG.md` (what diverged) · `CHRONOBAR-OVERVIEW.md` (frame) ·
`docs/briefs/` (per-session intent + close-out).

**Last reconciled:** 7 December 2026 (session 11).

---

## Open — in the PRD's order

### CB-9 — Drive the Chronobar window by keyboard in the real app  · severity: medium
Task 3 covers Tab, Return (rename), Delete, the arrow keys, ⌥⌘↑/↓ and ⌘N in code and unit tests only; a person has not yet tried them in the running app, and nobody has confirmed at UI level that `TimelineView` starts ticking again after "Now" is pressed (the schedule and `isUsingNow` are tested). Task 4 adds two more to the walk: **Delete and Backspace while a name is being edited must edit the text and leave the location in the list** (the guard `locationToRemove` is unit-tested, but whether macOS even sends Delete to the list while the field has focus is unchecked), and the Coming changes section scrolls with the list and wraps at the 460-wide minimum. Someone with the app open walks the list in the pull request's manual checklist; if a key does nothing, that is a defect to log. Task 5 adds: **with "Show prayer times" on in Settings, each card shows six times with the next marked and the countdown moves on at the minute; each panel row shows its next prayer; a bare zone says "Add a city to see prayer times"; the settings survive a restart.** These were checked by tests and offscreen screenshots only. CB-15 adds: **under "Automatic (by country)" each card names its method at the end of the prayer line (Makkah "Umm al-Qura", Toronto "Moonsighting Committee"), picking one method in Settings removes the names and moves every card to that method, and VoiceOver reads "Calculation method: …" on the card.** Session 06 adds: **the Dubai card says "Dubai method" (Makkah still "Umm al-Qura", Toronto "Moonsighting Committee") with the tooltip and VoiceOver "Calculation method: Dubai"; a wrapped Coming changes line never splits a date; and a launch with prayer settings saved leaves `chronobar.prayer.*` as they were until a setting is changed.** Session 07 adds: **in the real app (the one in `/Applications` or `dist/`, not a renamed copy), remove a location, then check that ⌘Z, the Undo control and ⇧⌘Z behave as they did in session 07's renamed copy, and that VoiceOver says "Removed <name>. Command-Z to undo." and reads the button as "Undo remove <name>".** Session 07 checked these in a renamed copy, driven by accessibility actions, not by a person's keyboard.
**Trigger:** the person who merges PR #10, or any later task that has a way to open the menu bar panel from a script. (PRs #5 to #9 are merged; the trigger moved to the newest pull request.)

### CB-21 — A notice in the window when the saved list could not be read  · severity: low
Session 08 (CB-20) keeps a save that could not be read in `chronobar.savedZones.unreadable` (the first) and `chronobar.savedZones.unreadable.latest` (the latest different one), shows the default places and says nothing on screen; nothing reads the copies back. Add a short notice in the Chronobar window that says the saved list could not be read and that the old data is kept. When both copies exist, the notice offers both. No screen was built in session 08, by the coordinator's decision 32 (Fasi can change it).
**Trigger:** at the coordinator's call.

### CB-22 — Undo on remove: review notes from PR #10  · severity: low
From the review of PR #10 (merged as `407523c`). Not fixed in session 08, by the coordinator's call.
1. A rename that is cancelled still ends the Undo offer: stop clearing the offer in `startRenaming`; the visible-offer and `canUndo` guards already cover it.
2. ⌘Z does not select the location it brings back, so the next Delete hits the neighbour.
3. The Undo button is a 22-point bordered button, smaller than the action bar's 40 by 32 targets.
4. An Undo click that finds a different top of the undo stack clears the offer with no message.
5. The test comment at `UndoRemoveTests.swift:223` promises more cases than it checks.
**Trigger:** at the coordinator's call.

### CB-23 — Make GitHub enforce the release steps, and pin the release tag  · severity: medium
From session 10's review of the new release steps (`docs/release-checklist.md` steps 2, 3 and 8). (1) Nothing on GitHub enforces step 2: `prod` and `main` have no branch protection or ruleset, and squash and rebase merges are allowed, so "wait for the checks", "merge commit only" and "agents never merge into `prod`" rest on people following the page; anyone with a write token can update `prod`. Fasi decides whether to add a `prod` ruleset that requires "Test, build and check the app", allows only merge commits and limits who merges. (2) Step 8's `gh release create --target prod` tags whatever `prod` is when the release is published, which can be days after step 3's build; record `git rev-parse HEAD` in step 3 and pass that commit to `--target`. Session 10 could not change step 8 (the spec kept the other steps). (3) Whether `gh pr checks --watch` waits when no check is registered yet is unchecked; see it at the first release. (4) Steps 4 to 6 still put `#` comments after commands; pasted into zsh (the Mac's shell, `interactivecomments` off by default) they fail or pass the comment on as arguments. Session 10 removed them from steps 2 and 3 only. (5) A person could merge from the command line with `gh pr merge <n> --merge --match-head-commit <commit>`, so the head check and the merge are one step; not added, because a local hook stops agents from even reading that command's help to confirm the flag.
**Trigger:** Fasi's call, before the first 2.0.0 release.

### CB-24 — Release checklist: review notes from PR #13  · severity: low
From the review of PR #13 (session 10's release steps, `docs/release-checklist.md`). Not fixed in session 11, which only records them.
1. Step 2's sentence that `prod` "changes only through a pull request … that a person opens and merges" claims more than GitHub enforces today: `prod` has no branch protection or ruleset (CB-23 (1)), so the sentence states the rule, not a guarantee.
2. Step 3's `git rev-parse HEAD^2` is unquoted. zsh, the Mac's shell, reads `^` as a glob character when `extendedglob` is on, so quote it (`'HEAD^2'`).
3. Step 3's clean-tree check (`git status … -- Chronobar Package.swift scripts`) skips `Tests/`, which `scripts/test.sh` builds and runs, so a local test file could change what step 3's test run proves.
4. Step 8 tags `prod` as it is when the release is published, not the commit step 3 built. This is the same as CB-23 (2).
5. The web steps in step 2 give the pull request title in the wrong order: they say to **Create pull request** "and give it the same title", but on GitHub the title is typed before the button is pressed. (GitHub's compare page has two **Create pull request** buttons, one that opens the form and one that sends it, so a person should check the wording against the page before changing it.)
6. The older deploy runbook (`docs/deploy/deploy_runbook.md`) now disagrees with the checklist: it still says there is no `prod` yet and that the release checklist is "not here yet".
7. One fact (that releases go through a pull request from `main` into `prod`, by the decision of 7 December 2026) is repeated in many places: the checklist, VAR-5, the scoreboard, the open items and session 10's records. A later change has to find them all.
**Trigger:** at the coordinator's call.

### OQ-4 — Can a launch argument override a value a profile forces?  · open question
Chronobar reads a managed key only when `objectIsForced(forKey:)` is true, then takes its value from `UserDefaults`. If the argument domain comes before the managed one, `open -a Chronobar --args -PrayerMethod tehran` would show a different value than the profile's, on that launch only. Only the Mac's own user can do this, and the profile is not changed. Found by the adversarial review in session 04; not checkable without a profile installed. If it does override, read the forced value from the managed source (`CFPreferencesCopyAppValue` against it, or compare with the argument domain).
Decided by the coordinator, 6 December 2026 (Zeroe decision 32): no code change until a Mac with a configuration profile can check it. Only the Mac's own user can do this, for one launch, and the profile is not changed. Owner: whoever first has a Mac with a profile. To undo: build the managed-source read now.
**Owner decision:** whoever has a Mac with a configuration profile; Fasi decides whether it matters.

---

## Resolved (carried for the resolution trail)

### CB-8 — The checklist test — RESOLVED (7 December 2026, session 11: missed)
Does gstack's `/review` and `/qa` follow Zeroe's checklists when `CLAUDE.md` names them? No. On a throwaway branch that was never pushed, `/review` (gstack 1.107.0.0) reported a planted breach of security-review item 4: the full name and saved places written to the system log in public. It never read, named or applied the security-review checklist. The catch came from its general adversarial pass, and its security specialist does not run on small diffs. `/qa` reported the acceptance criterion the change failed, but only because the task file was in the diff. It never used qa-review's method or report format. Neither skill mentions `CLAUDE.md`'s review line. Run once by a worker on a throwaway branch, at the coordinator's spec, not on a real worker pull request as first planned; the worker knew the plants, and the record lists the limits. Record: `docs/2026-12-07-checklist-test.md`. Left open: whether workers switch to Zeroe's own security-review and qa-review skills for their self-check. That changes rules files, so the coordinator decides it.

### CB-7 — The pull request that adds the loop's rules files — RESOLVED (merged 6 December 2026, PR #12, `9fb9bf3`)
Built in session 09: `CLAUDE.md` (orca-setup's project template of 6 December 2026, with the Ledger section from PR #3), `hooks/pre-push` refusing pushes to `main` and `prod`, the pull request template and `.github/workflows/2026-12-06-checks.yml`. Fasi merged it, because it changes the rules. Recorded as done in session 10. Left open: no branch protection on GitHub yet; the release checklist's direct push to `prod` (VAR-5) is changed in session 10.

### CB-20 — A save that cannot be read is overwritten by the default places at the next launch — RESOLVED (merged 6 December 2026, PR #11, `2262c22`)
Fixed in session 08 (BUG-6). `PersistenceService.loadZones` returns `ZonesLoad`: saved, nothing saved, or unreadable (data that does not decode, or a value that is not data). On "unreadable" it first copies the value as it was to `chronobar.savedZones.unreadable`, or, when that holds a different value, to `chronobar.savedZones.unreadable.latest`, replacing an earlier one there; a value equal to either copy is not copied again, so at most two copies are kept (the coordinator's decision in session 08). `AppState` then shows the default places and saves nothing at launch; the list is saved only when the person changes it. `PersistenceService.log` is private, and its lines name no place or coordinates. `AppStateTests.unreadableSaveIsKeptAtLaunch` replaces `unreadableSaveIsOverwrittenAtLaunch`. The notice on screen is CB-21. Left open: see the session 08 close-out's gaps.

### CB-10 — Undo on Remove in the Chronobar window — RESOLVED (merged 6 December 2026, PR #10, `407523c`)
Built in session 07. Removing a location registers "Undo Remove <name>" with the window's undo manager. ⌘Z, or the "Undo" control that appears in the action bar, puts it back in the same place with its name, coordinates, country and base, and saves it. ⇧⌘Z removes it again. SwiftUI's hidden Edit menu already sends ⌘Z to the window in this menu bar app, so no change was needed for that. The control shows until the next change to the list, a rename or the window closing, with no timer. Its accessibility label is "Undo remove <name>". Managed locations cannot be removed and have no undo. A place added again in between is left alone. A removed base gets the flag back only if no other base was chosen since (before this change, a removed base left no location marked, and the first saved one stood in). Undo lives in memory and does not survive quitting. Left open: ⌘Z does not select the location it brings back (the button does); the redo name can lag after a rename; CB-9 carries the walk in the real app.

### CB-11 — Small cleanups after the daylight-saving view — RESOLVED (merged 6 December 2026, PR #9, `1f3ce27`)
From the design review and the reuse review of task 4. Done in session 06: (1) kept "UTC" (decision below); (2) the Coming changes list joins each date's day, month and year with no-break spaces (`DaylightSavingWording.listDate`), so "until 7 / Nov 2027" cannot happen, and the tests expect `\u{00A0}`; (3) `TimeConversionResult.isDaylightSaving` removed, the one test that read it reads `DaylightSavingService`; (4) `AppState.titleTimerDelay` takes the next change from `DaylightSavingService.status(forIdentifier:at:)`, and a test shows it fires at the same moment as the former Foundation call.
(1) Decided by the coordinator, 6 December 2026 (Zeroe decision 32): keep "UTC". The cards and the panel already say "UTC", and it is the usual way to write a zero offset. To undo: change `OffsetWording` and both screens' tests.

### CB-13 — One short-time formatter for a zone — RESOLVED (merged 6 December 2026, PR #9, `1f3ce27`)
`TimeZoneService.shortTimeFormatter(in:)` builds it; `TimeZoneService.convert`, `PrayerWording.time` and `TestSupport.hourAndMinute` use it. The text shown is unchanged.

### CB-14 — One zone-calendar builder for the tests — RESOLVED (merged 6 December 2026, PR #9, `1f3ce27`)
`TestSupport.calendar(_:)` (with `TestSupport.local(...)` built on it) replaces `PrayerTimesTests.local`, `RefreshScheduleTests.calendar(_:)` and the builder in `TestSupport.hourAndMinute`.

### CB-16 — The Xcode project asks for location, calendars and user-selected files — RESOLVED (merged 6 December 2026, PR #9, `1f3ce27`)
In both build configurations `ENABLE_RESOURCE_ACCESS_LOCATION` and `ENABLE_RESOURCE_ACCESS_CALENDARS` are `NO` and `ENABLE_USER_SELECTED_FILES` is gone (six lines, nothing else in the project). `docs/privacy.md`'s Xcode paragraph says so. An Xcode build's entitlements are still unchecked: this Mac has no Xcode.

### CB-17 — Reuse notes from PR #7's review — RESOLVED (merged 6 December 2026, PR #9, `1f3ce27`)
`AppState.isSaved(identifier:label:)` on `SavedTimeZone.isSamePlace` (used by `addZone` and `AddLocationView.isAdded`); the managed-first rule is `AppState.canEdit` and `AppState.canMove(from:to:)`, used by the window and by `moveZones`, `removeZones` and `updateLabel`; `AppState.defaultLabel` removed; `SnapshotTests` uses `TestSupport.repositoryRoot`; `Bundle.isAppBundle` is the one bundle check.

### CB-18 — A card's method can read like its place name — RESOLVED (merged 6 December 2026, PR #9, `1f3ce27`)
`PrayerWording.cardMethod` adds "method" after the eight methods named after a place (`PrayerWording.placeNamedMethods`): "Dubai method", "Karachi method", "Kuwait method", "Qatar method", "Singapore method", "Tehran method", "Turkey method", "Egyptian method". Every other name stays bare. The tooltip and VoiceOver still say "Calculation method: <name>". At 460 points no card is cut off, London's evening line included (`window-prayer-evening-narrow`).
Decided by the coordinator, 6 December 2026 (Zeroe decision 32): add "method" only after a method name that is also a place name, such as "Dubai method"; long names stay bare, so nothing is cut off at the minimum width. To undo: change the rule in `Chronobar/Models/PrayerWording.swift` (`placeNamedMethods` and `cardMethod`).

### CB-19 — A launch saves the prayer settings, though AppState's comment says it does not — RESOLVED (merged 6 December 2026, PR #9, `1f3ce27`)
`AppState.init` sets the loaded prayer settings with `isApplyingLaunchSettings` on, and `prayerSettingsDidChange` saves nothing while it is; a test shows a launch writes no prayer key, whatever was saved. The next change the person makes saves `chronobar.prayer.methodChoice` and removes task 5's `chronobar.prayer.method`.

### OQ-2 — Is Chronobar for Zeroe staff only, or also for clients? — RESOLVED (the coordinator, 6 December 2026)
Decided by the coordinator, 6 December 2026 (Zeroe decision 32): built for Zeroe staff for now. Nothing built changes. The privacy statement and release checklist stay written so a wider audience could read them. To undo: if clients are in, widen those two documents and the managed-settings story.

### CB-15 — Prayer method defaults by country — RESOLVED (merged 6 December 2026)
Merged as PR #8, merge commit `ba87de5` (seen on `main` in session 06). Built in session 05 and opened as PR #8, "feat(prayer): default the calculation method by country". "Automatic (by country)" is the default; one table (`PrayerMethodByCountry`, and `docs/research/2026-12-06-prayer-method-by-country.md`) gives every city-list country a method from Adhan's own descriptions, Muslim World League where Adhan names none, and lists the unclear countries (the rest of North America, Puerto Rico, Guam). A picked method applies to every location; IT's `PrayerMethod` wins and locks, and accepts `automatic`. A location with no country takes the city list's when its name and zone match. Each window card names its method under Automatic. The method is saved under `chronobar.prayer.methodChoice`; task 5's `chronobar.prayer.method` is read only while that is missing, with `muslimWorldLeague` read as Automatic and any other pick kept (a deliberate Muslim World League pick then cannot be told from the old default). The README's Roadmap still shows CB-15 unticked (that line was outside this task's file list). Left open: CB-18 (method wording on a card; resolved in session 06), CB-19 (launch save; resolved in session 06), CB-9 (seen live). Scoreboard: Current.

### CB-6 — Ready for companies (F6) — RESOLVED (merged 6 December 2026)
Merged as PR #7, merge commit `9951952` (seen on `main` in session 05). Built in session 04 and opened as PR #7, "feat(enterprise): managed settings, privacy and release docs". Managed settings by configuration profile (`ManagedLocations`, `BaseLocation`, `PrayerLayerEnabled`, `PrayerMethod`, `AsrMethod`; locked in the app; the person's own values come back when the profile goes) with `docs/managed-settings.mobileconfig`; `docs/privacy.md`; `docs/release-checklist.md`; README (temporary `xattr` workaround, updates, managed settings, privacy, accessibility, roadmap: VAR-1, VAR-2, VAR-3); version 2.0.0; accessibility labels checked and filled; the PRD's F4 line (VAR-4) and F6 line; Check for Updates… (opens the releases page, no network); only the five prayers as next (OQ-3). Left open: CB-9 (seen live), CB-15 (method by country; built in session 05), CB-16 (Xcode project settings), CB-17 (reuse notes), OQ-4 (launch argument). Scoreboard: Current.

### CB-12 — Silence SwiftPM's "unhandled files" warning for the vendored Adhan — RESOLVED (merged 6 December 2026, PR #7, `9951952`)
`Vendor/Adhan/LICENSE` and `Vendor/Adhan/VENDOR.md` added to the Chronobar target's `exclude` in `Package.swift` in session 04; `swift build` reports no unhandled files.

### OQ-3 — Should Sunrise count as the "next prayer"? — RESOLVED (Fasi, 6 December 2026; built and merged in PR #7, `9951952`)
Fasi's decision: only the five prayers count. Built in session 04: `PrayerTimesService.outlook` skips Sunrise, so between Fajr and sunrise the next is Dhuhr; tested at that point, just before Fajr and at the sunrise minute; the prayer screenshots regenerated. Nothing was added to the PRD for it.

### OQ-1 — Should the prayer method default by country? — RESOLVED (Fasi, 6 December 2026)
Fasi's decision: yes. Each location's method defaults by its country unless the person picks one or IT sets `PrayerMethod`. To be built as CB-15; the PRD's first open question in section 7 says decided, CB-15.

### CB-1 — Build, test and screenshot from the command line (F1, with baseline tests for F7) — RESOLVED (merged 6 December 2026)
Merged as PR #1, "build: add a command-line build, tests and screenshots", merge commit `bdb4beb` (`bdb4bebf39c92ae0fb3807f3bf03d9218dcf8918`). Adds `scripts/test.sh`, `scripts/build-app.sh`, `scripts/snapshots.sh`, the Swift package and the baseline tests. Resolved means merged; it is not in a release (scoreboard: Current).

### CB-5 — Prayer times layer (F5) — RESOLVED (merged 6 December 2026)
Merged as PR #6, merge commit `a650dfd` (seen on `main` in session 04). Built in session 03 and opened as PR #6, "feat(prayer): add a prayer times layer per location". Adhan vendored at `2afede7` (MIT) under `Chronobar/Vendor/Adhan/`; "Show prayer times" (off), twelve methods (Muslim World League default), Standard or Hanafi Asr, saved across restarts; today's six times, the next marked and the time left on each window card; the next prayer in each panel row; "Add a city to see prayer times" for a bare zone; times worked out once per place per day, no new timer; three Adhan reference cases match to the minute; screenshots; super-designer Build and Ship gate. Left open: CB-9 (seen live), CB-12 (SwiftPM warning; resolved in session 04), OQ-3 (Sunrise as next; resolved in session 04). Scoreboard: Current (merged, not in a release).

### CB-4 — Daylight-saving view (F4) — RESOLVED (merged 6 December 2026)
Merged as PR #5, merge commit `2e29ab2` (seen on `main` in session 03). Built in session 02 (the session spanned a handoff) and opened as PR #5, "feat(dst): show daylight-saving changes and shifting gaps". A no-UI service (`DaylightSavingService`) on Foundation's `TimeZone`, the shared `OffsetWording`, the card text ("DST on until", "DST starts", "No daylight saving"), a "Coming changes" section for the next 12 months, a 7-day marker in the panel, Delete guarded while a name is edited, the `../x` zone-search test, Coming changes screenshots, and the design review (Review mode). Left open: CB-9 (live keyboard and window check), CB-11 (small cleanups), VAR-4 (the PRD's test wording). Scoreboard: Current (merged, not in a release).

### CB-3 — World clock window (F3) — RESOLVED (merged 6 December 2026)
Merged as PR #4, "feat(window): add a world clock window like Apple's Clock", merge commit `7ef5030`. 195 cities with country and coordinates, one "Chronobar" window (add, remove, rename, reorder, set base), "Open Chronobar" in the panel, accessibility labels, window snapshots, the task 2 carry-overs (`MinuteTimelineSchedule`, the close-observer guard in `openSettings` and the window, a "back to live" test). Left open: CB-9 (live keyboard check), CB-10 (Undo on Remove). Scoreboard: Current (merged, not in a release).

### CB-2 — Light on resources (F2) — RESOLVED (merged 6 December 2026)
Merged as PR #2, "perf: idle with almost no CPU or memory", merge commit `c914bd5` (`c914bd55ab402452aaa3d2a59f08e82519200358`). Adds `scripts/measure.sh`, the minute-boundary refresh and the stable row ids. Resolved means merged; it is not in a release (scoreboard: Current).
