# Chronobar — Deploy Runbook

> Operational procedures: how to build, release, roll back, and troubleshoot.
> Reconciled on `close` whenever deploy or infra reality changes. Keep it true — a stale
> runbook is worse than none.

**Last updated:** 6 December 2026.

Chronobar is a desktop app. There is no server, no database and no `prod` environment yet (creating `prod` is Fasi's, per the PRD). "Deploy" means a GitHub release that a person installs from. Workers never publish a release (Contract amendment of 6 December 2026).

## Environments

| Env | Where | Notes |
|---|---|---|
| Local build | `dist/` in a checkout, made by `scripts/build-app.sh` | Ad hoc signed, App Sandbox on, no network access. Not published. `dist/` is git-ignored. |
| Release | GitHub releases of `Ayeitzfasi/chronobar` | Latest is v1.0.0 (`Chronobar.dmg`, 14 April 2026). Fasi publishes. |

## Deploy

Person-only. A worker stops at the open pull request.

1. Merge the work into `main` (the coordinator merges worker pull requests; Fasi merges rules-file pull requests).
2. `scripts/test.sh` passes.
3. `scripts/build-app.sh` writes `dist/Chronobar.app` and `dist/Chronobar-2.0.0.zip`.
4. Sign with a Developer ID, notarise and publish, following `docs/release-checklist.md` (written by CB-6, not here yet).

**Pre-deploy checks:** tests green; `codesign --verify --deep --strict dist/Chronobar.app` passes; version is 2.0.0 everywhere; the README's `xattr` workaround is kept only until the app is notarised.

## Access live state

- **Host / box:** none.
- **App / image:** `gh release list` shows the published releases; `gh release view <tag>` shows one.
- **DB:** none. Saved zones are in each Mac's user defaults.
- **Logs / dashboards:** none. The app sends nothing anywhere (no network entitlement).

## Roll back

A release is rolled back by a person: mark the bad release as a pre-release or delete it on GitHub so `releases/latest` points at the last good one. Deleting a release is destructive, so confirm first (see the Contract). People who already installed keep what they have; there is no automatic update.

## Troubleshoot

- **`scripts/build-app.sh` fails** → read the first `swift build` error; with only the Command Line Tools there is no Xcode, so the script uses Swift Package Manager and makes the icon with `iconutil`.
- **Swift Testing cannot be found** → use `scripts/test.sh`, which adds the Command Line Tools framework flags; plain `swift test` does not find them.
- **macOS says the app is damaged or from an unidentified developer** → the app is not notarised yet; the README's `xattr -cr` step clears the quarantine flag.
