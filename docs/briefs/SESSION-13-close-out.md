# SESSION-13 — a notice when the saved list could not be read (CB-21) — Close-out

**Type:** outcome · **Date:** 2026-12-07 · **Brief:** [`BRIEF-session-13-cb21-unreadable-notice.md`](./BRIEF-session-13-cb21-unreadable-notice.md)

**Disposition:** **DONE**, with the gaps below. The Chronobar window now says when the saved places could not be read, offers the kept data as text, and can be dismissed. CB-21 is resolved once the pull request merges. One part of the spec changed by the coordinator's decision at the start: "Copy to Clipboard" in place of "Save a Copy…". The coordinator merges the pull request (it changes no rules file or workflow).

**PR:** #16 — "feat(window): say when the saved places could not be read (CB-21)"
**Effort:** not measured. This worker cannot see token totals or active time (no `/cost` or status line). By commit times the session ran on 7 December 2026.

## What was built — the arc
- `cfd0b70` opened the session with the brief, after the coordinator's answer on the save panel.
- `2df202c`, the data side:
  - `PersistenceService.keptUnreadableSaves()` reads the kept copies back, the first before the latest, as their stored bytes. A value that is not data (a string written by hand) becomes the XML property list the preferences file holds.
  - `UnreadableSaveNotice` (new, `Chronobar/Models/`) holds the copies, the wording and the clipboard text.
  - `AppState.unreadableSaveNotice` is read once at launch, after `loadZones`. `AppState.dismissUnreadableSaveNotice()` saves the copies' fingerprint (each copy's name and SHA-256) under `chronobar.savedZones.unreadable.dismissed`, the only key it writes.
  - `UnreadableSaveNoticeTests` holds nine tests. `AppStateTests.failedLaunch` now also returns the state, so the new tests launch the same way.
- `9d17cb4`, the screen:
  - `UnreadableSaveNoticeView` sits above the list in `WorldClockWindowView`, between two dividers, and never in the menu bar panel. It shows a warning symbol, the title "Your saved places could not be read" and one paragraph (two wordings: one copy or two), with "Copy to Clipboard" and "Dismiss" as standard large push buttons.
  - The copy confirms in place ("Copied", with a checkmark) and to VoiceOver ("Copied to the clipboard.").
  - `WorldClockWindowView.announce` became static, so the notice reuses it.
  - Six screenshots: one copy and two copies at 560 points, and two copies at 460 points, in light and dark.
- The close (this commit), in the Ledger files:
  - CB-21 moved to resolved.
  - CB-25 added (the Undo button's height is set per macOS version, not per SDK).
  - CB-9 gets session 12's three checks and session 13's notice check.
  - CB-22 and its scoreboard row are marked merged (PR #15, `d93453b`).

## Decisions & assumptions
- **Copy to Clipboard, not Save a Copy (asked, decided by the coordinator, decision 32).** A sandboxed app needs `com.apple.security.files.user-selected.read-write` to show a save panel (Apple's entitlement reference). Without it, AppKit refuses to show the panel. The checks workflow allows the App Sandbox alone, and `docs/privacy.md` promises no file access. The coordinator chose B: keep the sandbox, and put the kept data on the pasteboard as text.
  - Bytes that are valid UTF-8 go as they are. The text is checked to give back the very bytes: a test showed Foundation drops a leading byte-order mark, so such data goes as base64.
  - Any other bytes go as base64.
  - Each copy sits under a label line naming it ("first copy", "latest copy") and the encoding. Two copies share one paste, separated by a blank line.
  - The entitlements, the workflow, `docs/privacy.md` and the Xcode project are untouched.
- **A value that is not data** (CB-20 keeps it whatever its type) is offered as the XML property list that the preferences file stores. That is the nearest thing to "the bytes as stored" for a string or number.
- **Dismiss is remembered by digest, not by a copy of the data,** so the person's places are not stored a third time. The fingerprint changes when the latest copy is added or replaced, so a new, different unreadable save brings the notice back. The same save read again is "already kept" and does not.
- **The notice shows whenever a copy is kept and not dismissed,** not only on the launch that kept it. After the person changes the list, the save reads again, but the old data is still kept, so the notice still applies.
- **The look.** It is an inline strip on the window background, not a card, a modal or a coloured banner, so it reads as part of the window. The orange triangle matches the orange the header already uses and is hidden from VoiceOver, because the title says it. Text is in the primary label colour: the secondary one is under 4.5:1 on the window background, as session 12 found.
  - The buttons are standard push buttons at the large control size: about 28 points high on macOS 26, measured from the 2x screenshots. That is nearer the action bar's 32-point targets than the regular size's 24.
  - No height is set per macOS version, so CB-25's trap does not apply. Their size on macOS 13 to 15 is not measured.
  - Neither button is filled: the window's main work is the list, and both actions are secondary.
- **VoiceOver.** The notice is a group labelled "Saved places notice". The title has the heading trait. The buttons say "Copy the old data to the clipboard" (or "Copy both copies of the old data to the clipboard") and "Dismiss this notice".
- **CB-25's wording** says the padding "seems to follow the SDK". That is the review's reading, and it is unchecked, so the item says unchecked.
- **One rule slip.** Making `announce` static was done with a `sed -i` in Bash, not with the Edit tool as `CLAUDE.md` asks. The change is three lines and is in `9d17cb4`. Every later file change used Write or Edit.
- **gstack.** `/build-check`, `/review` and `/qa` were not run. The spec makes Zeroe's own skills the self-check (CB-8 found gstack's do not apply Zeroe's checklists), `/qa` cannot drive a native app, and the worker brief allows no subagents. Ledger's usage guard (`npx -y ccusage`) was skipped in the loop, because it downloads a package. The mirror is `none`, so nothing is published.

## Review
- **super-designer:** Build, then Ship gate. Ship gate fixed:
  - The title alone is now the VoiceOver heading; it had been the whole paragraph.
  - The buttons' size comment states the measured height.
  - A 460-point screenshot was added.

  It left one Low suggestion: at 460 points the two-copy message ends on one word ("places."). The tables are in the pull request.
- **zeroe-agentic reuse-review** (by hand with `grep`; the repo names no duplicate-code tool): PASS, 0 blocking, 2 notes.
  - The two `NSPasteboard` lines repeat `QuickActionsView.copyAllTimes`, with the reason in a comment.
  - CryptoKit is a system framework, not a new dependency.
- **zeroe-agentic security-review:** PASS, 0 blocking, 3 notes:
  - The copied text holds the person's own places, copied only on their click; Universal Clipboard may pass it to their other devices.
  - `docs/privacy.md` does not list the new `.dismissed` key.
  - The entitlements are unchanged.
- **zeroe-agentic qa-review:** PASS, 0 blocking, 2 notes. Every criterion passes by unit test or screenshot. The real window and VoiceOver were not run live (CB-9), and the buttons' size on macOS 13 to 15 is unmeasured.

## Evidence
- `scripts/test.sh`:
  - **Before:** `main` at `d93453b`, run this session in a scratch worktree: 218 tests in 18 suites passed, 209 run, 9 skipped.
  - **After:** **228 tests in 19 suites passed, 218 run, 10 skipped.** Every test name that passed on `main` passes here. The new skip is the notice's screenshot test, which runs under `scripts/snapshots.sh`.
- **The tests fail without the change.** Against `main` they do not compile (no notice exists). Against four deliberate breaks of this branch, each restored afterwards:
  - With no notice set at launch, 5 of the 9 fail.
  - With Dismiss not saved, the Dismiss test fails, and so does the kept-copy test (it expects the `.dismissed` key).
  - With the UTF-8 check removed, the base64 test fails on a byte-order mark.
  - With Dismiss also deleting the latest copy, the kept-copy test fails.
- `scripts/snapshots.sh`: 6 tests passed. Six new `window-unreadable-notice-*.png` were written, and no other PNG changed.
- `scripts/build-app.sh`: 2.0.0, arm64 and x86_64. `codesign --verify --deep --strict dist/Chronobar.app`: OK. Entitlements: `{"com.apple.security.app-sandbox":true}`.

## Known gaps / still open
- **The real window was not driven, and VoiceOver was not heard.** The guard refuses Orca's computer-use commands here. CB-9 carries the check, with a `defaults write` that makes the saved list unreadable.
- **`docs/privacy.md`** lists the two kept-copy keys but not `chronobar.savedZones.unreadable.dismissed`. It was outside this session's files; a one-row follow-up.
- **The buttons on macOS 13 to 15** are drawn by the system style at the large size and were not seen there. The checks workflow runs the tests on macOS 15 but draws no screenshot.
- **The 460-point widow** (above), Low.

## What's next
The coordinator reviews the pull request, checks the `macos-15` checks run, and merges it. CB-9's walk now has the notice in it. The `privacy.md` row and CB-25 wait for the coordinator's call.

## Addendum (7 December 2026, after PR #16 opened)
- **The first checks run on PR #16 failed** on one test.
  - On the `macos-15` runner, `base64RoundTrip` expected base64 for data that starts with a UTF-8 byte-order mark, but got UTF-8 text.
  - There, Foundation keeps the mark when it decodes. On this Mac (macOS 26) it drops it.
  - The code was right on both: the bytes-unchanged check sends the text when it keeps the bytes and base64 when it does not. The test assumed this Mac's behaviour.
- **The fix is in the test only.** `base64RoundTrip` now checks invalid UTF-8 alone. A new test, `byteOrderMarkKept`, accepts either form as long as it gives back the exact bytes.
  - `scripts/test.sh`: **229 tests in 19 suites passed, 219 run, 10 skipped.**
  - The UTF-8-check mutation above was caught by `base64RoundTrip` on this Mac. It is now caught by `byteOrderMarkKept` on this Mac only, since on macOS 15 the text keeps the mark.
- **The second checks run (on `0620bac`) passed:** 229 tests, then the build, the signature and the entitlements steps.
- **`docs/privacy.md` now lists `chronobar.savedZones.unreadable.dismissed`,** at the coordinator's request after review. The new row in its table of stored settings says the key is written only by Dismiss, that it holds a fingerprint (a SHA-256 digest of each kept copy) with no place names or coordinates, and that it stays on the Mac. This closes the privacy gap listed under "Known gaps" above. Only that row was added to the file.
