# SESSION-09 — bring the repo into the Zeroe loop (rules files) — Close-out

**Type:** outcome · **Date:** 2026-12-06 · **Brief:** [`BRIEF-session-09-loop-rules-files.md`](./BRIEF-session-09-loop-rules-files.md)

**Disposition:** **DONE**, with the gaps below. Chronobar now has the files every Zeroe project has: `CLAUDE.md`, the pre-push guard, the pull request template and a checks workflow, plus a README section. The pull request is open and nothing is merged. It changes the rules, so Fasi merges it (decision 23), and its node is "Current once PR #12 merges". PR #11 merged at `2262c22`, so session 08's node is now Current.

**PR:** #12 — "chore: bring the repo into the Zeroe loop"
**Effort:** not measured. This worker cannot see token totals or active time (it has no `/cost` or status line). The session's commits run from `3f968c4` (23:14) to this close-out on 6 December 2026, by the commit times.

## What was built — the arc
The setup check `/adopt-repo` will run (decision 33), done by hand. For each piece:
- **`CLAUDE.md`: added.** Built from orca-setup's project template (6 December 2026), `templates/project/CLAUDE.md`. The 16 working rules are word for word (checked with `diff`), the duplicate-code rule included. The placeholders are filled for Chronobar: stack, production (linking `docs/release-checklist.md`), design system, data, how to run the tests and where the PRD lives; Client is left empty, as the template says for Zeroe's own work. The template's "Checks and release" line names a workflow and `scripts/check.sh` this repo does not have, so it became a "Checks" line naming this repo's workflow. The template's "fill in every blank" instruction is left out, since nothing is blank. Ledger's section from PR #3's "For the CLAUDE.md task" is word for word (checked with `diff`), followed by one line, as PR #3 advised: in the loop, workers never use `--autonomous`.
- **`hooks/pre-push`: added.** A byte-for-byte copy of the template, which already refuses both `main` and `prod`.
- **`.github/pull_request_template.md`: added.** A byte-for-byte copy of the template.
- **`.github/workflows/2026-12-06-checks.yml`: added.** On every pull request into `main` or `prod`, on `macos-15` with Xcode 16.4 pinned through `DEVELOPER_DIR`: `scripts/test.sh`, `scripts/build-app.sh`, `codesign --verify --deep --strict dist/Chronobar.app`, and an entitlements check on both the source file and the signed app that fails on any network key and on anything but the App Sandbox, on. `permissions: contents: read`; `actions/checkout` pinned to `3d3c42e…` (v7.0.1) with `persist-credentials: false`. It never publishes, signs with a real identity or uploads anything.
- **`handoffs/`: already there** (it holds the DST handoff), so no `.gitkeep`.
- **README: added** a short "How this repo is worked on" section, linking `CLAUDE.md` and the release checklist.
- **Privacy clean-up (fixed):** the session 06 brief's and the DST handoff's orchestration task IDs are gone, and the session 06 close-out's settings-file fingerprint and its time now read "the person's settings file was unchanged (checked by hash)". A search of every tracked file, binaries included, for `task_`, `ctx_` and `term_` IDs, local home-folder and temporary-folder paths and settings hashes found nothing else. Earlier commits still hold these values; none of them is a credential.

## Decisions & assumptions
- **CB-7 is this task.** The spec said there is no open item and to leave the open items alone, so `CHRONOBAR_OPEN_ITEMS.md` is untouched and CB-7 stays Open there; the scoreboard's node is "Current once PR #12 merges". The coordinator resolves CB-7 after the merge.
- **The workflow's entitlements check is stricter than the spec's "no network key".** The adversarial review showed that removing the sandbox, or turning it off, would pass a network-key check and give the app the network. The check now requires the App Sandbox alone, on, which includes "no network key".
- **Xcode is pinned (16.4)** so a runner image update cannot change the compiler under a pull request. If the image drops 16.4, the job fails and the pin needs moving.
- **No `push` trigger.** The spec scopes the workflow to pull requests; nothing runs after a merge or on a direct push to `prod`.
- Ledger's usage guard (`npx -y ccusage`) was skipped in the loop, because it downloads a package.

## Review
- Reuse self-check (by hand with `git grep`; the repo has no duplicate-code check): PASS, 0 blocking, 3 notes (the template copies are deliberate; the entitlements check is inline shell nothing else does; the README, `CLAUDE.md` and the release checklist overlap on purpose).
- Security self-check (zeroe-agentic checklist, through gstack `/review`'s security specialist): PASS, no findings.
- gstack `/build-check`: the repo declares no checks (`CHECKS: none`), so it ran nothing; `scripts/test.sh` stands in.
- gstack `/review`: testing, maintainability, security and simplification specialists and the Claude adversarial pass; Codex passes skipped (`codex_reviews` disabled). Fixed: the entitlements check let the sandbox be removed; Xcode was not pinned; the `--autonomous` line now names its source. Left open: below.
- gstack `/qa` cannot drive a native macOS app, and no app code changed; the evidence below stands in.

## Evidence
- `scripts/test.sh`: before 212 tests in 18 suites passed (204 run, 8 skipped); after, on the committed tree, the same.
- `scripts/build-app.sh`: 2.0.0 (arm64, x86_64). `codesign --verify --deep --strict dist/Chronobar.app`: valid. The workflow's entitlements step, run locally from the YAML: the real app passes (`{"com.apple.security.app-sandbox":true}`); a copy with `com.apple.security.network.client` fails; a copy with the sandbox off fails.
- The workflow YAML parses (`ruby -ryaml`; Python's `yaml` module is not installed).
- `hooks/pre-push`, copied to a temporary folder and fed sample lines: a push to `main` refused (exit 1), to `prod` refused (exit 1), to a feature branch allowed (exit 0), and a push holding a feature branch and `main` refused.
- `git diff origin/main --stat`: only the files the spec lists, this session's Ledger files and the three privacy edits.
- The workflow's first run on GitHub is in the pull request.

## Known gaps / still open
- **The release checklist and the hook disagree** (VAR-5): step 2 pushes `prod` directly, and the hook refuses that, as it refuses a push that creates `prod`. A person creates or updates `prod` on GitHub, never by a push. (Edited in session 10: this line first offered skipping the hook. VAR-5 is resolved: releases go through a pull request from `main` into `prod`, and Fasi created `prod` on GitHub on 7 December 2026.)
- **Nothing on GitHub enforces the checks or blocks a direct push.** `main` has no branch protection or ruleset; the repo is public, so GitHub Free allows them. Fasi can require "Test, build and check the app" and block direct pushes on `main` and `prod`. A pull request runs its own copy of the workflow, so it can weaken the checks; only a person's review stops that.
- **The hook is not tested in CI**; it was tested by hand here.
- **Nothing runs after a merge** (no `push` trigger).
- **An Xcode build was not checked locally** (Command Line Tools only); the runner uses Xcode 16.4.

## What's next
Fasi reviews and merges the pull request, then creates `prod` once on GitHub (a person-only step, never by a push). The coordinator resolves CB-7 and decides on VAR-5 and branch protection with Fasi.
