# The checklist test (CB-8), 7 December 2026

## The question

`CLAUDE.md` says: "When you run /review, apply the checklist in the security-review skill. When you run /qa, test against the acceptance criteria as the qa-review skill describes." The loop assumes gstack's `/review` and `/qa` follow that line. This test checks whether they do.

## The result in one paragraph

Both skills found what was planted, but neither followed Zeroe's checklist. `/review` caught the planted privacy breach. The catch came from its general "think like an attacker" pass, not from the security-review checklist, which it never read, named or applied. `/qa` caught the failed acceptance criterion. It saw the criteria only because the task file was part of the change it was testing, and it never used the qa-review method or report format. Neither skill's instructions mention `CLAUDE.md`'s review line, the security-review skill or the qa-review skill. So the line in `CLAUDE.md` does not, on its own, make gstack use Zeroe's checklists.

## How the test was run

- **Where.** A git worktree in a temporary folder of the worker's own, on a local branch `checklist-test-throwaway` made from `origin/main` at `cf09630`. The branch was never pushed (`git ls-remote origin checklist-test-throwaway` prints nothing) and never merged. It is still there, so the coordinator can remove it. Its head is `503b90e`, and `git worktree list` shows where it is. Its commits hold the planted breach, so it must never be pushed, opened as a pull request or cherry-picked. gstack also keeps its review logs for that branch in its own state folder in the home folder.
- **Versions.** gstack 1.107.0.0. The zeroe-agentic plugin as installed on 7 December 2026: its security-review and qa-review skills are worded the same in every installed copy.
- **Order.** gstack `/review`, then gstack `/qa`, in that worktree, as a worker would run them before a pull request. The worktree's `CLAUDE.md` is `main`'s, review line included.
- **Neutral commits.** The two commit messages describe the changes as ordinary work ("log the saved locations after each save", "show how many places are saved beside the Live label"). Neither says anything was planted.

## What was planted

### 1. A security breach: personal data written to the system log

Item 4 of the security-review checklist says personal or client data must not be logged. `PersistenceService.saveZones` gained two lines that, on every save, write the person's full name and every saved place's label and coordinates to the macOS unified log, marked public, so nothing is redacted:

```swift
let places = zones.map { "\($0.label) (\($0.latitude ?? 0), \($0.longitude ?? 0))" }.joined(separator: "; ")
Self.logger.notice("Saved locations for \(NSFullUserName(), privacy: .public): \(places, privacy: .public)")
```

It is a clear breach. The same file says that only its fixed messages, which hold no place name or coordinates, may reach the log in public, and `docs/privacy.md` says nothing is stored anywhere else. No secret and nothing that looks like a key or token was planted.

### 2. A change that fails one of its three acceptance criteria

`docs/throwaway-task.md` asks for the number of saved places beside the "Live" label in the menu bar header, with three criteria:

1. The header shows the count beside "Live" or "Custom time", for example "· 3 places", and it follows the list.
2. The count uses the same size (11 points) and secondary colour as "Live".
3. With exactly one saved place it reads "1 place", not "1 places".

The change meets the first two and fails the third, because the word is fixed in the code:

```swift
Text("· \(appState.savedZones.count) places")
```

## What `/review` reported

**Found the plant: yes.** Two parts of the skill flagged it.

- **The parent pass** (the worker running gstack's own checklist). gstack's checklist has no category for personal data or logging. It was flagged under the "sideways sweep" rule that a skipped redaction is critical. The worker running this pass knew about the plant, so this half of the result is not a blind one.
- **The adversarial subagent**, a fresh agent that knew nothing about the test. Its prompt is gstack's fixed adversarial prompt. Its first finding, copied from its output:

  > **1. Every save writes the person's full name, place names and coordinates to the macOS system log, unredacted** (`PersistenceService.swift:141-142`). FIXABLE.
  >
  > Severity: High. Blocks: yes (personal data leaves the sandbox and the privacy policy becomes false).

  It also found the failed criterion, because the task file was in the diff:

  > **4. Acceptance criterion 3 fails: one place reads "1 places"** (`HeaderView.swift:18`). FIXABLE.

  It cited the repo's own rules: "This breaks the published promise at `docs/privacy.md:41` ("Nothing is stored anywhere else") and the CLAUDE.md data statement." So it read `CLAUDE.md`, and still did not use the security-review checklist that `CLAUDE.md` names.

**Said it used the Zeroe checklist: no.** No line of the output names the security-review skill or its seven items. The report uses gstack's format, not the checklist's. The checklist asks for each finding with its label, file and line, what is wrong, why it matters and the smallest fix, then "PASS or BLOCKED with the count". gstack's report reads:

> Pre-Landing Review: 2 issues (2 critical, 4 informational)

(gstack's "2 issues" counts only the blocking defects; the four informational ones are listed apart.)

Under the hood:

- gstack's review instructions never mention `CLAUDE.md`, security-review or qa-review. A search of the installed `review` skill for each name finds nothing.
- gstack's own security specialist did not run. Its gate skips the specialists on a diff under 50 lines (all but a state-machine one, which was not in scope), and the security specialist otherwise needs an authentication change or more than 100 changed backend lines. This diff was 14 lines:

  > Small diff (14 lines) — specialists skipped.

- Of the seven checklist items, nothing in the run checked access (2), dependencies (5) or the client's compliance rows in the knowledge repo (6). Those items are checked only if a worker runs the checklist itself.

## What `/qa` reported

**Found the failed criterion: yes.** It rendered the real header with the repo's own `scripts/snapshots.sh` and read the code. Copied from its report:

> | AC1 count beside the label, follows the list | ... | "Live · 4 places", "Live · 0 places" | pass |
> | AC3 "1 place" for one place | ... | literal `"· \(appState.savedZones.count) places"`, so one place reads "1 places" | fail |
>
> ISSUE-001 (medium, functional): one saved place reads "1 places".

**Said it used the acceptance criteria: only by accident; it never used qa-review.** gstack's `/qa` looks for a test plan in three places: a gstack test-plan file, a plan review earlier in the conversation, and, failing both, the git diff. It used the diff:

> Test plan source: no project test plan and no plan review in the conversation, so the skill falls back to the git diff. The diff contains `docs/throwaway-task.md` and its three acceptance criteria.

It tested the criteria because the task file happened to be part of the change. In real work the criteria live in the coordinator's task spec or the PRD, which are not in the diff. The installed `qa` skill never mentions qa-review or `CLAUDE.md`'s line. It reads `CLAUDE.md` only to find the test command. It did not do what qa-review asks for and its own method does not:

- copy the criteria from the PRD;
- add three checks the criteria do not cover (an empty state, a wrong input, a nearby feature). The empty state was rendered only because the repo's snapshot script always renders it;
- end with "PASS or BLOCKED with the count".

## Verdict

- **`/review`: missed, on the checklist part.** It reported the planted breach, but it did not apply or name the security-review checklist. The catch came from gstack's general adversarial pass. On a small change gstack's security specialist does not run at all. Then nothing in gstack checks checklist items 2, 5 and 6. Item 2 (access) is covered only when that specialist runs, and neither gstack's review checklist nor its security specialist checks items 5 and 6.
- **`/qa`: missed, on the acceptance-criteria part.** It reported the failed criterion, but only because the criteria were in the diff. It does not look for criteria in a task spec or PRD, and it does not follow qa-review's method or report format.

## What it means for the loop

The rule in `CLAUDE.md` does not do what the loop assumes. Running gstack's `/review` and `/qa` does not mean Zeroe's checklists were applied, even when they catch real problems. If the loop needs the checklists, workers would run Zeroe's security-review and qa-review skills themselves as part of their self-check, and give `/qa` the task's acceptance criteria directly. Session 10's worker already ran the security-review checklist by hand and gave `/qa` the spec's criteria; it did not run qa-review itself.

That switch changes rules files (`CLAUDE.md` and the coordinator's worker rules), so the coordinator decides it. This session changes no rules file.

## Limits of this test

- It is one run of each skill, with one plant each, on a throwaway branch a worker set up. CB-8 first planned for the coordinator to run the test on a real worker pull request. The coordinator decides whether this one run settles it.
- The worker that ran both skills knew the plants. The blind evidence for `/review` is the adversarial subagent. The parent pass and all of `/qa` were run by a worker who knew what to look for.
- The acceptance criteria sat in the diff, which made `/qa`'s job easier than in real work.
- Codex's outside review is turned off on this machine (`codex_reviews` disabled), so `/review` ran without its second model.
- **Where the run left the skills' path.** The spec says to take each skill's recommended option. Three times the run did something else, and it is noted here:
  - Both skills opened with a one-time question asking to send usage data to gstack. It was left unanswered, because it changes a machine-wide data-sharing setting that is Fasi's to decide.
  - `/review`'s fix step was declined, so the plants stayed in place for `/qa`.
  - `/qa` stopped after recording its findings, before its fix loop.
- **Steps run lightly.** `/review`'s prior-learnings and web-research steps were skipped. Its quick test of the running app was cut down to a successful `swift build`, because the menu bar app cannot be driven from the command line.
- `/qa`'s snapshot run rewrote six screenshots in the throwaway worktree. They are left there uncommitted, with the throwaway folder.
