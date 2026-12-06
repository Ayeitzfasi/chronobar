# BRIEF — Session 09: bring the repo into the Zeroe loop (rules files)

**Type:** intent · **Date:** 2026-12-06 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec "Chronobar session 09: bring the repo into the Zeroe loop (rules files)", under Zeroe decisions 23, 24 and 33. This brief restates it. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it. Ledger's usage guard (`npx -y ccusage`) is skipped in the loop because it downloads a package. The pull request changes the rules (`CLAUDE.md`, `hooks/`, a CI workflow), so it goes to Fasi to merge (decision 23).

## Goal
Chronobar has the files every Zeroe project has, so later workers and the coordinator follow the same rules here as everywhere: the setup check `/adopt-repo` will run (decision 33), done by hand.

## Scope
For each item: check whether it is there and set up properly, add only what is missing, overwrite nothing; the pull request lists each as "already there", "added" or "fixed".
- `CLAUDE.md` from orca-setup's `templates/project/CLAUDE.md` (its working rules word for word, its placeholders filled for Chronobar), with the Ledger section from PR #3's "For the CLAUDE.md task", word for word.
- `hooks/pre-push` from the template, refusing pushes to `main` and `prod`.
- `.github/pull_request_template.md` from the template.
- `.github/workflows/2026-12-06-checks.yml`: on every pull request into `main` or `prod`, on a `macos` runner, `permissions: contents: read`, actions pinned to full commit SHAs; runs `scripts/test.sh`, `scripts/build-app.sh`, `codesign --verify --deep --strict dist/Chronobar.app`, and a check that the entitlements hold no network key. It never publishes, signs with a real identity or uploads a release.
- `handoffs/`: kept (it exists).
- README: one short "How this repo is worked on" section.
- Privacy clean-up (the repo is public): the session 06 brief's and the DST handoff's orchestration task IDs, and the session 06 close-out's settings-file fingerprint; plus any other such ID, local path or settings hash the repo search finds.

## Constraints
- Touch only `CLAUDE.md`, `hooks/pre-push`, `.github/pull_request_template.md`, `.github/workflows/2026-12-06-checks.yml`, the one README section, the files the privacy clean-up names or finds, and this session's Ledger files. Leave the open items alone.
- Write files with the Write and Edit tools; delete nothing; no installs; never quit a process I did not start; nothing into `/Applications`.
- Stop at the open pull request. Never merge, push to `main` or `prod`, release, tag or deploy. Creating `prod` is Fasi's step after the merge.

## Done criteria
- `git diff origin/main --stat`: only the files above.
- `hooks/pre-push`, copied to a temporary folder and fed sample stdin: a push to `main` refused, to `prod` refused, to a feature branch allowed.
- The workflow YAML parses; `scripts/test.sh` passes with the same count as before; the workflow runs on this pull request and its result is reported with a link.
- Reuse review, build-check, review with the security checklist, `/ledger close`, then the pull request "chore: bring the repo into the Zeroe loop".
