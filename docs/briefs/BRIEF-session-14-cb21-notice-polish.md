# BRIEF — Session 14: polish the unreadable-save notice (CB-21 follow-ups)

**Type:** intent · **Date:** 2026-12-07 · **Mode:** interactive

The approved intent for this session is the coordinator's task spec "Chronobar session 14: polish the unreadable-save notice from PR #16's review (CB-21 follow-ups)". It follows the coordinator's decision 32 in its review comment on PR #16. This brief restates it. Nobody was watching when it was opened, so there was no eyeball pass; the spec stands in for it. Ledger's usage guard (`npx -y ccusage`) is skipped in the loop because it downloads a package.

## Goal
Take the review notes on PR #16 that change what a person sees or does, in the notice the Chronobar window shows when the saved places could not be read.

## Scope
1. The Copy button keeps the same width after a click, so Dismiss never slides under the pointer.
2. The Copy button's spoken name starts with its visible text, "Copy to Clipboard"; the longer wording moves to the hint. After a copy, VoiceOver never reads a name that disagrees with the screen.
3. The Dismiss tooltip says what Dismiss does: "Hide this notice. The old data stays on this Mac, but this notice will not offer it again." Dismiss stays final; no Undo.
4. The message says who can help recover the list (the design reviewer's wording, one copy and two). The narrow window, 460 points, is checked for a single word alone on the last line.
5. `docs/privacy.md`: one sentence on the clipboard and Universal Clipboard.
6. CB-9's session 13 check: back up the preferences with `defaults export` before the `defaults write … -string broken` step, and restore them with `defaults import` after.
7. The comment beside the two pasteboard lines says, in one line, why they are not shared with the panel's Copy button.
8. A new open item, severity low, trigger "at the coordinator's call": existing buttons whose spoken names do not contain their visible text ("Add Location" is read as "Add a location"). Listed, not fixed.
9. Ledger: this brief, the close-out, the scoreboard and the open items.

## Constraints
- Files: the Swift files under `Chronobar/` and `Tests/` these items need, `docs/screenshots/`, `docs/privacy.md` (item 5 only), `CHRONOBAR_OPEN_ITEMS.md`, `docs/CHRONOBAR_BUILD_STATUS.md` and this session's Ledger files. Nothing else.
- No subagents. No live drive of the app (the guard refuses it); live checks go to CB-9.
- Stop at the open pull request. The coordinator merges.

## Done criteria
- Tests that fail before the change and pass after: the Copy button's visible text and layout do not change with a copy; its spoken name starts with "Copy to Clipboard"; the Dismiss tooltip and both messages are the new text.
- `scripts/test.sh` passes. Every test that passed on `main` (229 tests in 19 suites, 219 run, 10 skipped) still passes, and the counts before and after are given.
- The six notice screenshots are re-rendered, and a "Copied" state is added, light and dark.
- super-designer Fix mode on the notice, then Ship gate; zeroe-agentic security-review and qa-review on the diff.
- The checks workflow passes on the pull request.
- The pull request "fix(window): steadier Copy button and clearer words in the unreadable-save notice" is open, and the close-out and scoreboard name it.
