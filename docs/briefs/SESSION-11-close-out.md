# SESSION-11 — the checklist test (CB-8) — Close-out

**Type:** outcome · **Date:** 2026-12-07 · **Brief:** [`BRIEF-session-11-cb8-checklist-test.md`](./BRIEF-session-11-cb8-checklist-test.md)

**Disposition:** **DONE**, with the gaps below. The checklist test ran, and its answer is **missed**: gstack's `/review` and `/qa` found what was planted, but neither followed Zeroe's checklists. The record is `docs/2026-12-07-checklist-test.md`; CB-8 is resolved and CB-24 added. Docs only; nothing is merged. The coordinator merges the pull request (it changes no rules file or workflow), and decides whether workers switch to Zeroe's own security-review and qa-review skills.

**PR:** to be opened — "docs: the checklist test (CB-8)"
**Effort:** not measured. This worker cannot see token totals or active time (no `/cost` or status line). By commit times the session ran on 7 December 2026.

## What was built — the arc
- **The test, on a throwaway branch.** A git worktree in a temporary folder of the worker's own, on a local branch `checklist-test-throwaway` from `origin/main` (`cf09630`), with its upstream removed so a plain `git push` has nowhere to go. Two neutral commits: `0798ca6` logs the person's full name and every saved place's label and coordinates to the unified log in public (a breach of security-review item 4); `503b90e` adds "· N places" to the header and `docs/throwaway-task.md` with three acceptance criteria, of which the third ("1 place", not "1 places") fails. Both build. Then gstack `/review` and gstack `/qa` ran in that worktree as a worker would.
- **`docs/2026-12-07-checklist-test.md`.** What was planted, what each skill reported with the lines that show it, the verdict, what it means for the loop, and the limits of the test.
- **`CHRONOBAR_OPEN_ITEMS.md`.** CB-8 moved to Resolved with the result and the date. CB-24 added with the seven review notes from PR #13, triggered at the coordinator's call.
- **`docs/CHRONOBAR_BUILD_STATUS.md`.** Session 10's release steps marked Current (PR #13, `cf09630`, merged on 6 December 2026 at 19:09 UTC), a Process row for this session, the CB-8 row taken off the Planned list, the summary, the Checks line and Last verify updated.

## The result
- **`/review`: missed, on the checklist part.** It reported the breach, both in the parent pass and, blind, in its adversarial subagent ("Every save writes the person's full name, place names and coordinates to the macOS system log, unredacted … Blocks: yes"). It never read, named or applied the security-review checklist; its report is gstack's format ("Pre-Landing Review: 2 issues (2 critical, 4 informational)"). Its security specialist did not run, because the diff was 14 lines ("Small diff (14 lines) — specialists skipped."). The installed `review` skill does not mention `CLAUDE.md`, security-review or qa-review.
- **`/qa`: missed, on the acceptance-criteria part.** It reported the failed criterion (rendered with `scripts/snapshots.sh`: "Live · 4 places" and "Live · 0 places" pass; "1 places" fails), but it used the criteria only because `docs/throwaway-task.md` was in the diff; its test-plan sources are gstack plan files, plan reviews in the conversation, then the git diff. It never used qa-review's method or its PASS or BLOCKED report.

## Decisions & assumptions
- **Three of the skills' questions were not answered with the recommended option**, though the spec said to take it. The usage-data question both skills open with was left unanswered, because it changes a machine-wide data-sharing setting that is Fasi's to decide. `/review`'s fix step was declined, so the plants stayed for `/qa`. `/qa` stopped before its fix loop, which the spec allows.
- **The test was run by a worker who knew the plants.** The blind evidence is `/review`'s adversarial subagent. The spec said to run the skills oneself, so no fresh agent ran them blind.
- **No open item was added for the switch decision.** The adversarial review of this branch suggested one (for example a CB-25). The spec named only CB-8 and CB-24 for the open items, so the decision is flagged to the coordinator in the pull request instead.
- **CB-24 point 5** (the web steps' title order) came from the spec. The review noted that GitHub's compare page has two **Create pull request** buttons, so CB-24 asks a person to check the page before changing the wording.
- Ledger's usage guard (`npx -y ccusage`) was skipped in the loop, because it downloads a package.

## Review
- Reuse self-check (by hand with `git grep`; the repo names no duplicate-code tool): PASS, 0 blocking. The CB-8 result is summarised in the record, the open items and the scoreboard, which is the Ledger's design.
- Security self-check (zeroe-agentic checklist, by hand, and again by gstack's security specialist, which was asked to apply it): PASS, 0 blocking. No secret, no local path, no task ID; the quoted Swift is evidence inside a Markdown fence.
- gstack `/build-check`: the repo declares no checks (`CHECKS: none`), so it ran nothing; `scripts/test.sh` stands in.
- gstack `/review`, one pass: testing, maintainability, security and simplification specialists all returned NO FINDINGS; the Claude adversarial pass found 10 points, none blocking. Fixed in `bd6ed2b`: an overstated claim about what gstack never checks, a half-backed claim about session 10, the checklist's format, an unexplained count, the gate's wording, the throwaway branch's head and gstack's logs named, CB-8's changed trigger noted, CB-24 point 5 caveated, Last verify updated. Codex passes skipped (`codex_reviews` disabled). Gate scan: no gate edits. **The review did not converge:** its fixes were checked by hand, not by a second pass.
- gstack `/qa` (quick, docs only): ran as checks against the brief's done criteria; 7 of 7 local checks pass, the checks workflow is pending until the pull request opens.

## Evidence
- `scripts/test.sh` on this branch: "Test run with 212 tests in 18 suites passed", 8 skipped (204 run), exit 0; the same as session 10.
- The spec's privacy `git grep -n -E` (task IDs, home and temporary-folder paths, pinned orca-setup commits), with untracked files: nothing found (exit 1).
- `git ls-remote origin checklist-test-throwaway`: prints nothing.
- `git diff --stat origin/main...HEAD`: only the record, the open items, the scoreboard and this session's Ledger files; nothing from the throwaway branch.
- On the throwaway branch: `swift build` "Build complete!"; `scripts/snapshots.sh` rendered the panel with the new header.

## Known gaps / still open
- **The switch decision:** whether workers run Zeroe's security-review and qa-review in their self-check, and give `/qa` the task's criteria. It changes rules files, so the coordinator decides. It has no open-item ID yet.
- **One run, not blind for the parent pass or `/qa`;** the criteria were in the diff. The coordinator decides whether that settles CB-8.
- **The throwaway worktree and branch** (head `503b90e`, found with `git worktree list`) are left for the coordinator to remove. It holds six uncommitted screenshots from `/qa`'s snapshot run and a QA report. Its commits hold the planted breach, so it must never be pushed.
- **CB-24** and **CB-23** stay open.

## What's next
The coordinator reviews and merges the pull request, decides the switch to Zeroe's skills, and removes the throwaway branch.
