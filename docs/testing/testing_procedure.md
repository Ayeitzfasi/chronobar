# Chronobar — Testing Procedure

> How to run the tests, what harnesses exist, and what pass/fail means. Fairly static;
> refresh when the test setup changes.

**Last updated:** 6 December 2026 (session 04).

## How to run

```bash
scripts/test.sh                              # the full suite; exits non-zero if any test fails
scripts/test.sh --filter AppStateTests       # extra arguments go to `swift test`
```

Xcode is not installed on the Zeroe Mac, only the Command Line Tools. `scripts/test.sh` adds the Command Line Tools framework flags that Swift Testing (`import Testing`) needs; plain `swift test` will not find them. XCTest is not available.

## Harnesses

| Harness | Scope | How to run |
|---|---|---|
| Swift Testing suites in `Tests/ChronobarTests/` | Unit tests of `AppState`, time conversion, default zones, the refresh schedule, the menu bar title, memory growth across redraws, loading zones saved by 1.0 (`Fixtures/v1-saved-zones.json`), the city list (`CityListTests`: at least 150 cities, longitude against zone) the Chronobar window (`WorldClockWindowTests`: labels, conversion facts, persistence, "back to live", `SingleWindow`), and the prayer times layer (`PrayerTimesTests`: three of Adhan's reference files in `Fixtures/`, copied unchanged and named in `Fixtures/ADHAN-SOURCE.md`, matched to the minute; the next prayer after Isha; Sunrise never the next; no coordinates; settings defaults and persistence; once per place per day), managed settings (`ManagedSettingsTests`: a configuration profile's values as plain dictionaries through an in-memory store that reports them as forced, the merge, the locks, removal and the sample profile in `docs/`; no profile is installed) and Check for Updates (`ReleasesServiceTests`: the address, the opener replaced so no browser opens, the version from the bundle) | `scripts/test.sh` |
| Real-window memory tests | Open the Chronobar and settings windows many times and check there is one, and that closing frees it. Skipped unless `MEMORY_PROBE=1` | `MEMORY_PROBE=1 scripts/test.sh --filter MemoryGrowthTests` |
| Screenshots | PNGs of the menu bar panel, the Chronobar window (with its empty state, add sheet, Coming changes and prayer times) and the settings view, light and dark, in `docs/screenshots/` (needs no screen recording permission) | `scripts/snapshots.sh` |
| Idle measurement | Average CPU, physical footprint and wake-ups of an idle app | `scripts/measure.sh [path-to-app]` (launches the app and samples it for about two minutes). It launches with the saved settings. To measure with the prayer layer on without changing anyone's saved settings, launch with the argument `-chronobar.prayer.enabled YES` (session 03 used a scratch copy of the script that adds it to `open -n` and matches the PID by the full command) |
| Live verification | Proves a release against the real target | Not set up. The real target is a published release installed on a Mac; there is none for 2.0 yet. |

## Pass / fail criteria

- Green means `scripts/test.sh` exits 0. On 6 December 2026, on the task 6 branch: 161 tests in 16 suites pass (154 run, 7 skipped: the ones gated by `SNAPSHOTS=1`, `MEMORY_PROBE=1` or the real-window gate). Before task 6: 133 tests in 14 suites (126 run, 7 skipped). Task 5's branch at first: 131 tests in 14 suites (124 run, 7 skipped). Before task 5: 116 tests in 13 suites (110 run, 6 skipped). Before task 4: 85 tests in 11 suites (80 run, 5 skipped). Before task 3: 55 tests in 9 suites (51 run, 4 skipped).
- Keyboard use of the Chronobar window (Return, Delete, arrows, ⌥⌘↑/↓, ⌘N) is checked in code and by unit tests; a live check in the running app is still a manual step (CB-9).
- `scripts/measure.sh` reports average CPU at or below 0.1% and a physical footprint at or below 60 MB after 2 minutes idle (PRD F2).
- A node reaches `Live` on the scoreboard only when a published release has been installed and checked. Passing tests and a merged pull request make it `Current`.

## Adding a test

Tests live in `Tests/ChronobarTests/`, use Swift Testing (`@Test`, `#expect`), and share helpers in `TestSupport.swift`. Use an in-memory store so a test run writes nothing outside the repo. Search the existing suites for a helper before writing a new one. A change is done when its acceptance criteria from the PRD each have a passing test, or a named reason why they cannot (for example the accessibility labels, which the QA reviewer checks in the code).
