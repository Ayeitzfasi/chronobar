# Project

- **Project name:** Chronobar
- **Client:**
- **What it does:** A native macOS menu bar app, with a window, for people who work across countries: it shows the time in their places, how daylight saving shifts the gaps between them and, if turned on, each place's prayer times. Zeroe's team first, then any company that rolls it out to its staff.
- **Stack:** Swift with SwiftUI and AppKit, macOS 13.5 or later. Swift Package Manager is the build of record; tests use Swift Testing. Xcode is optional, and the Xcode project picks up files in `Chronobar/` by itself. Build and test with `scripts/test.sh`, `scripts/build-app.sh` and `scripts/snapshots.sh`.
- **Production:** A release is a GitHub release built from `prod`. A person merges main into prod, then builds, signs, notarises and publishes, as [docs/release-checklist.md](docs/release-checklist.md) describes. A merge into main releases nothing. Agents never publish a release.
- **Design system:** Native macOS: Apple's Human Interface Guidelines, with system fonts, SF Symbols and system colours. No web design system. Run super-designer on every screen change: Build then Ship gate while building, Review mode at review. Its tables go in the pull request.
- **Data:** No customer data. City names and coordinates are public facts.
- **Checks:** `.github/workflows/2026-12-06-checks.yml` runs `scripts/test.sh`, `scripts/build-app.sh`, `codesign --verify --deep --strict dist/Chronobar.app` and a check that the entitlements are the App Sandbox alone, with no network key, on every pull request into main or prod. It never publishes, signs with a real identity or uploads a release.
- **How to run the tests:** `scripts/test.sh`
- **Where the PRD lives:** [docs/2026-12-06-prd-chronobar-2.md](docs/2026-12-06-prd-chronobar-2.md)

# Working rules
- One task, one branch, one pull request. Do not touch files outside the task.
- Every commit's first line says what changed. The body says why, in one or two lines. Never "update", "fix" or "wip" on their own.
- Before writing a function, component or table, search the repo and reuse what exists.
- Before opening a pull request, run the duplicate-code check once one is chosen. List anything new that copies existing code in the pull request description.
- If Ledger is in use, open the session with /ledger open <session name> and close it with /ledger close.
- If Ledger is in use, your branch is named after your Ledger session, `session-NN-<item>-<slug>`, and the coordinator names it. If the number `/ledger open` gives does not match your branch, stop and ask.
- Write and change files with the Write and Edit tools, never `cat <<EOF` or a script inside Bash. When a search pattern names a command such as `rm`, write the pattern to a file with the Write tool and run `grep -f <file>`. Delete nothing outside temporary folders you made. A safety hook reads whole commands, and a false alarm holds you until a person answers.
- Follow the house-conventions skill for stack, folder layout and patterns.
- Before /review, run the reuse-review skill on your diff. Fix every blocking finding or state the reason in the pull request description.
- Work the gstack sprint in order. Before opening a pull request run /build-check, then /review, then /qa. Open the pull request with /gstack-ship.
- When you run /review, apply the checklist in the security-review skill. When you run /qa, test against the acceptance criteria as the qa-review skill describes.
- Stop at an open pull request. Never merge: the coordinator merges into main once the checks pass. Never push to main or prod. Never release to production: no pull request into prod, no deploy command, no change to a real database, no /land-and-deploy.
- Client facts come from the knowledge repo. If a fact is missing, ask instead of guessing.
- If you are blocked for more than two attempts on the same error, stop, run the handoff skill, and report what you tried.
- Before ending a session for any reason, run the handoff skill. At the start of a session, pick up any handoff note for your branch first.

## Project Ledger — rules of engagement

This project is tracked with **Project Ledger** (`/ledger`). Before doing any work,
read the Contract at `CHRONOBAR-CONTRACT.md` — the binding rules of engagement for this
repo. The load-bearing ones:

- **Stop on uncertainty.** If you lose context, are missing information, or are unsure
  of intent, STOP and ask the operator. Never proceed on an optimistic assumption.
- **No irreversible action without a human "yes."** Never delete or destroy servers,
  databases, or files, never force-push or rewrite shared history, and never take any
  irreversible action without an explicit, in-the-moment human confirmation.
- **Senior-engineer bar.** Hold all work to a senior engineer's standard: the
  architecture stays coherent, and status labels stay honest — uncertain is marked
  uncertain, never optimistic.
- **Ground in current docs.** For third-party APIs/SDKs or high-stakes flows (auth,
  billing, migrations, deploys), verify against current primary docs before acting —
  don't code from memory; name the source.

Autonomous work is opt-in (`/ledger open --autonomous`, "plow ahead"): proceed through
ordinary ambiguity only by logging stated assumptions in the ledger, and never waive the
no-irreversible-action rule. Full detail in the Contract.

Work happens in sessions: `/ledger open` before, `/ledger close` after — one session
open at a time, and subagent work belongs to the orchestrating session's arc. The scoreboard
(`docs/CHRONOBAR_BUILD_STATUS.md`) is the source of truth for "where are we." See
`README.md` for the full ledger layout.

In the Zeroe loop, the coordinator's worker rules say workers never use `--autonomous`. The Contract's 6 December 2026 amendment also limits what autonomous mode may do for anyone.
