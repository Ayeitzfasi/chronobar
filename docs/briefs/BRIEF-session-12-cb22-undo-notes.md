# BRIEF — Session 12: the review notes on Undo on remove (CB-22)

**Type:** intent · **Date:** 2026-12-07 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec "Chronobar session 12: Undo on remove, the review notes (CB-22)". This brief restates it. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it. Ledger's usage guard (`npx -y ccusage`) is skipped in the loop because it downloads a package.

The session is done in two parts by two workers, to test handoff notes. Part 1 fixes items 1, 2 and 5, writes the handoff note `handoffs/2026-12-07-cb22-undo-notes.md`, pushes the branch and stops with no pull request. Part 2 picks up the note, fixes items 3 and 4, closes the session and opens the pull request. The pull request changes no rules file and no workflow, so the coordinator merges it after review.

## Goal
Fix the five notes from the review of PR #10 (Undo on remove, merged as `407523c`), open item CB-22 in `CHRONOBAR_OPEN_ITEMS.md`:
1. A rename that is cancelled still ends the Undo offer. Stop clearing the offer in `startRenaming`; the visible-offer and `canUndo` guards already cover it.
2. ⌘Z does not select the location it brings back, so the next Delete hits the neighbour.
3. The Undo button is a 22-point bordered button, smaller than the action bar's 40 by 32 targets.
4. An Undo click that finds a different top of the undo stack clears the offer with no message.
5. The test comment at `UndoRemoveTests.swift:223` promises more cases than it checks.

## Scope
- **Part 1:** items 1 and 2, each with a unit test that fails before the fix and passes after it; after ⌘Z or the Undo control brings a location back, that location is selected. Item 5: the test checks what its comment promises, or the comment says what it checks. The handoff note.
- **Part 2:** items 3 (a screen change: super-designer, screenshots from the command line) and 4; resolve CB-22 in `CHRONOBAR_OPEN_ITEMS.md`; the close-out, the scoreboard and `.ledger/ledger.json`; the pull request "fix(undo): the review notes on Undo on remove (CB-22)".

## Constraints
- Touch only the Swift files under `Chronobar/` (the app's sources) and `Tests/` that CB-22 needs, the handoff note, this session's Ledger files and, in part 2 only, `CHRONOBAR_OPEN_ITEMS.md` (and, for item 3, the window's screenshots under `docs/screenshots/` if they change).
- Every test that passes on `main` (212 tests in 18 suites, 204 run and 8 skipped) still passes.
- Write files with the Write and Edit tools. Delete nothing.
- Stop at the open pull request. Never merge, push to `main` or `prod`, open a pull request into `prod`, release, tag or deploy.

## Done criteria
- `scripts/test.sh` passes, with counts no lower than `main`'s, before and after counts recorded.
- `git diff --stat origin/main...HEAD` shows only the files above.
- The spec's privacy `git grep` finds nothing in the changes.
- Part 1: branch pushed with the handoff note, no pull request. Part 2: the checks workflow passes on the pull request.
