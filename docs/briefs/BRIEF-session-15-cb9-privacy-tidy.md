# BRIEF — Session 15: tidy the CB-9 test steps and the privacy page (PR #17's review)

**Type:** intent · **Date:** 2026-12-07 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec "Chronobar session 15: tidy the CB-9 test steps and the privacy page from PR #17's review". It follows the coordinator's decision 32 in its review comment on PR #17. This brief restates it. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it. Ledger's usage guard (`npx -y ccusage`) is skipped in the loop because it downloads a package.

## Goal
Make three small changes from PR #17's review notes, with no app code changes: safer CB-9 test steps, one clear line on kept copies in the privacy page, and a misplaced test comment moved.

## Scope
1. CB-9's session 13 check in `CHRONOBAR_OPEN_ITEMS.md`: one path form (the sandbox container's preferences) for `defaults export`, `defaults write` and `defaults import`; a check that the backup holds `chronobar.savedZones` before the `write`; `defaults delete` for the two leftover keys after the restore, unless the backup had them; and, last, delete the backup file.
2. `docs/privacy.md`, the kept-copies row: Chronobar itself never sends the kept copies anywhere, with a pointer to the clipboard sentence. The panel's Copy button also writes to the shared clipboard (`QuickActionsView.copyAllTimes`), so the clipboard sentence covers both buttons. Copy to Clipboard stays a normal clipboard write.
3. `Tests/ChronobarTests/SnapshotTests.swift` line 186: the comment "A later launch with a different save…" moves to its own line. No code change.
4. Ledger: this brief, the close-out, the scoreboard and the PR line.

## Constraints
- Files: `CHRONOBAR_OPEN_ITEMS.md`, `docs/privacy.md`, `Tests/ChronobarTests/SnapshotTests.swift`, `docs/CHRONOBAR_BUILD_STATUS.md`, `.ledger/ledger.json` and this session's brief and close-out. Nothing else.
- The CB-9 steps are written for a person. They are not run on this Mac, and they use `~`, never a real home path.
- No subagents. Stop at the open pull request. The coordinator merges.

## Done criteria
- `scripts/test.sh` passes with the same counts as `main`: 233 tests in 19 suites, 223 run and 10 skipped.
- `git diff --stat origin/main...HEAD` shows only the files above.
- No internal IDs or local paths in the added lines.
- zeroe-agentic security-review and qa-review on the diff. No screen changes, so no super-designer.
- The checks workflow passes on the pull request "docs(privacy): safer CB-9 test steps and one clear line on kept copies", and the close-out and scoreboard name it.
