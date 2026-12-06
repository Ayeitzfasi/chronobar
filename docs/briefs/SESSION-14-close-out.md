# SESSION-14 — polish the unreadable-save notice (CB-21 follow-ups) — Close-out

**Type:** outcome · **Date:** 2026-12-07 · **Brief:** [`BRIEF-session-14-cb21-notice-polish.md`](./BRIEF-session-14-cb21-notice-polish.md)

**Disposition:** **DONE**, with the gaps below. The review notes on PR #16 that change what a person sees or does are in. The Copy button keeps its size after a copy, and its spoken name is its visible text. The Dismiss tooltip and the message say what happens and who the copy is for. The privacy page and CB-9's check are updated, and CB-26 lists the other buttons with the same naming pattern. The coordinator merges the pull request (it changes no rules file or workflow).

**PR:** #17 — "fix(window): steadier Copy button and clearer words in the unreadable-save notice"
**Effort:** not measured. This worker cannot see token totals or active time (no `/cost` or status line). By commit times the session ran on 7 December 2026.

## What was built — the arc
- `9a3008d` opened the session with the brief.
- `65732f4`, the notice:
  - **The Copy button keeps its size (item 1).** The words stay "Copy to Clipboard" after a copy, and only the icon changes, from `doc.on.doc` to `checkmark`. Both symbols sit in one place, the unused one hidden, so the icon takes the larger of the two in both states. Without that, the checkmark, which is narrower and shorter, would still shift Dismiss by a few points. The button is the new `UnreadableSaveNoticeView.CopyButton`, so a test can size it.
  - **Why this option, not two stacked labels.** With "Copied" laid over "Copy to Clipboard", the button keeps its width, but its words change. Then the spoken name either changes too (and Voice Control's "Click Copy to Clipboard" stops working after a copy), or it disagrees with the screen. Keeping the words keeps the button, its spoken name and the screen in step. The checkmark in place, VoiceOver's "Copied to the clipboard." announcement and the new accessibility value "Copied" all say the copy worked.
  - **The spoken name (item 2)** is the visible text, `UnreadableSaveNotice.copyButtonTitle`. The longer wording moved to the tooltip, which VoiceOver reads as the hint: "Copy the old data to the clipboard as text", or "Copy both copies of the old data to the clipboard as text". `copySpokenLabel` is gone.
  - **The Dismiss tooltip (item 3)** is "Hide this notice. The old data stays on this Mac, but this notice will not offer it again." (`UnreadableSaveNotice.dismissHelp`). Dismiss stays final, with no Undo.
  - **The message (item 4)** uses the design reviewer's wording, for one copy and for two.
  - **The pasteboard comment (item 7):** "The same two calls as the panel's Copy button; not shared, as a helper would wrap two system calls and save nothing."
  - `UnreadableSaveNoticeView` takes `didCopy` in a new `init`, for the screenshot of the "Copied" state.
  - Four new tests in `UnreadableSaveNoticeTests`. The wording checks in `countsCopies` became prefix checks, because the exact text is now checked in `messages`.
  - Screenshots: the six notice screenshots re-rendered, and `window-unreadable-notice-copied-{light,dark}.png` added (the notice alone, at the window's 560-point width, after a copy).
- `726ebf3`, `docs/privacy.md` (item 5): one sentence. Copy to Clipboard puts the kept data on the clipboard as text, and macOS may share the clipboard with the person's other Apple devices through Universal Clipboard.
- `090c82c`, `CHRONOBAR_OPEN_ITEMS.md`:
  - **CB-9 (item 6).** Session 13's check now says to back up first with `defaults export com.chronobar.app ~/chronobar-preferences-backup.plist`, and, with Chronobar quit, to restore after with `defaults import`. It also says what import leaves behind. Session 14's live checks are added to the walk.
  - **CB-26 (item 8), severity low, trigger "at the coordinator's call".** Buttons whose spoken name does not contain their visible text: both "Add Location" buttons ("Add a location") and both "Now" buttons ("Back to live time"). Two more contain the text but do not start with it ("Settings" read as "Open settings", and the "Calculation method" picker read as "Prayer calculation method"). None is fixed.
- The close (this commit): this close-out, the scoreboard, CB-21's resolution line and the sync map.

## Decisions & assumptions
- **Keep the words, swap the icon** (above), not stacked labels. The spec left the choice to the worker.
- **The last sentence keeps "back".** At 460 points, neither message leaves one word alone on its last line on this Mac (macOS 26). The two-copy message ends on "loaded back as places.", three words on a line of their own. The one-copy message ends on a full line. That was checked from a one-copy render written only to the scratch folder, because the spec keeps the narrow screenshot to two copies.
- **`defaults export com.chronobar.app`, as the spec says.** On this Mac it read the same six keys as the sandbox container path that the `defaults write` step uses (counted, not printed), so the bundle ID reaches the container. On a throwaway domain in the scratch folder, `defaults import` put the backed-up key back and left a key added after the export. So CB-9 says the import does not remove the kept copies or the dismissed notice that the check adds.
- **The accessibility value "Copied" after a copy** is a small addition beyond the spec. It answers item 2's concern for a VoiceOver user who comes back to the button after the one-time announcement. It does not change the name.
- **The tests check what the code can measure.** Offscreen, SwiftUI's buttons have no AppKit button and no accessibility children until an assistive client asks (tried in a scratch probe, not committed). So the spoken-name test reads `CopyButton.title` and `spokenName`, which the view passes to `Label` and `.accessibilityLabel`. The size test measures `CopyButton` in an `NSHostingView` at the large control size, as `undoButtonSize` does for Undo.
- **Fail before, pass after, at run time, not by a compile error.** First the strings and the old button were moved where the tests reach them, with no change in behaviour. The four new tests then ran and failed with 13 issues: the button went from 163 by 30 to 95 by 28 after a copy, the spoken name did not start with the title, and the old wording was still there. Then the change was made, and they pass.
- **gstack.** `/build-check`, `/review` and `/qa` were not run as skills. Their steps were run by hand: `scripts/test.sh`, `scripts/build-app.sh` with `codesign` and the entitlements, and Zeroe's own security and QA reviews, which the spec makes the self-check (decision 45). `/qa` cannot drive a native app, and the worker brief allows no subagents. Ledger's usage guard (`npx -y ccusage`) was skipped in the loop, because it downloads a package. The mirror is `none`, so nothing is published.

## Review
- **super-designer:** Fix mode on the notice (light slop, polish only, keeping the native look), then Ship gate.
  - Fix closed the four findings from PR #16's design review: the Copy button's width (Medium: a control moving under the pointer), its spoken name (Medium), the Dismiss tooltip (Low), and the message not saying who can help (Low).
  - Ship gate found no High or Medium objective findings in the change. Contrast, symbols, spacing and type are unchanged, and there is no motion. The tables are in the pull request.
- **zeroe-agentic reuse-review** (by hand with `grep`; the repo names no duplicate-code tool): PASS, 0 blocking, 2 notes.
  - The two `NSPasteboard` lines repeat `QuickActionsView.copyAllTimes`, with the reason now in a comment.
  - The test's size helper uses the same one-line `fittingSize` idiom as `undoButtonSize`.
- **zeroe-agentic security-review:** PASS, 0 blocking, 0 notes. No new data flow, entitlement, dependency or logging. The clipboard disclosure is now in `docs/privacy.md`.
- **zeroe-agentic qa-review:** PASS, 0 blocking, 3 notes. VoiceOver and Voice Control were not heard live (CB-9). The wrapping at 460 points was seen on macOS 26 only. The checks run comes with the pull request.

## Evidence
- `scripts/test.sh`:
  - **Before:** `main` at `74a3f4b`, on this branch before any change: 229 tests in 19 suites passed, 219 run, 10 skipped.
  - **After:** **233 tests in 19 suites passed, 223 run, 10 skipped, 0 failed.** Every test name that passed before passes after. The four new ones:
    - "the Copy button is the same size before and after a copy, so Dismiss never moves under the pointer"
    - "the Copy button's spoken name starts with its visible text, before and after a copy, and the longer wording is its tooltip"
    - "the Dismiss tooltip says the notice will not offer the data again"
    - "the message says who the copied text is for, for one copy and for two"
- `scripts/snapshots.sh`: 6 tests passed. The six `window-unreadable-notice-*.png` changed, two `window-unreadable-notice-copied-*.png` are new, and no other PNG changed.
- **The screenshots show the same button places.** In `window-unreadable-notice-dark.png` and `window-unreadable-notice-copied-dark.png`, the Copy button runs from x 92 to 416 and Dismiss from 434 to 583 (pixels at 2x) in both.
- **Measured on two macOS versions.** The size test runs in the checks workflow on `macos-15` too, so the equal size is checked there by measurement, not from a screenshot.
- `scripts/build-app.sh`: 2.0.0, arm64 and x86_64. `codesign --verify --deep --strict dist/Chronobar.app`: OK. Entitlements: `{"com.apple.security.app-sandbox":true}`.
- `git grep -n -E 'task_[0-9a-f]{6,}|ctx_[0-9a-f]{6,}|/Users/|/private/tmp'` over the changed files: nothing.

## Known gaps / still open
- **The real window was not driven, and VoiceOver and Voice Control were not heard.** The guard refuses Orca's computer-use commands here. CB-9 carries the checks, now with a backup step.
- **The narrow layout on macOS 13 to 15** was not seen. The checks workflow runs the tests on macOS 15 but draws no screenshot, so the message may wrap differently there.
- **CB-26** waits for the coordinator's call.

## What's next
The coordinator reviews the pull request, checks the `macos-15` checks run, and merges it. CB-26 and CB-9's walk wait for their triggers.
