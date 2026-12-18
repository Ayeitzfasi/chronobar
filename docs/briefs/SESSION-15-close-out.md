# SESSION-15 — tidy the CB-9 test steps and the privacy page (PR #17's review) — Close-out

**Type:** outcome · **Date:** 2026-12-07 · **Brief:** [`BRIEF-session-15-cb9-privacy-tidy.md`](./BRIEF-session-15-cb9-privacy-tidy.md)

**Disposition:** **DONE**, with the gaps below. The three changes from the coordinator's decisions on PR #17's review notes are in: CB-9's backup and restore steps are safe for a tester's data, the privacy page says plainly that Chronobar never sends the kept copies anywhere, and the misplaced test comment has its own line. No app code changed. The coordinator merges the pull request (it changes no rules file or workflow).

**PR:** #18 — "docs(privacy): safer CB-9 test steps and one clear line on kept copies"
**Effort:** not measured. This worker cannot see token totals or active time (no `/cost` or status line). By commit times the session ran on 7 December 2026.

## What was built — the arc
- `5bd7c1a` opened the session with the brief.
- `3bb5cf1`, `CHRONOBAR_OPEN_ITEMS.md`, CB-9's session 13 check. The check's expected results come first and are unchanged. Then seven numbered steps, each command in full:
  1. quit Chronobar;
  2. `defaults export` with the sandbox container's preferences path, the same path the `write` step already used, into `~/chronobar-preferences-backup.plist`;
  3. `defaults read ~/chronobar-preferences-backup` must list `chronobar.savedZones`, or the tester stops and changes nothing; they also note which of the three `chronobar.savedZones.unreadable*` keys the backup already holds;
  4. `defaults write … chronobar.savedZones -string broken`, then the checks;
  5. quit, then `defaults import` with the same container path;
  6. `defaults delete` for each key the check added and the backup lacked;
  7. `rm ~/chronobar-preferences-backup.plist`, because the backup holds the tester's places and prayer settings.
- `fa6c5c0`, `docs/privacy.md`. The kept-copies row now says "Chronobar itself never sends them anywhere" and points to the clipboard note below the table. The panel's Copy button (`QuickActionsView.copyAllTimes`) also writes to `NSPasteboard.general`, so the clipboard sentence now names both buttons: the panel's **Copy**, which copies each place's name, time and day, and the notice's **Copy to Clipboard**, which copies the kept data. It keeps the Universal Clipboard line. Copy to Clipboard stays a normal clipboard write.
- `94c7c6f`, `Tests/ChronobarTests/SnapshotTests.swift`. The comment "A later launch with a different save that could not be read either: two copies." moves from the end of line 186 to a line of its own. No code changed.
- The close (this commit): this close-out, the scoreboard (session 14 now Current from git: PR #17, merge commit `5c199a6`) and `.ledger/ledger.json`.

## Decisions & assumptions
*Added in session 16:* the step numbers in this section are from the first round's seven steps. The "Fix round" section at the end describes how the steps became nine; the current steps are in CB-9.

- **`chronobar.savedZones.unreadable.latest` is in step 6 too, but only in its one case.** The spec named `.unreadable` and `.unreadable.dismissed`. If the tester's backup already held a different `.unreadable`, the broken save goes under `.latest`. The import puts `.unreadable` back but leaves the new `.latest`. So step 6 deletes `.latest` only when the backup had `.unreadable` but not `.latest`. This is a small addition, made so the steps leave nothing behind in that case too.
- **The `defaults` syntax comes from this Mac's `defaults help` and `man defaults`.** A domain may be a path to a plist with the `.plist` extension left off (`man defaults`, "filepath", which uses a container path as its example). `export` and `import` take a domain and a file path. So the backup is read as `~/chronobar-preferences-backup` and written or removed as `~/chronobar-preferences-backup.plist`. Session 14 saw `defaults import` leave a key added after the export, and step 6 is there for that. The steps never say whether `import` replaces the whole domain: a "does not exist" reply in step 6 is harmless either way.
- **The steps were not run on this Mac,** as the spec says. They are written for a person, and they use `~`.
- **gstack.** `/build-check`, `/review` and `/qa` were not run as skills. Their steps were done by hand: `scripts/test.sh`, `scripts/build-app.sh` with `codesign` and the entitlements, and Zeroe's own security and QA reviews, which the spec makes the self-check (decision 45). `/gstack-ship` was not used, because it bumps VERSION and CHANGELOG (accepted in PR #17's review). Ledger's usage guard (`npx -y ccusage`) was skipped in the loop, because it downloads a package. The mirror is `none`, so nothing is published.

## Review
*Added in session 16:* this section reviews the first round, and its step numbers are from the first round's seven steps. The "Fix round" section at the end describes how the steps became nine; the current steps are in CB-9.

- **zeroe-agentic security-review:** PASS, 0 blocking, 1 note. No new code, data flow, entitlement or dependency. Every `defaults delete` names a key, never the bare domain. The note: the backup sits in `~` until step 7, which says why it must be deleted.
- **zeroe-agentic qa-review:** PASS, 0 blocking, 1 note. Each criterion was checked by reading and by commands: one path form in the three steps, the check before the `write`, the cleanup, the deletion last, the privacy row and sentence, and the comment on its own line. The extra checks were a tester with no saved list (step 3 stops), a key absent at delete time (harmless), and the build and signature. The note: the steps were not run on a Mac with the app.
- **reuse-review:** not needed. No code was added. The privacy sentence replaces the session 14 sentence; it does not add a second one.
- **super-designer:** not needed, because no screen changed.

## Evidence
- `scripts/test.sh`: **233 tests in 19 suites passed, 223 run, 10 skipped, 0 failed**, the same as `main` at `5c199a6`.
- `scripts/build-app.sh`: 2.0.0, arm64 and x86_64. `codesign --verify --deep --strict dist/Chronobar.app`: OK. Entitlements: `com.apple.security.app-sandbox` only.
- The spec's `git grep` for internal task and dispatch IDs and local paths, over the changed files: nothing.
- `git diff --stat origin/main...HEAD`: only `CHRONOBAR_OPEN_ITEMS.md`, `docs/privacy.md`, `Tests/ChronobarTests/SnapshotTests.swift`, `docs/CHRONOBAR_BUILD_STATUS.md`, `.ledger/ledger.json` and this session's brief and close-out.

## Known gaps / still open
- **CB-9's walk** still waits for a person with the app open, now with safer steps for the session 13 check.
- **CB-26** waits for the coordinator's call.

## What's next
The coordinator reviews the pull request, checks the checks run, and merges it.

## Fix round (after the coordinator's review of `874ba3e`)
The independent review blocked on one finding. The coordinator's decision 32 also asked for seven notes to be fixed in the same round.
1. **Blocking: the scoreboard's session 15 row** began with session 14's node text, left over from an edit that replaced only the end of the old row. Its Node cell now starts at "Session 15's tidy from PR #17's review". Session 14's row in the merged table already points to it.
2. **CB-9 now has nine steps, and the restore is proven before the backup is deleted.** The new step 8 runs `defaults read` on the container's `chronobar.savedZones`, which must match the backup's value and must not be `broken`. If it does not, the tester stops and keeps the backup.
3. **Step 3 reads the one key,** `defaults read ~/chronobar-preferences-backup chronobar.savedZones`, which fails if the key is missing.
4. **Two more testers are covered.**
   - A tester with no saved list adds one place, then starts again at the backup step.
   - The new step 4 reads the three `chronobar.savedZones.unreadable*` keys from the backup. If `.unreadable` is `broken`, or `.dismissed` exists, the tester deletes it before the `write`, so the notice can appear. The import puts those keys back afterwards, and step 7 skips keys the backup held.
5. **Session 14's checks happen in step 5,** while the notice is on screen, with Dismiss last.
6. **Steps 2 and 6 (the container-path `export` and `import`) are marked unverified** until a person has run them once on a Mac with the app.
7. **The work queue's "Last reconciled" line** names session 15.
8. **This close-out** names `.ledger/ledger.json` where it said "the sync map".

The arc above describes the first round's seven steps. It is kept as written, and this section supersedes it.

*Added in session 16:* the fix round's own self-check (zeroe-agentic security-review and qa-review on `3f8c2c9`) was not recorded: this close-out, PR #18's description and the commit message do not show it. The coordinator's second review of `3f8c2c9` passed, with 0 blocking findings.
