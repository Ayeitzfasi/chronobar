# BRIEF — Session 04: ready for companies (CB-6)

**Type:** intent · **Date:** 2026-12-06 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec for Chronobar task 6 (PRD F6). This brief restates it. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it. The session also resolves CB-12 (the SwiftPM warning) and VAR-4 (the PRD's F4 test line), and the README rewrite closes VAR-1, VAR-2 and VAR-3.

## Goal
Make Chronobar something a company's IT team can roll out to staff, preset, and trust with their data: managed settings by configuration profile, a privacy statement, a release checklist, a README that covers it, and version 2.0.0 everywhere.

## Scope
- **Managed settings:** IT sets `ManagedLocations`, `BaseLocation`, `PrayerLayerEnabled`, `PrayerMethod` and `AsrMethod` for `com.chronobar.app`. One function merges managed values over the user's; managed values win, locked items show a lock and cannot be edited. Reuse `PersistenceService`, `PrayerSettings` and `AppState`. Tested with plain dictionaries; no profile is installed on this Mac.
- **`docs/managed-settings.mobileconfig`:** a sample that presets four locations and the prayer layer, placeholder UUIDs, organisation "Example Co"; passes `plutil -lint`.
- **`docs/privacy.md`:** no network (how to check with `codesign -d --entitlements -`), no analytics, no location services, settings only in the sandbox container; the prayer settings named as sensitive (special-category data under GDPR), never leaving the Mac (security note 2 on PR #6).
- **`docs/release-checklist.md`:** person-only steps: merge main into prod, build, Developer ID sign, notarise and staple, DMG, GitHub release from prod, and check upstream Adhan for security fixes before each release (security note 1 on PR #6). Command names checked against Apple's docs and linked.
- **README:** install with the `xattr` workaround marked temporary until notarised releases exist; Managed settings, Privacy and Accessibility sections; version 2.0.0; Roadmap updated.
- **Version 2.0.0:** `MARKETING_VERSION` in the Xcode project, every occurrence, nothing else there.
- **Accessibility pass:** every button, toggle and text field in the app has a label; fix any missing; list what was checked.
- **PRD line (VAR-4):** the F4 test names both 4-hour periods.
- **CB-12:** `Vendor/Adhan/LICENSE` and `VENDOR.md` in the Chronobar target's `exclude`.

## Constraints
- Touch only the Swift files under `Chronobar/` this needs, `Tests/`, `docs/`, `README.md`, `MARKETING_VERSION` in the Xcode project, the Chronobar target's `exclude` in `Package.swift`, and the Ledger files.
- Leave CB-9, CB-10, CB-11, CB-13 and CB-14 alone.
- Write files with the Write and Edit tools; delete nothing; no installs; never install a profile; never quit a process I did not start. No network entitlement.
- Stop at the open pull request. Never merge, release, tag or deploy.

## Done criteria
- `scripts/test.sh` passes and nothing that passed fails; before 133 tests in 14 suites (126 run, 7 skipped), after given.
- `plutil -lint docs/managed-settings.mobileconfig` OK.
- `scripts/build-app.sh`, `codesign --verify --deep --strict`, entitlements show no network; launch once with `open -n`, quit only that PID.
- `swift build` shows no "unhandled" warning.
- Reuse review, build-check, review with the security checklist, `/ledger close`, then the pull request "feat(enterprise): managed settings, privacy and release docs".
