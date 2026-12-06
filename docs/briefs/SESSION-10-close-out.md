# SESSION-10 — release through a pull request into prod, and the session 09 review notes — Close-out

**Type:** outcome · **Date:** 2026-12-07 · **Brief:** [`BRIEF-session-10-var5-release-via-pr.md`](./BRIEF-session-10-var5-release-via-pr.md)

**Disposition:** **DONE**, with the gaps below. The release checklist now moves `main` into `prod` through a pull request a person opens and merges, VAR-5 is resolved, the advice to skip the hook for `prod` and the private orca-setup hash are gone, the scoreboard's CB-20 row is back in its table, and CB-7 is marked done. Docs only; nothing is merged. The coordinator merges the pull request (it changes no rules file or workflow), and its node is "Current once it merges".

**PR:** (set after the pull request is opened) — "docs: release through a pull request into prod"
**Effort:** not measured. This worker cannot see token totals or active time (no `/cost` or status line). By commit times the session ran on 7 December 2026, from the brief's commit `f6d99ab` to this close-out.

## What was built — the arc
- **`docs/release-checklist.md`.** Step 2 is now a pull request from `main` into `prod`: the exact `gh pr create --base prod --head main …` command and the web steps; ask the coordinator to hold merges into `main`; wait for "Test, build and check the app"; read the head commit and the check result together (`gh pr view <n> --json headRefOid,statusCheckRollup …`) and note the commit; a person merges on GitHub with **Create a merge commit** after checking the commit again; agents never open or merge it; if `prod` must be created again, a person does it on GitHub. Step 3 now runs from the top of the checkout, fetches and checks out `origin/prod` detached, lists anything local that the build would pick up, and checks that `HEAD^2` is the noted commit, with what to do when either check fails; its commands carry no `#` comments, because zsh rejects them when pasted. The header says `prod` exists since 7 December 2026 and names the `gh` help pages the commands were checked against (gh 2.105.0). Steps 1 and 4 to 9 are unchanged.
- **`CHRONOBAR_VARIANCE_LOG.md`.** VAR-5 resolved with the coordinator's decision of 7 December 2026 and what closed it; its "what's true" line no longer offers skipping the hook.
- **`docs/briefs/SESSION-09-close-out.md`.** Edited on the spec's instruction, though close-outs are append-only: the orca-setup commit hash became "orca-setup's project template (6 December 2026)"; the `--no-verify` advice and the `git push origin main:prod` instruction became "a person creates or updates `prod` on GitHub", with a note that session 10 made the edit; the privacy line names local home-folder and temporary-folder paths in words, so the spec's search does not match it.
- **`docs/CHRONOBAR_BUILD_STATUS.md`.** CB-20's row rejoined its table; the CB-7 row is Current (PR #12, `9fb9bf3`, merged by Fasi on 6 December 2026 at 18:22 UTC), with the hash replaced; `prod` exists since 7 December 2026 (Fasi, on GitHub, at `9fb9bf3`) in the row, the summary and the Checks line; a new Process row for this session's change.
- **`CHRONOBAR_OPEN_ITEMS.md`.** CB-7 moved to Resolved; CB-20's heading now says merged (PR #11, `2262c22`); new CB-23 holds what the review left for Fasi.

## Decisions & assumptions
- **PR #12 merged on 6 December 2026, not 7 December.** The spec says "merged in PR #12 on 7 December 2026"; GitHub (`gh pr view 12`: `mergedAt` 2026-12-06T18:22:05Z, merged by Fasi) and the merge commit (23:52 +0530 on 6 December) both say 6 December. The Ledger records 6 December. `prod` was created on 7 December, as the spec says.
- **Step 2 asks the coordinator to hold merges into `main`** and pins the commit the checks passed for, because a pull request whose head is `main` grows if anything merges in the meantime. The merge itself stays on GitHub's web button, as the spec says.
- **The open items' CB-20 heading** was corrected while reconciling the file (review finding), though the spec named only CB-7.
- **Step 8 is unchanged** although the review found its `--target prod` can tag a later commit than the one built: the spec kept the other steps. It is CB-23.
- Ledger's usage guard (`npx -y ccusage`) was skipped in the loop, because it downloads a package.

## Review
- Reuse self-check (by hand with `git grep`; the repo names no duplicate-code tool): PASS, 0 blocking. Notes: the decision is recorded in the checklist, VAR-5, the scoreboard and the open items, which is the Ledger's design; only the checklist holds the steps; `CLAUDE.md` and the README link to it.
- Security self-check (zeroe-agentic checklist): PASS, 0 blocking. It caught the brief quoting the privacy search's own patterns (so the spec's `git grep` matched the brief); reworded.
- gstack `/build-check`: the repo declares no checks (`CHECKS: none`), so it ran nothing; `scripts/test.sh` stands in.
- gstack `/review`, three passes (the skill's cap); Codex passes skipped (`codex_reviews` disabled); gate scan: no gate edits. Pass 1: testing, maintainability and security specialists and the Claude adversarial pass. Pass 2: maintainability and adversarial. Pass 3: adversarial. Every finding was INFORMATIONAL (`Blocks: no`). Fixed: the head commit can move after the checks pass; step 3 built untracked files; the checks only printed; no path for a mismatch; the noted commit could be one the checks never passed for; the clean check gave a false `CLEAN` from a subfolder; pasted `#` comments fail in zsh; CB-20's stale heading; the scoreboard read as if GitHub merged PR #12. **The review did not converge:** pass 3 found problems, and its fixes were checked by hand (below), not by a fourth pass. Left open: CB-23.
- gstack `/qa` cannot drive a native app and no app code changed; it ran as checks against the spec's acceptance criteria (below).

## Evidence
- `scripts/test.sh` on this branch (only Markdown changed after it started): "Test run with 212 tests in 18 suites passed", 8 skipped (204 run), exit 0; the same count as session 09.
- `git grep -n -E` for the spec's pattern (the orca-setup hash, task IDs, home and temporary-folder paths): nothing found (exit 1).
- `git grep -n -- '--no-verify'`: only this session's brief, describing what was removed; no instruction to use it.
- `gh pr view 12 --json headRefOid,statusCheckRollup --jq …` (step 2's command, run read-only on PR #12): printed `731294b…` and `Test, build and check the app: SUCCESS`.
- Step 3's read-only lines in `zsh -f` from `docs/`: the `cd` reached the top of the checkout, `git status … -- Chronobar Package.swift scripts` printed nothing (exit 0), and `git rev-parse 9fb9bf3^2` printed `731294b…`, the head of PR #12, as a GitHub merge commit's second parent should.
- Step 3's ".DS_Store is fine, the build skips hidden files": in a scratch clone, a hidden `Chronobar/.HiddenBroken.swift` holding text that is not Swift did not stop `swift build` ("Build complete!", exit 0), so SwiftPM skips hidden files.
- `git diff origin/main --stat`: only the spec's files and this session's Ledger files.

## Known gaps / still open
- **CB-23:** nothing on GitHub enforces step 2 (no branch protection or ruleset; squash and rebase allowed); step 8 tags whatever `prod` is at publishing; `gh pr checks --watch` with no check registered is unchecked; steps 4 to 6 still carry `#` comments that zsh rejects when pasted; a command-line merge pinned to the head commit is not offered.
- **The new steps 2 and 3 have not been run by a person**; they run at the first 2.0.0 release. Step 3's `git switch` and the merge were not exercised here.
- **The review did not converge** (three passes, the cap); the last fixes were checked by hand.

## What's next
The coordinator reviews and merges the pull request. Fasi confirms the VAR-5 decision as recorded and decides on CB-23 (a `prod` ruleset, step 8's tag target) before the first 2.0.0 release.
