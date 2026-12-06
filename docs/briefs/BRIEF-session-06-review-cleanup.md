# BRIEF — Session 06: clear the small open items from earlier reviews

**Type:** intent · **Date:** 2026-12-06 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec "Chronobar clean-up: small fixes and reuse notes" (task `task_934c9fbde6e4`). This brief restates it. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it. The coordinator made the product calls in it under Zeroe decision 32 (6 December 2026); Fasi can reverse any of them. The session also marks session 05's node Current and CB-15 merged, since PR #8 merged at `ba87de5`.

## Goal
Clear the small open items earlier reviews left (CB-11, CB-13, CB-14, CB-16, CB-17, CB-18, CB-19 and the PR #8 review notes), so later tasks start from tidy code, with no change a person would notice except the ones the spec names.

## Scope
- **CB-11:** keep "UTC" for a zero offset; no-break spaces inside dates in the Coming changes list; one source for "DST on" (remove `TimeConversionResult.isDaylightSaving`); the title timer takes the next change from `DaylightSavingService`, firing at the same moment.
- **CB-13:** one short-time formatter for a zone, used by `TimeZoneService.convert` and `PrayerWording.time`.
- **CB-14:** one zone-calendar builder in `TestSupport` for the three test copies.
- **CB-16:** the Xcode project's location, calendars and user-selected-files settings off (six lines), and the CB-16 line in `docs/privacy.md`.
- **CB-17:** the five reuse notes from PR #7's review.
- **Persistence:** log encode and decode failures of the saved locations with `Logger` (type and description only); find out what a failed decode leads to, and log a new open item if it can lose saved locations.
- **Pole test:** the coordinate-edge test also works out the prayer outlook at each edge.
- **CB-18:** "<name> method" after a method whose name is a place name, in one place; snapshots checked at the 460-point width, a narrow evening screenshot with "Moonsighting Committee", super-designer Review.
- **CB-19:** a launch writes nothing to the prayer keys.
- **PR #8 notes:** launch checks leave the person's saved settings alone (proved with `shasum` around one `scripts/measure.sh` run); the old `chronobar.prayer.method` key removed once the new one is saved; README `ManagedLocations` row; F5 row; test tidy-ups.
- **Decisions** recorded in `CHRONOBAR_OPEN_ITEMS.md` (CB-11 (1), OQ-2, OQ-4, CB-18, CB-10).

## Constraints
- Touch only the files the spec lists: Swift under `Chronobar/` (never `Chronobar/Vendor/Adhan/`), `Tests/`, the six lines of `project.pbxproj`, two lines of `docs/privacy.md`, README's `ManagedLocations` row, `scripts/measure.sh` / `scripts/build-app.sh` only if needed, Ledger files, `docs/screenshots/` if a screenshot changes, `CHRONOBAR_OPEN_ITEMS.md`.
- No new Swift files under `Chronobar/` (the Xcode project lists its files, and only six of its lines may change).
- Leave CB-9, CB-10 and OQ-4 alone except the lines the spec adds.
- Write files with the Write and Edit tools; delete nothing; no installs; never quit a process I did not start; do not launch the app from `/Applications`.
- Stop at the open pull request. Never merge, release, tag or deploy.

## Done criteria
- `scripts/test.sh`: before 178 tests in 17 suites (171 run, 7 skipped); after given, every test that passed still passes. New tests with fixed dates: no plain space inside a Coming changes date; the title timer fires at the same moment; the pole outlook; "<name> method" for a place-name method and a long name unchanged; a launch writes no prayer key; the old key gone once the new one is saved.
- `scripts/build-app.sh`, `codesign --verify --deep --strict`, entitlements only the sandbox; `swift build` no new warning; `scripts/measure.sh` within task 2's targets, with the container's preferences file unchanged by `shasum`; `git diff origin/main -- Chronobar/Vendor/Adhan` empty.
- Reuse review (adds no copies), build-check, review with the security checklist, `/ledger close`, then the pull request "refactor: clear the small open items from earlier reviews".
