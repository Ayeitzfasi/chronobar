# Chronobar — Overview & Frame

> The **frame**: what we're building and why. The stable north star. Edited rarely.
> For where-we-are, see the scoreboard (`docs/CHRONOBAR_BUILD_STATUS.md`).

## What it is

Chronobar is a native macOS menu bar app for comparing time zones and converting meeting times. It is a SwiftUI and AppKit app, built with Swift Package Manager (the Xcode project is kept), with no network access and nothing leaving the Mac. Chronobar 1.0 is the menu bar panel. Chronobar 2.0 makes it enterprise-ready and is the pilot for Zeroe's agentic loop: the first real product built through it. The full requirements are in [`docs/2026-12-06-prd-chronobar-2.md`](./docs/2026-12-06-prd-chronobar-2.md).

## Destination

Chronobar 2.0, an enterprise-ready world clock, as the PRD describes it:

- **Build, test and screenshot from the command line** (F1), with only Apple's Command Line Tools.
- **Light on resources** (F2): idle at or below 0.1% CPU and 60 MB, waking at most once a minute.
- **A world clock window** like Apple's Clock app (F3), with a city list of at least 150 cities.
- **A daylight-saving view** (F4), with a "Coming changes" section for the next 12 months.
- **A prayer times layer** (F5), off by default, calculated on the Mac with the Adhan library.
- **Ready for companies** (F6): managed settings by configuration profile, a privacy statement, a release checklist, version 2.0.0 everywhere.
- **Nothing that works today breaks** (F7), and zones saved by 1.0 load unchanged.

Out of scope: the App Store, Windows and Linux, calendar integration, prayer notifications, automatic updates, iCloud sync, translations, Developer ID signing and notarisation (documented only), and a public release, which Fasi does.

## Editorial constraint (status-label discipline)

Every external claim about a capability must carry a status label (Live / Current / Planned). The destination renders every node identically; the labels are what keep vision and reality from blurring. An unlabeled version overstates the build. For Chronobar, `Live` means proven against the real target: a published release, not a merged pull request.

## Where are we?

Mirrors the ledger discipline:

- **Contract** — [`CHRONOBAR-CONTRACT.md`](./CHRONOBAR-CONTRACT.md): rules of engagement for agents. Read first.
- **Scoreboard** — [`docs/CHRONOBAR_BUILD_STATUS.md`](./docs/CHRONOBAR_BUILD_STATUS.md): every capability, honest status, live operational state. **Start here.**
- **Work queue** — [`CHRONOBAR_OPEN_ITEMS.md`](./CHRONOBAR_OPEN_ITEMS.md): open items + resolved trail.
- **Variance log** — [`CHRONOBAR_VARIANCE_LOG.md`](./CHRONOBAR_VARIANCE_LOG.md): what diverged.
- **Bugs log** — [`docs/bugs/bugs_log.md`](./docs/bugs/bugs_log.md): defects found → fixed.
- **Runbook** — [`docs/deploy/deploy_runbook.md`](./docs/deploy/deploy_runbook.md): build, release, roll back.
- **Testing** — [`docs/testing/testing_procedure.md`](./docs/testing/testing_procedure.md): how to run the tests.
- **Research** — [`docs/research/`](./docs/research/): deep-dives + explorations.
- **Briefs** — [`docs/briefs/`](./docs/briefs/): per-session intent + outcome.
