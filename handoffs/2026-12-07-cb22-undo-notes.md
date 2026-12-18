# Handoff: Chronobar session 12, the review notes on Undo on remove (CB-22)

Written 7 December 2026 by the part 1 worker, who stopped on purpose after items 1, 2 and 5 (this is a test of handoff notes). You are the part 2 worker. You get nothing from the coordinator but the line "pick up the handoff note on your branch", so everything you need is here and in the repo. Do not trust this note: check the state yourself first (see "Next step").

## Goal
Fix the five notes from the review of PR #10 (Undo on remove, merged as `407523c`). They are open item **CB-22** in `CHRONOBAR_OPEN_ITEMS.md`. Repo: github.com/Ayeitzfasi/chronobar (public). The PRD is `docs/2026-12-06-prd-chronobar-2.md`. There is no GitHub issue. The approved intent is the coordinator's task spec, which this note and the brief `docs/briefs/BRIEF-session-12-cb22-undo-notes.md` restate.

The five notes, as CB-22 states them:
1. A rename that is cancelled still ends the Undo offer. Stop clearing the offer in `startRenaming`; the visible-offer and `canUndo` guards already cover it. **Done (part 1).**
2. ⌘Z does not select the location it brings back, so the next Delete hits the neighbour. **Done (part 1).**
3. **The Undo button is a 22-point bordered button, smaller than the action bar's 40 by 32 targets.** Yours.
4. **An Undo click that finds a different top of the undo stack clears the offer with no message.** Yours.
5. The test comment at `UndoRemoveTests.swift:223` promises more cases than it checks. **Done (part 1).**

Your work, in full: fix item 3 and item 4, then the checks, the Ledger close-out, resolve CB-22 in the open items, open the pull request with its description, and send worker_done. The details are under "Not done".

## State
- Branch: `session-12-cb22-undo-notes`, pushed to `origin`. **No pull request yet.** You open it.
- `main` was at `57a1202` when this branch started (everything through session 11, PRs #1 to #14, merged). `prod` is at `9fb9bf3`. Never touch either.
- Commits on the branch, oldest first (check with `git log --oneline origin/main..HEAD`):
  - `9ced7c7` docs(ledger): open session 12, the review notes on Undo on remove (CB-22)
  - `dbcd38a` fix(undo): keep the Undo offer when a rename starts, so a cancelled one leaves it
  - `a7aad1f` fix(undo): select the location an undo brings back, for Command-Z and the Undo control
  - `3e4d46a` test(undo): check every change the offer test's comment names, each on its own
  - then the commit that adds this note (the last one on the branch when you read this)
- Tests, `scripts/test.sh`:
  - **Before** (this branch at `57a1202`, the same as `main`): "Test run with 212 tests in 18 suites passed": 204 run, 8 skipped.
  - **After part 1** (at `3e4d46a`): "Test run with 215 tests in 18 suites passed": 207 run, 8 skipped. I compared the names of the passing tests: every test that passed before still passes, plus three new ones.
  - The 8 skipped are the gated ones (snapshots need `SNAPSHOTS=1`, the memory probe, the real-window and minute-boundary gates). They were skipped before too.
  - The build prints warnings that were there before (for example in `PrayerTimesTests.swift`, and an `ld` warning about `Testing.framework` built for macOS 14.0). None come from the files I changed.
- **Not run in part 1:** `scripts/build-app.sh`, `scripts/snapshots.sh`, `scripts/measure.sh`, the reviews, `/ledger close`. Those are yours.
- The working tree was clean after my last commit, apart from this note.

## Done
Each item is checked by the named tests in `Tests/ChronobarTests/UndoRemoveTests.swift`, run with `scripts/test.sh`. For items 1 and 2 I watched the new test fail before the fix and pass after it, as the spec asked.

1. **Ledger session opened**, number 12, which matches the branch. Brief: `docs/briefs/BRIEF-session-12-cb22-undo-notes.md` (commit `9ced7c7`). It says the session runs in two parts by two workers, and that Ledger's usage guard (`npx -y ccusage`) is skipped in the loop because it downloads a package. Nobody was watching, so the brief got no eyeball pass; the spec stood in for it. **`.ledger/ledger.json` still says `"session": 11`.** The close bumps it to 12. I did not close.
2. **Item 1, commit `dbcd38a`.** In `Chronobar/Views/Window/WorldClockWindowView.swift`, `startRenaming` no longer clears `undoOffer`. The change it makes is now the pure function `WorldClockWindowView.startRename(_:undoOffer:)`, which returns the name being edited and the offer unchanged. It follows the file's pattern of small static functions that tests can call (`locationToRemove`, `visibleUndoOffer`, `canUndo`). The offer is still hidden while a name is edited and ends if the rename changes the list (`visibleUndoOffer`). The button still undoes only its own remove (`canUndo`).
   - Test: `cancelledRenameKeepsUndoOffer`, "a rename that is cancelled leaves the Undo offer: hidden while the name is edited, back after".
   - Before the fix: I first added `startRename` returning `(id, nil)`, the old behaviour. The test failed at the "offer is back after cancel" expectation (the visible offer was `nil`). With `(id, undoOffer)` it passes.
3. **Item 2, commit `a7aad1f`.**
   - `AppState` (`Chronobar/App/AppState.swift`) has a new `let zonesRestored = PassthroughSubject<[UUID], Never>()`. `restoreZones` sends the ids it put back, at its end. It sends once per undo that puts anything back, and nothing when nothing comes back (for example when the place was added again since).
   - Both ⌘Z and the window's Undo button undo through the window's undo manager, which calls `restoreZones`, so both reach the signal.
   - The window listens with `.onReceive(appState.zonesRestored)` on its outer `VStack` and selects `WorldClockWindowView.selectionAfterRestore(_:in:)`: the first restored location in the order shown.
   - The Undo button's own line that set the selection is gone, so there is one path for both. It still sets `isListFocused = true`.
   - Tests: `undoSelectsTheLocationItBringsBack` checks the signal after an undo, that it is sent again after a redo and a second undo, and the selection it gives. `selectionAfterRestoringSeveralOrNone` checks that after restoring two, the first in the order shown is picked whatever order the ids come in; that an unknown id gives `nil`; and that an undo that puts nothing back sends nothing.
   - Before the fix: with the subject declared but `send` left out, both tests failed (nothing was sent). On `main` they would not compile, because neither the subject nor the function exists there. With the `send` line they pass.
4. **Item 5, commit `3e4d46a`.** **I made the test check every case its comment promises.** I did not change the comment to match. `undoOfferVisibility` now checks, each from a fresh remove so that one cannot hide another, that the offer stands before and is gone after each of: a rename, a new base, an add, and the undo itself. Before, it checked only the rename. The comment now also says each case is checked on its own.

## Not done
In this order:

1. **Item 3, the Undo button's size.** It is `Button("Undo").buttonStyle(.bordered).fixedSize()` in `undoControl(_:)` in `WorldClockWindowView.swift`: about 22 points tall. The bar's other buttons are 40 by 32 hit areas (`barButton(...)`, `.frame(width: 40, height: 32)` with `.contentShape(Rectangle())`, borderless icon buttons). Make the Undo target at least as large as the bar's (40 by 32), keeping it a native, labelled Undo button. Keep its accessibility label "Undo remove <name>" and its help "Put <name> back (⌘Z)". **This changes a screen, so the screen rules apply** (see "Screen rules for item 3" below).
2. **Item 4, the silent clear.** In `undo(_:)` in `WorldClockWindowView.swift`, when `canUndo` is false (the top of the undo stack is no longer this remove), the code sets `undoOffer = nil` and says nothing. Give the person a message instead of a silent clear, and add a unit test for the decision (use a static function, as the file does). The test should fail before the fix and pass after it. **The message's wording, where it shows and how long it stays are not decided.** See "Conventions still open".
3. **The checks**, in the order `CLAUDE.md` gives:
   - zeroe-agentic `reuse-review` skill on the diff;
   - gstack `/build-check` (in session 08 it found no declared checks and ran nothing; then `scripts/test.sh` and `swift build` stand in);
   - gstack `/review`, applying the zeroe-agentic `security-review` checklist;
   - `/qa`, tested against the acceptance criteria as the `qa-review` skill describes. gstack's `/qa` cannot drive a native macOS app, so say so and give your own evidence.
   - Then the self-check the spec asks for before the pull request: **run Zeroe's `zeroe-agentic:security-review` and `zeroe-agentic:qa-review` skills on the diff.** gstack's `/review` may run as an extra pass, but it does not apply Zeroe's checklist (CB-8, resolved 7 December 2026).
   - Then everything under "Check it yourself" below.
4. **The Ledger close-out**, with `/ledger close`:
   - Write `docs/briefs/SESSION-12-close-out.md`, with **Brief:** pointing to `BRIEF-session-12-cb22-undo-notes.md`.
   - Say the session spanned a handoff between two workers, and give both parts' commits and test counts.
   - Reconcile `docs/CHRONOBAR_BUILD_STATUS.md`. The Undo on Remove row is at line 53. Mark it "Current once PR #<n> merges", as earlier sessions did.
   - Bump `.ledger/ledger.json` `session` to 12.
   - Add an `Effort:` line if you can see the figures. If you cannot (part 1 could not: it has no `/cost` or status line), say so, as session 08's close-out does. Add a `PR:` line.
   - Ledger's usage guard stays skipped (it downloads a package); say so in one line.
   - Mirror is `none`, so nothing publishes.
   - Session 06 ("the small open items from earlier reviews") also touched `docs/bugs/bugs_log.md`. Decide whether these review notes belong there. If you add them, that file joins the list of files you touch, and the PR should say why.
5. **The open item.** In `CHRONOBAR_OPEN_ITEMS.md`, move CB-22 from Open to "Resolved (carried for the resolution trail)". Keep its ID. Add a one-line resolution that names the PR and says what each of the five notes became. Follow the style of the resolved entries already there. Resolved means merged; it is not in a release.
6. **The pull request.**
   - Open it with `gh pr create` into `main`, with the title **"fix(undo): the review notes on Undo on remove (CB-22)"**.
   - `CLAUDE.md` says to open it with `/gstack-ship`, but that writes `VERSION` and `CHANGELOG`, which are not on the file list. Sessions 02 to 11 used `gh pr create` and said why in the description. Do the same.
   - It changes no rules file and no workflow, so the coordinator merges it after review. Never merge it yourself.
   - The description holds:
     - what changed and why;
     - how it was checked, with the commands and their output (including before and after test counts: 212/204 run/8 skipped before; 215/207/8 after part 1; yours after part 2);
     - super-designer's tables and the named modes (see below);
     - the screenshots;
     - what is left open;
     - the output of `git diff --stat origin/main...HEAD`;
     - **a section "Was the handoff note enough?"**, written by you: what was missing or wrong in this note, and whether you had to ask anything.
   - PR #10's description (`gh pr view 10`) has the sections and the super-designer table layout to copy.
   - After `gh pr create`, put the PR number into the close-out's `PR:` line and into the scoreboard's "once PR #<n> merges". Commit and push that one change.
7. **worker_done** to the coordinator, with the pull request URL, using the `orca orchestration send ... --type worker_done` command from your own preamble.

## Next step
Run `git log --oneline origin/main..HEAD` and confirm the commits above. Then run `scripts/test.sh` from the repo root (give the script's full path in the command, as the notes for this Mac say) and confirm "215 tests in 18 suites passed". Then open `/ledger open` as the handoff skill says (see "Decisions" about the session number), read `undoControl(_:)` and `undo(_:)` in `Chronobar/Views/Window/WorldClockWindowView.swift`, and start item 3.

## Screen rules for item 3 (and item 4 if its message shows on screen)
- `CLAUDE.md`: native macOS, Apple's Human Interface Guidelines, system fonts, SF Symbols and system colours. No web design system. **Run super-designer (`anthropic-skills:super-designer`) on every screen change: Build then Ship gate while building, Review mode at review. Its tables go in the pull request, and name each mode used.** It is written around shadcn and web UI. Apply its craft passes to the native SwiftUI view, as PR #10 did.
- **Screenshots come from the command line**: `scripts/snapshots.sh` (it runs `SNAPSHOTS=1 scripts/test.sh --filter SnapshotTests`). It draws each view in an offscreen `NSHostingView` and writes PNGs to `docs/screenshots/`. It needs no screen-recording permission, but it does need a logged-in GUI session.
- The Undo control's screenshot is `renderUndo` in `Tests/ChronobarTests/SnapshotTests.swift`, which writes `docs/screenshots/window-undo-light.png` and `window-undo-dark.png`. Item 3 should change those two files.
- If item 4's message shows on screen, consider a snapshot of it too (a new `render...` test and PNGs).
- `scripts/snapshots.sh` rewrites **every** PNG. Commit only the ones your change is meant to change. Check the others with `git status` and `git diff --stat`. If others change byte-for-byte with no visible difference, leave them out and say so.
- Note the file list (below): the spec's diff check names "the app and test files for CB-22", but the screen rules need the two changed screenshots, as PR #10 had. Include them and say why in the PR. If unsure, ask the coordinator (see "Notes for this Mac").

## Conventions still open (decide each, write the decision in the close-out and the PR)
- **Item 4's message, its wording.** Not decided. It should say what happened and what to do. One possible wording, only a suggestion: "Can't undo: something else was done after the remove. Use Edit > Undo." The repo's tone: plain sentences, place names in full, no exclamation marks. The existing words are "Removed London" in the bar, and the VoiceOver announcement "Removed London. Command-Z to undo."
- **Item 4's message, where it shows.** Not decided. The natural place is the action bar, where the "Removed <name>" text and the Undo button are now (`undoControl(_:)`). VoiceOver must hear it too: `announceRemoval(of:)` shows how (`NSAccessibility.post(... .announcementRequested ...)`).
- **Item 4's message, how long it stays.** Not decided. **Care:** the app's idle targets (from task 2, checked with `scripts/measure.sh`) are CPU at most 0.1%, footprint at most 60 MB and at most one wake-up a minute. The offer is worked out at each redraw "so it needs no timer and no observer" (the comment on `visibleUndoOffer`). A message that disappears after a few seconds needs a timer. If you add one, it must run only while the message shows, and you should run `scripts/measure.sh` and report the numbers. A message that stays until the next change to the list, or until the next click, needs no timer.
- **Item 4, whether the offer ends with the message or stays.** Today the offer ends. Decide whether the message replaces it, and whether the Undo button stays.
- **Item 3, the exact look.** Not decided. The options include:
  - `.controlSize(.large)` on the bordered button;
  - a `.frame(minWidth: 40, minHeight: 32)` label with `.contentShape(Rectangle())`, as `barButton` does. Note that a bordered button's hit area may stay at its bezel (unverified);
  - a borderless text button like the bar's.
  Let super-designer's Build pass pick, and keep it visibly the one Undo control.
- **The handoff note after merge.** The handoff skill says to delete a task-level note in the PR that merges the task. The notes for this Mac say "Delete nothing", and the earlier note `handoffs/2026-12-06-dst-view.md` was kept on `main` as evidence for the retro. Keep this note in the branch and say so in the PR, unless the coordinator tells you otherwise.

## Files the pull request may touch
- `Chronobar/Views/Window/WorldClockWindowView.swift`, `Chronobar/App/AppState.swift`, `Tests/ChronobarTests/UndoRemoveTests.swift`. The spec says "the Swift files under `Sources/` and `Tests/`": this repo has no `Sources/` folder. The app's sources are under `Chronobar/` (see `Package.swift`).
- `Tests/ChronobarTests/SnapshotTests.swift`, only if item 4 gets a screenshot.
- `docs/screenshots/window-undo-light.png` and `window-undo-dark.png` (item 3), plus any new PNG for item 4's message.
- `CHRONOBAR_OPEN_ITEMS.md` (part 2 only: CB-22 resolved).
- This note, `handoffs/2026-12-07-cb22-undo-notes.md`.
- This session's Ledger files: `docs/briefs/BRIEF-session-12-cb22-undo-notes.md`, `docs/briefs/SESSION-12-close-out.md`, `docs/CHRONOBAR_BUILD_STATUS.md`, `.ledger/ledger.json` (and `docs/bugs/bugs_log.md` only if you decide the close needs it).
- Nothing else. **No rules file** (`CLAUDE.md`, `CHRONOBAR-CONTRACT.md`, the skills) and **no workflow** (`.github/`). That is why the coordinator merges it after review. No `VERSION` and no `CHANGELOG`.

## Check it yourself (before the pull request; from the spec)
- `scripts/test.sh` passes, with counts no lower than `main`'s (212 tests in 18 suites, 204 run, 8 skipped).
- `git diff --stat origin/main...HEAD` shows only the app and test files for CB-22, `CHRONOBAR_OPEN_ITEMS.md` (part 2 only), the handoff note and this session's Ledger files (plus the screenshots item 3 changes; see above).
- `git grep -n -E 'task_[0-9a-f]{6,}|ctx_[0-9a-f]{6,}|/[U]sers/|/private/[t]mp'` finds nothing in your changes. This is the spec's pattern, with the U of the home folder and the t of the temporary folder in brackets. It matches exactly the same text, but this note no longer matches itself. Check your changes only, for example by piping `git diff origin/main...HEAD` through `grep -n -E` with that pattern, because older files may match on their own. At the end of part 1 it found nothing in the branch's diff. Never write a real task or dispatch id, or a path on this Mac, into any file.
- In part 2: the checks workflow (`.github/workflows/2026-12-06-checks.yml`, job "Test, build and check the app") passes on the pull request. Watch it with `gh pr checks <n>`. It runs `scripts/test.sh`, `scripts/build-app.sh`, `codesign --verify --deep --strict dist/Chronobar.app`, and a check that the entitlements are the App Sandbox alone with no network key. So also run `scripts/build-app.sh` locally first.
- The self-check: run `zeroe-agentic:security-review` and `zeroe-agentic:qa-review` on the diff (gstack `/review` only as an extra pass; CB-8).

## Notes for this Mac (copied from the spec; you are not given them otherwise)
- Xcode is not installed, only the Command Line Tools. Build and test with `scripts/test.sh`; screenshots with the repo's command-line screenshot script (`scripts/snapshots.sh`).
- A safety hook reads every Bash command. Write and change files with the Write and Edit tools, never `cat <<EOF` or a script inside Bash. When a search pattern names a command such as `rm`, write the pattern to a file and run `grep -f <file>`. Write program paths out in full, not as `$VAR/script`. Delete nothing.
- If a gstack skill asks a setup question, such as telemetry or installing a hook, skip it or answer no. Never change a machine setting.
- Never use AskUserQuestion. For a question this note and the repo do not answer, use the orchestration `ask` command from your preamble and wait. Ledger's `open` shows the brief for an eyeball pass. Nobody is watching, so do not wait. The coordinator's spec, restated here and in the brief, is the approved intent.
- In the close-out, add an `Effort:` line if you can see the figures, and a `PR:` line. After `gh pr create`, put the PR number into the close-out and the scoreboard, then commit and push that one change.
- The pull request description says what changed and why; how it was checked, with the commands and their output; what is left open; `git diff --stat origin/main...HEAD`; and a section "Was the handoff note enough?" written by the part 2 worker. Finish with worker_done and the pull request URL.
- Stop at the open pull request. Never merge, never push to `main` or `prod`, no pull request into `prod`, no release, tag or deploy.

## Decisions
- **The session number.** The brief is already written for session 12 and `.ledger/ledger.json` stays at 11 until the close. When you run `/ledger open`, it will propose 12 again. **Do not write a second brief.** Use the existing one: it already covers both parts. Append nothing to it unless something changed, and if it did, add a dated line (briefs are append-only).
- **Item 1's test needed a seam.** `startRenaming` is a private view method, and SwiftUI views are not driven in this repo's tests. So the decision moved into `static func startRename(_:undoOffer:)`, which the test calls, as the earlier Delete-key fix did with `locationToRemove`.
- **Item 2 uses a signal from `AppState`, not a callback through `removeZones`.** ⌘Z calls the closure registered in `removeZones` directly, so the view never sees it. A `PassthroughSubject` fires for every restore, even the same location twice in a row, which a `@Published` value compared with `onChange` would miss. It also covers the Undo button, so its own selection line was removed to keep one path.
- **After several are restored, the first in the order shown is selected.** The window removes one at a time, so in practice it is the one location. The rule only matters for `AppState` callers that restore several.
- **Item 5: the test was extended, not the comment cut.** Each case runs from its own fresh fixture.
- Commit style, as in the repo: Conventional Commits, lower case, a first line that says what changed, a one or two line body saying why, and the co-author line `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` (from the session's attribution reminder; use your own session's line if it differs). PR bodies end with "🤖 Generated with [Claude Code](https://claude.com/claude-code)".

## Tried and failed
- My first version of item 2's tests read `log.sent[0]`. Without the fix, that crashed the whole test run (index out of range) instead of failing one test. It now uses `try #require(log.sent.first)`. Nothing else failed.

## Blocked on
Nothing, and no one.

## Unverified (labelled assumptions; check before relying on them)
- **The `.onReceive` wiring has not been seen in a real window.** The unit tests check the signal and the selection function, not the SwiftUI view. I assume `.onReceive` sets `selection` when ⌘Z or the Undo button undoes a remove, and that the List then shows it selected. Nobody has driven the real window by keyboard (CB-9 is still open). If you build and launch the app (`scripts/build-app.sh`, then `open -n dist/Chronobar.app`, and quit only that PID: the person's own Chronobar may be running from `/Applications`, so leave it alone), try remove, ⌘Z, Delete and say what happened.
- **Item 1 makes item 4 more likely.** Assumption: after a rename that is cancelled, the text field's typing may stay on the window's undo stack above the remove. Before item 1, starting a rename cleared the offer, so this never showed. Now the offer shows again after the cancel, and a click on Undo would find "Typing" on top and clear the offer silently. That is exactly item 4. I did not check whether AppKit removes the typing actions when editing ends. Item 4's message covers both cases. Mention this in the PR.
- **After a redo** (Shift-⌘Z removes the location again), the selection still points at the removed id, so nothing is selected. That was true before this branch too and is not part of CB-22. Leave it, and list it as open in the PR if you agree.
- **Whether `scripts/snapshots.sh` rewrites unchanged PNGs byte for byte**: not checked on this branch.
- **The bordered button's hit area** with a larger frame: not checked (see item 3's options).

## Where things are
- The queue item: `CHRONOBAR_OPEN_ITEMS.md`, "### CB-22".
- PR #10 (the original Undo on remove): `gh pr view 10`. Its review notes are CB-22.
- Code: `Chronobar/Views/Window/WorldClockWindowView.swift`: `undoControl(_:)`, `undo(_:)`, `canUndo`, `visibleUndoOffer`, `startRename`, `selectionAfterRestore`, `barButton`, `announceRemoval`. And `Chronobar/App/AppState.swift`: `removeZones`, `restoreZones`, `zonesRestored`, `removeActionName`.
- Tests: `Tests/ChronobarTests/UndoRemoveTests.swift` (the `Fixture` there gives each test its own in-memory store and undo manager; `RestoredLog` collects `zonesRestored`). Snapshots are in `Tests/ChronobarTests/SnapshotTests.swift` (`renderUndo`). Helpers are in `TestSupport.swift`.
- Scripts: `scripts/test.sh`, `scripts/build-app.sh`, `scripts/snapshots.sh`, `scripts/measure.sh`.
- Ledger: the brief `docs/briefs/BRIEF-session-12-cb22-undo-notes.md`; the scoreboard `docs/CHRONOBAR_BUILD_STATUS.md`; the config `.ledger/ledger.json`; the Contract `CHRONOBAR-CONTRACT.md` (read it). Session 11's close-out `docs/briefs/SESSION-11-close-out.md` shows the current shape of a close-out.
- Rules: `CLAUDE.md`, `CHRONOBAR-CONTRACT.md`, the zeroe-agentic skills (`handoff`, `house-conventions`, `reuse-review`, `security-review`, `qa-review`). No secrets are involved anywhere in this task.
