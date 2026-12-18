# BRIEF — Session 10: release through a pull request into prod, and the session 09 review notes

**Type:** intent · **Date:** 2026-12-07 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec "Chronobar session 10: release through a pull request into prod, and the session 09 review notes". This brief restates it. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it. Ledger's usage guard (`npx -y ccusage`) is skipped in the loop because it downloads a package. The pull request changes no rules file and no workflow, so the coordinator merges it after review.

## Goal
The release steps match the rule that only a person releases, through a pull request from `main` into `prod` (the coordinator's decision of 7 December 2026, which resolves VAR-5), and the notes the session 09 review left are closed.

## Scope
- `docs/release-checklist.md` step 2: a pull request from `main` into `prod` that a person opens (the exact `gh pr create --base prod --head main` command and the web steps), waits for its checks and merges with a merge commit; agents never open or merge it. Step 3 changes only if it assumes a local `prod` that may be out of date.
- Remove every place that offers `--no-verify` as a way to reach `prod` (the session 09 close-out, VAR-5); say instead that a person creates or updates `prod` on GitHub. Resolve VAR-5 with the decision and its date.
- Replace the private orca-setup commit hash in session 09's records (the close-out and the scoreboard) with "orca-setup's project template (6 December 2026)".
- Scoreboard: rejoin the CB-20 row to its table, and record that `prod` exists since 7 December 2026 (created by Fasi at `main`'s `9fb9bf3`).
- Ledger: CB-7 done, merged in PR #12, in the scoreboard and the open items.

## Constraints
- Touch only `docs/release-checklist.md`, `CHRONOBAR_VARIANCE_LOG.md`, `docs/briefs/SESSION-09-close-out.md`, `docs/CHRONOBAR_BUILD_STATUS.md`, `CHRONOBAR_OPEN_ITEMS.md` and this session's Ledger files (this brief, the close-out, `.ledger/ledger.json`).
- The session 09 close-out is a journal entry, so normally append-only; it is edited here only because the spec asks, to take out the `--no-verify` advice and the private hash.
- Write files with the Write and Edit tools; delete nothing; no code changes.
- Stop at the open pull request. Never merge, push to `main` or `prod`, open a pull request into `prod`, release, tag or deploy.

## Done criteria
- `git diff origin/main --stat`: only the files above.
- `git grep -n -- '--no-verify'` shows no instruction to use it for `prod`.
- The spec's `git grep` for the session 09 orca-setup hash, orchestration task IDs and local home or temporary-folder paths finds nothing (the pattern is not repeated here, so this file does not match it).
- `scripts/test.sh` still passes; the checks workflow runs on the pull request and its result is reported.
- Reuse review, build-check, review with the security checklist, QA against these criteria, `/ledger close`, then the pull request "docs: release through a pull request into prod".
