# SESSION-16 — a tighter CB-9 restore check and three release-checklist fixes (PR #18's review, CB-24) — Close-out

**Type:** outcome · **Date:** 2026-12-07 · **Brief:** [`BRIEF-session-16-cb9-cb24-tidy.md`](./BRIEF-session-16-cb9-cb24-tidy.md)

**Disposition:** **DONE**, with the gaps below. The CB-9 steps for session 13's check now set the container path once and stop at any doubt before the backup is deleted. Session 15's close-out says which step numbers it uses. The release checklist's step 3 quotes `'HEAD^2'` and checks `Tests`, and the deploy runbook matches today's `prod` and checklist. No app code changed. The coordinator merges the pull request (it changes no rules file or workflow).

**PR:** #19 — "docs: tighter CB-9 restore check and three release-checklist fixes"
**Effort:** not measured. This worker cannot see token totals or active time (no `/cost` or status line). By commit times the session ran on 7 December 2026.

## What was built — the arc
- `79f7c56` opened the session with the brief.
- `9b5b1ca`, `CHRONOBAR_OPEN_ITEMS.md`, CB-9's session 13 check (PR #18's review notes 1 to 4 and 7). Nine steps, as before, each command in full:
  1. quit Chronobar and set `P=~/Library/Containers/com.chronobar.app/Data/Library/Preferences/com.chronobar.app`; every later `defaults` step on the container uses `"$P"`, and one line says to type every step in the same Terminal window;
  2. `defaults export "$P" ~/chronobar-preferences-backup.plist`;
  3. `ls` the backup, then read `chronobar.savedZones` from it. If step 2 printed an error or the file is missing, stop and change nothing. Only "key does not exist" from a backup that exists means there is no saved list;
  4. unchanged apart from `"$P"`;
  5. the checks while the notice is on screen, with a pointer to the "Session 14 adds" sentence after step 9 (it said "the next sentence"). After Dismiss, quit and reopen Chronobar to confirm the notice stays hidden, then quit again;
  6. with Chronobar quit, `defaults import "$P" …`;
  7. unchanged apart from `"$P"`;
  8. the container's `chronobar.savedZones` must print exactly what the backup's prints, the length and the bytes `defaults` shows included, and not `broken`; if step 4 found `.latest` in the backup, that key is compared the same way; if any printed value is shortened or a pair differs, stop and keep the backup;
  9. unchanged.
  The "unverified" sentence now says session 14 ran `defaults export` once with the bundle-ID form (`docs/briefs/SESSION-14-close-out.md`), and that the container-path form is still unverified.
- `3d3a21c`, `docs/release-checklist.md` step 3 (CB-24 items 2 and 3): `git rev-parse 'HEAD^2'` in the command and in its sentence, with the reason (zsh's `extendedglob`); `Tests` added to the clean-tree check's paths, and the sentence after it says a change under `Tests` would change what `scripts/test.sh` proves.
- `9538410`, `docs/deploy/deploy_runbook.md` (CB-24 item 6): `prod` exists (Fasi created it on GitHub on 7 December 2026) and releases are built from it; the Deploy steps after the merge into `main` are one pointer to `docs/release-checklist.md`, which is not copied.
- `78e1d7b`, `docs/briefs/SESSION-15-close-out.md` (notes 5 and 6): an "Added in session 16" line at the top of Decisions and of Review says their step numbers are the first round's and that the Fix round section gives the final nine steps; one line at the end says the fix round's own self-check on `3f8c2c9` was not recorded. Nothing else in that file changed.
- `ce38885`, `CHRONOBAR_OPEN_ITEMS.md`, CB-24: items 2, 3 and 6 move to Resolved with one line each; 1, 4, 5 and 7 stay open with their numbers, written as "(1)" and so on so that Markdown does not renumber them. "Last reconciled" names session 16.
- The close (this commit): this close-out, the scoreboard (session 15 now Current from git: PR #18, merge commit `645f750`) and `.ledger/ledger.json`.

## Decisions & assumptions
- **Step 8's "shortened" test.** `defaults read` prints a data value as `{length = …, bytes = 0x… }`, and may leave out the middle of long bytes with `...`. The step says that a shortened value is a reason to stop and keep the backup, as the spec says. For a long saved list this may mean the tester keeps the backup; that is the safe side.
- **Step 3 checks the file with `ls`,** so "the backup file does not exist" is something the tester can see, not infer.
- **The fix round's self-check is "not recorded".** PR #18's description, commit `3f8c2c9`'s message and session 15's close-out list checks for that round (tests, the ID grep, the workflow) but no security-review or qa-review run. So the close-out says it was not recorded, as the spec says to in that case.
- **CB-24's resolved items are one entry, "CB-24, items 2, 3 and 6",** at the top of Resolved, because CB-24 itself stays open.
- **The steps were not run on this Mac,** as the spec says. They are written for a person, and they use `~` or `"$P"`.
- **gstack.** `/build-check`, `/review` and `/qa` were not run as skills. Their steps were done by hand: `scripts/test.sh`, `scripts/build-app.sh` with `codesign` and the entitlements, and Zeroe's own security and QA reviews, which the spec makes the self-check (decision 45). `/gstack-ship` was not used, because it bumps VERSION and CHANGELOG, as in sessions 14 and 15. Ledger's usage guard (`npx -y ccusage`) was skipped in the loop, because it downloads a package. The mirror is `none`, so nothing is published.

## Review
- **zeroe-agentic security-review** on `git diff origin/main...HEAD`: PASS, 0 blocking, 2 notes. No code, data flow, entitlement or dependency changed; every `defaults delete` names a key. Notes: if a later step runs in a new Terminal window, `P` is empty and the `defaults` commands get an empty domain (the steps say to use one window); when step 8 stops, the backup stays in `~`, on the Mac.
- **zeroe-agentic qa-review** against the spec: PASS, 0 blocking, 1 note (the empty `P`, as above). Each item was checked by command: the container path appears once in CB-9's line and `"$P"` ten times; "the next sentence" is gone; steps 1 to 9 are in order; `'HEAD^2'` is quoted in both places; the runbook no longer says "not here yet". Extra checks: zsh and bash both expand `~` in `P=~/…`; under `zsh -o extendedglob` an unquoted `origin/main^2` gives "no matches found" and the quoted form prints the commit; step 3's new `git status … Tests` line runs and lists nothing on a clean checkout.
- **reuse-review:** not needed. No code was added.
- **super-designer:** not needed, because no screen changed.

## Evidence
- `scripts/test.sh`: **233 tests in 19 suites passed, 223 run, 10 skipped, 0 failed**, the same as `main` at `645f750`.
- `scripts/build-app.sh`: 2.0.0, arm64 and x86_64. `codesign --verify --deep --strict dist/Chronobar.app`: OK. Entitlements: `com.apple.security.app-sandbox` only.
- The spec's `git grep` for internal task and dispatch IDs and local paths, over the changed files and the added lines: nothing.
- `git diff --stat origin/main...HEAD`: only `CHRONOBAR_OPEN_ITEMS.md`, `docs/release-checklist.md`, `docs/deploy/deploy_runbook.md`, `docs/briefs/SESSION-15-close-out.md`, `docs/CHRONOBAR_BUILD_STATUS.md`, `.ledger/ledger.json` and this session's brief and close-out.

## Known gaps / still open
- **CB-9's walk** still waits for a person with the app open. The container-path `defaults export` and `import` are still unverified until then.
- **CB-24 items 1, 4, 5 and 7** stay open, at the coordinator's call.
- **CB-23, CB-25 and CB-26** are unchanged.

## What's next
The coordinator reviews the pull request, checks the checks run, and merges it.

## Fix round 1 (after the coordinator's review of `db07c62`)
The independent review blocked on one finding. The coordinator's decision 32 also asked for five notes to be fixed in the same round. The arc, the decision on step 8's "shortened" test and the review above describe the first round; they are kept as written, and this section supersedes them.
1. **Blocking: an empty `P` reaches no command.** `e97edb9`: every CB-9 command that uses the variable now writes `"${P:?run step 1 in this Terminal window first}"` (11 uses, no bare `"$P"` left). zsh and bash both refuse to run such a command when `P` is unset or empty. The one-window line stays, and says so.
2. **Step 8 compares whole values.** `e97edb9`: it exports the container again to `~/chronobar-preferences-after.plist`, with the full path written out, not `P`. It then compares the `plutil -extract … raw` output for `chronobar.savedZones` from both files, and for `.latest` if step 4 found it. The two must match exactly, and the after value must not be `broken`. Any difference or error means stop and keep both files. Step 9 deletes both files with one `rm`. The `plutil` step is marked unverified with steps 2 and 6.
   - **One change from the spec's command:** the key path is written `'chronobar\.savedZones'`, not `chronobar.savedZones`. On this Mac (macOS 26.7.3), `plutil -extract chronobar.savedZones raw` on a sample plist failed with "No value at that key path", because `plutil` reads each `.` as a step into a nested key. The escaped form printed the whole value. `plutil -help` does not describe the escape, and it is unchecked on macOS 13.5. If it fails there, step 8 stops on the error, which is the safe side.
3. **When step 8 stops,** one line says what to do: re-run step 6 with the full path written out, open Chronobar and check the places are back, and delete the two files only once they are. Otherwise leave them and tell the coordinator.
4. **Settings saved during the walk.** Step 4 also runs `defaults read ~/chronobar-preferences-backup` once and notes which of `chronobar.prayer.enabled`, `.methodChoice` and `.asr` the backup has. These are the three prayer keys the app saves; the legacy `chronobar.prayer.method` is only read, and is removed on save. Step 7 deletes each of the three the backup lacked, with the guarded `P`, naming each key.
5. **Session 15's close-out** (`dd86064`) says the Fix round section "describes how the steps became nine; the current steps are in CB-9".
6. **The runbook** (`cbcec24`): Deploy step 2 is only the pointer to `docs/release-checklist.md`, and "Pre-deploy checks" points to the checklist's step 3 checks.

Self-check on `cbcec24`:
- **zeroe-agentic security-review:** PASS, 0 blocking, 1 note. The guarded `P` was tried in zsh (exit 1) and bash (exit 127), and neither ran the command. Step 8 and its stop path do not use `P`. Step 9's `rm` names the two files. The note: the `plutil` escape is checked on macOS 26 only.
- **zeroe-agentic qa-review:** PASS, 0 blocking, the same note. Each of the six items was checked by command. On sample plists in the scratch folder, never the app's preferences, the two extracts matched as whole values (192 characters), and a `broken` value printed `broken`.
- `scripts/test.sh`: 233 tests in 19 suites passed, 223 run, 10 skipped, the same as `main`. The ID and path grep over the added lines found nothing. The diff touches the same eight files.
