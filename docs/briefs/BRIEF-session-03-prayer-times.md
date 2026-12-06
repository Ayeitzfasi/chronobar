# BRIEF — Session 03: prayer times layer (CB-5)

**Type:** intent · **Date:** 2026-12-06 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec for Chronobar task 5 (PRD F5). This brief restates it. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it.

## Goal
Show Muslim prayer times for each saved place, worked out on the Mac with no network, from the Adhan library copied into the repo: today's Fajr, Sunrise, Dhuhr, Asr, Maghrib and Isha in the window, and the next prayer in the menu bar panel.

## Scope
- **Vendor Adhan** (batoulapps/adhan-swift, MIT) at commit `2afede7ab48570b41d2429d704ae0b872838a72b`: its `Sources/` unchanged in `Chronobar/Vendor/Adhan/`, with its `LICENSE` and a `VENDOR.md` (source URL, commit, date, "no local changes"). Fetched into a temporary folder outside the repo, which is deleted afterwards. No type of ours may clash with Adhan's names (`Prayer`, `Coordinates`, `PrayerTimes`, `CalculationMethod` and the rest).
- **Settings, saved across restarts:** "Show prayer times" (off by default); calculation method (Muslim World League by default, plus Umm al-Qura, Egyptian, Karachi, North America (ISNA), Dubai, Qatar, Kuwait, Singapore, Turkey, Tehran, Moonsighting Committee); Asr Standard or Hanafi. The high-latitude rule is Adhan's recommended rule for each place.
- **Window, layer on:** each location with coordinates shows today's six times in its own time zone, the next prayer marked, and the time left ("Asr in 1 h 12 min"). A location without coordinates says "Add a city to see prayer times".
- **Panel, layer on:** each row shows only its next prayer and its time, in small secondary text.
- **Cost:** times are worked out once per location per day and when the settings change; the countdown moves only with the existing minute tick. No new timers.
- **Tests:** three of Adhan's reference files copied unchanged into `Tests/ChronobarTests/Fixtures/` with a note naming the source; the app's own prayer service matches every day in them to the minute; the next prayer after Isha is the next day's Fajr; a location without coordinates; the setting defaults.
- **Screenshots** of the window and the panel with the layer on (fixed date; Dubai, Makkah, London, Toronto), light and dark.
- **Design pass:** super-designer, Build mode then Ship gate, applied to native macOS as in task 3; tables in the pull request.

## Constraints
- Touch only `Chronobar/Vendor/Adhan/` (new), the Swift files under `Chronobar/` this needs, `Tests/`, `docs/screenshots/`, `README.md` (Features, and a "Prayer times" note naming Adhan, its licence and the methods), `Package.swift` if the fixtures need it, and the Ledger files.
- Search the repo before writing a type and reuse what exists (`OffsetWording`, `AppState`, `PersistenceService`, `CityTimeZoneMap`, the minute timeline).
- If the pinned commit cannot be fetched, stop and ask; never pick another commit.
- Write files with the Write and Edit tools; delete nothing in the repo; no installs; never quit a process I did not start (the person's own Chronobar may be running). No network entitlement.
- Stop at the open pull request. Never merge.

## Done criteria
- `scripts/test.sh` passes and nothing that passed fails; before and after counts given (before: 116 tests in 13 suites, 110 run and 6 skipped).
- `scripts/build-app.sh` builds `dist/Chronobar.app`; it launches once with `open -n` and only that PID is quit.
- `scripts/measure.sh` with the layer off and on, both within task 2's targets.
- `codesign -d --entitlements -` shows no network entitlement.
- Reuse review, build-check, review with the security checklist, `/ledger close`, then the pull request "feat(prayer): add a prayer times layer per location".
