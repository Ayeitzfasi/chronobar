# Chronobar — Testing Procedure

> How to run the tests, what harnesses exist, and what pass/fail means. Fairly static;
> refresh when the test setup changes.

**Last updated:** 6 December 2026.

## How to run

```bash
scripts/test.sh                              # the full suite; exits non-zero if any test fails
scripts/test.sh --filter AppStateTests       # extra arguments go to `swift test`
```

Xcode is not installed on the Zeroe Mac, only the Command Line Tools. `scripts/test.sh` adds the Command Line Tools framework flags that Swift Testing (`import Testing`) needs; plain `swift test` will not find them. XCTest is not available.

## Harnesses

| Harness | Scope | How to run |
|---|---|---|
| Swift Testing suites in `Tests/ChronobarTests/` | Unit tests of `AppState`, time conversion, default zones, the refresh schedule, the menu bar title, memory growth across redraws, and loading zones saved by 1.0 (`Fixtures/v1-saved-zones.json`) | `scripts/test.sh` |
| Screenshots | PNGs of the menu bar panel and settings views, light and dark, in `docs/screenshots/` (needs no screen recording permission) | `scripts/snapshots.sh` |
| Idle measurement | Average CPU, physical footprint and wake-ups of an idle app | `scripts/measure.sh [path-to-app]` (launches the app and samples it for about two minutes) |
| Live verification | Proves a release against the real target | Not set up. The real target is a published release installed on a Mac; there is none for 2.0 yet. |

## Pass / fail criteria

- Green means `scripts/test.sh` exits 0. On 6 December 2026: 55 tests in 9 suites pass.
- `scripts/measure.sh` reports average CPU at or below 0.1% and a physical footprint at or below 60 MB after 2 minutes idle (PRD F2).
- A node reaches `Live` on the scoreboard only when a published release has been installed and checked. Passing tests and a merged pull request make it `Current`.

## Adding a test

Tests live in `Tests/ChronobarTests/`, use Swift Testing (`@Test`, `#expect`), and share helpers in `TestSupport.swift`. Use an in-memory store so a test run writes nothing outside the repo. Search the existing suites for a helper before writing a new one. A change is done when its acceptance criteria from the PRD each have a passing test, or a named reason why they cannot (for example the accessibility labels, which the QA reviewer checks in the code).
