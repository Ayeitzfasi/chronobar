# BRIEF — Session 05: prayer method by country (CB-15)

**Type:** intent · **Date:** 2026-12-06 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec for CB-15 (PRD F5 and F6), which carries out Fasi's decision on OQ-1 ("Default by country now", 6 Dec). This brief restates it. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it. The session also marks session 04's nodes Current and CB-6, CB-12 and OQ-3 merged, since PR #7 merged at 9951952.

## Goal
Each location's prayer times use its country's usual calculation method, unless the person picks one method or IT sets one.

## Scope
- **One country-to-method table**, covering every country in `CityTimeZoneMap`, using only the methods `PrayerSettings.methods` offers, each row taken from Adhan's own documentation (its README's methods guide and the comments in `Chronobar/Vendor/Adhan/`). Muslim World League where Adhan names no country; unclear countries get Muslim World League and are listed. The same table, with sources, in `docs/research/2026-12-06-prayer-method-by-country.md`, indexed in `docs/research/README.md`.
- **Settings:** "Automatic (by country)" is the new default. A picked method still applies to every location. A person's earlier pick is kept; a default the app saved without the person choosing is read as Automatic. Asr unchanged.
- **Managed settings:** `PrayerMethod` still wins and is locked; `automatic` is accepted too, through `ManagedSettings.merged(zones:prayer:)` and `CalculationMethod.init(savedValue:)`.
- **Locations with no country:** the city list's country when the name and zone match, else Muslim World League.
- **Show the method in use** on each window card's prayer line under Automatic, in the secondary style, with an accessibility label. The menu bar panel stays as it is.
- **Docs:** README prayer note, PRD F5 method bullet, `docs/privacy.md` (where the country comes from; the `replacesOwnLocation` line from task 6's last review).
- **Screenshots** whose prayer lines change, regenerated with `scripts/snapshots.sh`, then a super-designer Review pass.

## Constraints
- Touch only the Swift files under `Chronobar/` this needs (never `Chronobar/Vendor/Adhan/`), `Tests/`, `docs/screenshots/`, `docs/research/`, the PRD's F5 method bullet, `docs/privacy.md`, `docs/managed-settings.mobileconfig` (comments only), README's prayer times note, and the Ledger files.
- Leave CB-9, CB-10, CB-11, CB-13, CB-14, CB-16, CB-17, OQ-2 and OQ-4 alone.
- Write files with the Write and Edit tools; delete nothing; no installs; never quit a process I did not start.
- Stop at the open pull request. Never merge, release, tag or deploy.

## Done criteria
- `scripts/test.sh` passes and nothing that passed fails; before 163 tests in 16 suites (156 run, 7 skipped), after given. New tests with fixed dates: Makkah under Automatic matches Adhan's Makkah-UmmAlQura fixture to the minute; four other rows; a country in no row and a bare zone get Muslim World League; a picked method and a managed method (and managed `automatic`) override; an older saved method is kept or read as Automatic.
- `scripts/build-app.sh`, `codesign --verify --deep --strict`, entitlements show only the sandbox; `scripts/measure.sh` with the prayer layer on stays within task 2's targets; `git diff origin/main -- Chronobar/Vendor/Adhan` empty; launch once with `open -n`, quit only that PID.
- Reuse review, build-check, review with the security checklist, `/ledger close`, then the pull request "feat(prayer): default the calculation method by country".
