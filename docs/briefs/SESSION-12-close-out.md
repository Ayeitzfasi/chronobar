# SESSION-12 — the review notes on Undo on remove (CB-22) — Close-out

**Type:** outcome · **Date:** 2026-12-07 · **Brief:** [`BRIEF-session-12-cb22-undo-notes.md`](./BRIEF-session-12-cb22-undo-notes.md)

**Disposition:** **DONE**, with the gaps below. All five review notes from PR #10 are fixed, each with a test. CB-22 is resolved once the pull request merges. The session spanned a handoff between two workers, on purpose, to test a handoff note: part 1 fixed notes 1, 2 and 5 and wrote `handoffs/2026-12-07-cb22-undo-notes.md`; part 2 picked up the note, fixed notes 3 and 4, ran the checks, closed the session and opened the pull request. The coordinator merges it (it changes no rules file or workflow).

**PR:** #15 — "fix(undo): the review notes on Undo on remove (CB-22)"
**Effort:** not measured. Neither worker can see token totals or active time (no `/cost` or status line). By commit times both parts ran on 7 December 2026.

## What was built — the arc
**Part 1** (commits `9ced7c7` to `f644b8a`):
- `9ced7c7` opened the session with this brief.
- `dbcd38a`, note 1: starting a rename no longer ends the Undo offer (`WorldClockWindowView.startRename`). The offer is hidden while a name is edited and shows again after a cancel.
- `a7aad1f`, note 2: `AppState.zonesRestored` says which locations an undo put back, and the window selects the first of them in the order shown (`selectionAfterRestore`). ⌘Z and the Undo button both go this way, so the next Delete takes what came back, not its neighbour.
- `3e4d46a`, note 5: `undoOfferVisibility` checks every change its comment names (a rename, a new base, an add, the undo), each from a fresh remove.
- `f644b8a`: the handoff note.

**Part 2** (commits `41cb6f3` to this close):
- `41cb6f3`, note 3: the Undo button is `WorldClockWindowView.UndoButton`, still the standard bordered button, with a label 24 points high, so the button is 32 high (the bar's row) and at least 40 wide. It was 24 high. The bar does not grow when the offer appears.
- `7c5d5f1`, note 4: an Undo click that finds something else on top of the undo stack no longer clears the offer silently. The offer stays, refused (`UndoOffer.isRefused`, `offerAfterUndoClick`), and the bar says "Can’t undo: something was done after the remove. Use Edit > Undo." in place of "Removed London" and the button. VoiceOver hears the same sentence (`announce(_:)`, which now also makes the "Removed London" announcement), and the list gets the keyboard back. The message ends at the next change to the list, as the offer does, so it needs no timer. An undo that puts locations back ends the refusal (`offerAfterRestore`), so a redo offers a working Undo again. A new screenshot shows the message at the narrowest window (`window-undo-refused-light.png` and `-dark.png`).
- `837a2db`: `window-undo-light.png` and `-dark.png` redrawn at the new button height.
- `faf1366`: two test helpers (`Fixture.registerTyping`, `SnapshotTests.windowAfterRemovingLondon`) after the reuse review found the steps copied inside this branch.

## Decisions & assumptions
- **Note 3, the look.** Four variants were drawn with `scripts/snapshots.sh` and measured from the PNGs at 2x: the old button, 24 points high; a label framed to 32, 40 high (the bar grew by 8 points); `.controlSize(.large)`, 28 high, still under 32; a borderless text button framed 40 by 32 like the bar's icons, drawn in grey so it looked disabled. Chosen: the bordered button with a 24-point label, 32 high on macOS 26. It keeps PR #10's native look and the bar's height.
- **Note 3, other macOS versions (unverified).** The 32 comes from macOS 26's bordered padding (4 points above and below). The checks workflow runs on `macos-15`, where the padding may be smaller; the size test (`undoButtonSize`) fails there if the button is under 32, and its message gives the real height. macOS 13 and 14 are not checked anywhere.
- **Note 4, the wording.** "Can’t undo: something was done after the remove. Use Edit > Undo." It says what happened and what to do, in the repo's plain tone, with the typographic apostrophe the repo uses. It does not name the place: "Removed London" stood in the same spot a moment before, and VoiceOver users heard the button's label "Undo remove London".
- **Note 4, where.** In the action bar, in place of "Removed <name>" and the Undo button, trailing-aligned, wrapping rather than truncating. At 460 points it takes two lines within the bar's row. VoiceOver gets the sentence as an announcement, since the button it was on has gone.
- **Note 4, how long.** Until the next change to the list, as the offer, with no timer, so the idle targets are untouched and `scripts/measure.sh` was not run. An Edit > Undo that undoes only the typing leaves the list as it was, so the message stays though the button would now work; its advice still holds.
- **Note 4, the button.** The message replaces it: a button that has just refused would invite the same click again.
- **The bugs log is not touched.** The five notes were review notes on code that was not released; CB-22 tracks them, and BUG entries would track them twice.
- **The handoff note stays** in the branch, as `handoffs/2026-12-06-dst-view.md` did, as evidence for the retro; the handoff skill would delete it at merge, but the worker rules say delete nothing. The coordinator can remove it.
- **No second brief.** `/ledger open` in part 2 found the brief written in part 1, which covers both parts.
- **gstack's questions.** The usage-data question `/build-check` and `/review` open with was left unanswered; it changes a machine-wide setting.
- Ledger's usage guard (`npx -y ccusage`) was skipped in the loop, because it downloads a package. The mirror is `none`, so nothing is published.

## Review
- **zeroe-agentic reuse-review** (by hand with `grep`; the repo names no duplicate-code tool): first BLOCKED with 2 findings, both copies inside this branch's tests (the "Typing" step, the London-removed window). Fixed in `faf1366`, then PASS with 2 notes: "remove London, then its offer" repeats one line at a time across five tests, three of them older than this branch; `UndoButton` and `barButton` do different jobs.
- **zeroe-agentic security-review:** PASS, 0 blocking, 2 notes (no client, so no compliance rows; entitlements unchanged). No secret, no new input, nothing logged, no dependency.
- **zeroe-agentic qa-review:** PASS, 0 blocking, 2 notes. Every CB-22 note and the PRD's Undo line pass by unit test; the real window was not driven (CB-9), and the button's size on macOS 13 to 15 waits on CI.
- **gstack `/build-check`:** "CHECKS: none … nothing to run" (the repo declares no gstack check). `scripts/test.sh` and `scripts/build-app.sh` stand in.
- **gstack `/review`,** its critical pass by hand against its checklist: 3 informational, 0 critical (the macOS 15 size, the message after a partial Edit > Undo, the redo selection from before this branch). Its specialists, adversarial pass and outside voice were not dispatched: the worker brief allows no subagents.
- **gstack `/qa`:** not run. It tests web pages and cannot drive a native macOS app; the qa-review table above is the QA evidence.
- **super-designer:** Build, then Ship gate, on the action bar; the tables are in the pull request.

## Evidence
- `scripts/test.sh`: before the session (`main`, `57a1202`) 212 tests in 18 suites, 204 run, 8 skipped. After part 1 (`3e4d46a`) 215, 207 run, 8 skipped. After part 2 (`faf1366`) **218 tests in 18 suites passed, 209 run, 9 skipped**. Every test that passed before still passes (names compared). The new skip is the `window-undo-refused` render, which runs under `scripts/snapshots.sh`.
- Each fix's test failed before it: note 3, `undoButtonSize` "(size.height → 24.0) >= (32 → 32.0)"; note 4, `refusedUndoSaysSo` failed 3 expectations with the old behaviour (the offer gone, nothing refused, the refusal kept after a redo). Notes 1 and 2: see part 1 in the handoff note.
- `scripts/snapshots.sh`: 5 tests passed. Only `window-undo-*.png` changed and the two `window-undo-refused-*.png` are new; every other PNG came out byte for byte the same, before and after the test refactor.
- `scripts/build-app.sh`: 2.0.0, arm64 and x86_64, 0 warnings. `codesign --verify --deep --strict dist/Chronobar.app`: OK. Entitlements: `com.apple.security.app-sandbox` only.
- The spec's privacy pattern on `git diff origin/main...HEAD`: nothing found.

## Known gaps / still open
- **The real window was not driven.** Nobody pressed ⌘Z, Delete or the Undo button in the running app: the Zeroe guard does not let this worker use Orca's computer-use commands. Whether a cancelled rename leaves typing on the window's undo stack (part 1's assumption, which would make note 4's message appear) is unverified. CB-9 carries the walk.
- **The button's size on macOS 13 to 15** (above).
- **After a redo**, the selection still points at the removed location, so nothing is selected. That was so before this branch and is not part of CB-22.
- **The message after a partial Edit > Undo** stays until the list changes (above).

## What's next
The coordinator reviews the pull request, checks the `macos-15` CI run (and the Undo button's height there), and merges it.

## Addendum (7 December 2026, after PR #15 opened)
- **The first checks run on PR #15 failed**, as the review warned: on the `macos-15` runner (Xcode 16.4, Swift 6.1.2) `undoButtonSize` measured the button at 26 high, "(size.height → 26.0) >= (32 → 32.0)". The bordered style pads its label by 1 point there and by 4 on this Mac (macOS 26.7.3, SDK 26.5). This supersedes the "other macOS versions (unverified)" decision above.
- **`d0aff65` sets the label height per macOS version** (`UndoButton.labelHeight`: 24 on macOS 26, 30 before it), so the button is 32 high on both. The second checks run passed: 218 tests, the size test included, then the build, the signature and the entitlements steps. Locally `scripts/test.sh` still passes (218, 209 run, 9 skipped) and `scripts/snapshots.sh` changed no PNG.
- **Still unverified:** macOS 13 and 14 (taken to draw as macOS 15 does), and an app built with an SDK older than 26 and run on macOS 26, which may draw with the old padding and so be 26 high. The macOS 15 look has no screenshot: the runner draws none.
