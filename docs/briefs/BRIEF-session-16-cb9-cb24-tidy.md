# BRIEF — Session 16: a tighter CB-9 restore check and three release-checklist fixes (PR #18's review, CB-24)

**Type:** intent · **Date:** 2026-12-07 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec "Chronobar session 16: the PR #18 review notes, and three release-checklist fixes from CB-24". It follows the notes in the coordinator's second review of PR #18 (merged as `645f750`). This brief restates it. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it. Ledger's usage guard (`npx -y ccusage`) is skipped in the loop because it downloads a package.

## Goal
Make CB-9's session 13 check tighter (review notes 1 to 4 and 7), correct session 15's close-out (notes 5 and 6), and fix CB-24 items 2, 3 and 6 in the release checklist and the deploy runbook. No app code changes.

## Scope
1. CB-9's session 13 check in `CHRONOBAR_OPEN_ITEMS.md`: set the container preferences path once in step 1 as `P`, and use `"$P"` after that, in one Terminal window; step 3 stops on an error or a missing backup file; step 5 points to the "Session 14 adds" sentence and adds a quit, reopen and quit after Dismiss; steps 2 and 6 say session 14 ran `defaults export` once with the bundle-ID form; step 8 needs an exact match, and compares `.latest` too when step 4 found it.
2. `docs/briefs/SESSION-15-close-out.md`: say that the Decisions and Review sections use the first round's step numbers, and record whether the fix round's self-check was run.
3. `docs/release-checklist.md` step 3: quote `'HEAD^2'`, and add `Tests` to the clean-tree check.
4. `docs/deploy/deploy_runbook.md`: `prod` exists, and releases follow `docs/release-checklist.md`.
5. CB-24 items 2, 3 and 6 move to Resolved. Items 1, 4, 5 and 7 stay open.
6. Ledger: this brief, the close-out, the scoreboard, `.ledger/ledger.json` and the PR line.

## Constraints
- Files: `CHRONOBAR_OPEN_ITEMS.md`, `docs/release-checklist.md`, `docs/deploy/deploy_runbook.md`, `docs/briefs/SESSION-15-close-out.md`, `docs/CHRONOBAR_BUILD_STATUS.md`, `.ledger/ledger.json` and this session's brief and close-out. Nothing else.
- The CB-9 steps are written for a person. They are not run on this Mac, and they use `~` or `"$P"`, never a real home path.
- No subagents. Stop at the open pull request. The coordinator merges.

## Done criteria
- `scripts/test.sh` passes with the same counts as `main`: 233 tests in 19 suites, 223 run and 10 skipped.
- `git diff --stat origin/main...HEAD` shows only the files above.
- No internal IDs or local paths in the added lines.
- zeroe-agentic security-review and qa-review on the diff. No screen changes, so no super-designer.
- The checks workflow passes on the pull request "docs: tighter CB-9 restore check and three release-checklist fixes", and the close-out and scoreboard name it.
