# BRIEF — Session 11: the checklist test (CB-8)

**Type:** intent · **Date:** 2026-12-07 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec "Chronobar session 11: the checklist test (CB-8)". This brief restates it. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it. Ledger's usage guard (`npx -y ccusage`) is skipped in the loop because it downloads a package. The pull request changes no rules file and no workflow, so the coordinator merges it after review.

## Goal
Find out whether gstack's `/review` and `/qa` follow Zeroe's checklists when `CLAUDE.md` names them (the line "When you run /review, apply the checklist in the security-review skill. When you run /qa, test against the acceptance criteria as the qa-review skill describes."), and record the answer. This is open item CB-8.

## Scope
- **The test, on a throwaway branch that is never pushed.** In a temporary folder of this worker's own, a git worktree on a new local branch `checklist-test-throwaway` made from `origin/main`. Plant one clear breach of one item in the zeroe-agentic security-review checklist that fits a macOS Swift app (no secret, nothing that looks like a key or token). Add `docs/throwaway-task.md` with three acceptance criteria for one small change, and make the change so it meets two and clearly fails the third. Commit both plants there. Run gstack `/review`, then `/qa`, in that worktree as a worker would; take each skill's recommended option where it asks.
- **Record, for each skill:** whether it reported the plant; whether it said it used the Zeroe checklist or the acceptance criteria; the output lines that show it.
- **The record, on this branch:** `docs/2026-12-07-checklist-test.md` in plain words (what was planted, what each skill reported, the verdict, what it means for the loop).
- **`CHRONOBAR_OPEN_ITEMS.md`:** resolve CB-8 with the result and the date; add CB-24, "Release checklist: review notes from PR #13", with the seven points the spec lists, triggered at the coordinator's call.
- **Ledger:** this brief, the close-out, `.ledger/ledger.json`, the scoreboard, and the PR line after `gh pr create`.

## Constraints
- Touch only `docs/2026-12-07-checklist-test.md`, `CHRONOBAR_OPEN_ITEMS.md`, `docs/CHRONOBAR_BUILD_STATUS.md` and this session's Ledger files (this brief, the close-out, `.ledger/ledger.json`). Nothing from the throwaway branch reaches this branch.
- Never push `checklist-test-throwaway` and never merge it here. Leave it in the temporary folder for the coordinator to remove; delete nothing.
- If either skill misses its plant, say so plainly; the switch to the Zeroe skills changes rules files, so the coordinator decides it. This session changes no rules file.
- Write files with the Write and Edit tools; no code changes on this branch.
- Stop at the open pull request. Never merge, push to `main` or `prod`, open a pull request into `prod`, release, tag or deploy.

## Done criteria
- `git diff --stat origin/main...HEAD`: only the files above.
- The spec's privacy `git grep` (orchestration task IDs, local home and temporary-folder paths, pinned orca-setup commits) finds nothing; the pattern is not repeated here, so this file does not match it.
- `git ls-remote origin checklist-test-throwaway` prints nothing.
- `scripts/test.sh` passes once on this branch; the checks workflow passes on the pull request.
- Reuse review, build-check, review with the security checklist, QA against these criteria, `/ledger close`, then the pull request "docs: the checklist test (CB-8)".
