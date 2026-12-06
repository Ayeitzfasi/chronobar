# Chronobar

A native macOS menu bar app for comparing time zones and converting meeting times.

![macOS 13.5+](https://img.shields.io/badge/macOS-13.5%2B-blue) ![Swift](https://img.shields.io/badge/Swift-5.9-orange)

## Where are we? (project tracking)

This project runs on the **Project Ledger** discipline:

- **Contract** — [`CHRONOBAR-CONTRACT.md`](./CHRONOBAR-CONTRACT.md): the rules of engagement for any agent working here. Read first.
- **Scoreboard** — [`docs/CHRONOBAR_BUILD_STATUS.md`](./docs/CHRONOBAR_BUILD_STATUS.md): every capability, its honest status (Live / Current / Planned), and live operational state. **Start here.**
- **Work queue** — [`CHRONOBAR_OPEN_ITEMS.md`](./CHRONOBAR_OPEN_ITEMS.md): open items (CB-#) + resolved trail.
- **Variance log** — [`CHRONOBAR_VARIANCE_LOG.md`](./CHRONOBAR_VARIANCE_LOG.md): what diverged (V-# / VAR-#).
- **Bugs log** — [`docs/bugs/bugs_log.md`](./docs/bugs/bugs_log.md): defects found → fixed (BUG-#).
- **Runbook** — [`docs/deploy/deploy_runbook.md`](./docs/deploy/deploy_runbook.md): deploy, access, roll back, troubleshoot.
- **Testing** — [`docs/testing/testing_procedure.md`](./docs/testing/testing_procedure.md): how to run the tests + pass/fail.
- **Research** — [`docs/research/`](./docs/research/): deep-dives, comparisons, explorations.
- **Briefs** — [`docs/briefs/`](./docs/briefs/): per-session intent (`BRIEF-session-NN`) + outcome (`SESSION-NN-close-out`).
- **Frame** — [`CHRONOBAR-OVERVIEW.md`](./CHRONOBAR-OVERVIEW.md): what we're building and why.

Maintained with `/ledger` — `open` a session, `close` to reconcile (and publish if a
mirror adapter is configured).

This project is **local-only** — no mirror adapter configured; the
files in this repo are the whole ledger.

## Install

### Option A — One-line Terminal install (recommended)

Paste this into Terminal. It downloads, installs, and bypasses Gatekeeper automatically:

```bash
curl -L https://github.com/Ayeitzfasi/chronobar/releases/latest/download/Chronobar.dmg -o /tmp/Chronobar.dmg && hdiutil attach /tmp/Chronobar.dmg -mountpoint /tmp/ChronobarMount -quiet && cp -r "/tmp/ChronobarMount/Chronobar.app" /Applications/ && xattr -cr /Applications/Chronobar.app && hdiutil detach /tmp/ChronobarMount -quiet && rm /tmp/Chronobar.dmg && echo "Chronobar installed. Launch it from /Applications or Spotlight."
```

Then open Chronobar from Spotlight (`Cmd+Space` → type Chronobar) or `/Applications`.

---

### Option B — Manual install

1. Download **Chronobar.dmg** from the [latest release](https://github.com/Ayeitzfasi/chronobar/releases/latest)
2. Open the DMG → drag **Chronobar.app** to `/Applications`
3. Remove the quarantine flag in Terminal:
   ```bash
   xattr -cr /Applications/Chronobar.app
   ```
4. Open Chronobar normally

> **Why the xattr step?** macOS flags apps downloaded from the internet as quarantined. Since Chronobar is distributed internally (not via the App Store), you need to clear this flag once. The `xattr -cr` command is the standard way to do this — it does not modify the app itself.

---

## Features

- Live time display across multiple time zones in your menu bar
- Interactive time scrubber — drag to find the best meeting time for everyone
- Inline time editing — click any zone's time to type a new value, all zones update instantly
- Day rollover badges — see when a time lands on Yesterday, Today, or Tomorrow
- A Chronobar window, like Apple's Clock app: open it from "Open Chronobar" in the panel to see every place at a glance, with its country, the local time large, Yesterday / Today / Tomorrow, the UTC offset, the difference from your base location and whether daylight saving is on
- Add, remove, rename, reorder and set the base location in that window, with the keyboard alone if you like
- Daylight-saving view: each place says "DST on until", "DST starts" or "No daylight saving", a "Coming changes" list shows the next 12 months (every change, and every stretch when a gap to your base is not its usual size), and the panel marks a place whose clocks change within 7 days
- Prayer times (off until you turn it on in Settings): each place shows today's Fajr, Sunrise, Dhuhr, Asr, Maghrib and Isha in its own time, with the next one marked and the time left ("Asr in 1 h 12 min"); the panel shows each place's next prayer. See [Prayer times](#prayer-times)
- Search 190+ cities by city or country (each with its country and coordinates), or type any IANA time zone name
- Launch at Login support (in Settings)
- Persists your zones across restarts
- Light on resources: idles at about 0.1% CPU and 14 MB with the panel closed (measured with `scripts/measure.sh` on 6 Dec 2026)

## Prayer times

Turn on **Show prayer times** in Settings (the gear in the panel). It is off by default.

- **Calculation:** on your Mac, with no network, by the [Adhan](https://github.com/batoulapps/adhan-swift) Swift library (MIT licence, Copyright (c) 2016 Batoul Apps). Its code and licence are copied into this repo, unchanged, under `Chronobar/Vendor/Adhan/`; `VENDOR.md` there names the commit.
- **Calculation methods:** Muslim World League (the default), Umm al-Qura, Egyptian, Karachi, North America (ISNA), Dubai, Qatar, Kuwait, Singapore, Turkey, Tehran and Moonsighting Committee. One method applies to every place.
- **Asr:** Standard (Shafi, Maliki, Hanbali) or Hanafi.
- **High latitudes:** each place uses Adhan's recommended rule for its latitude.
- **Which places:** a place added from the city list has coordinates, and so do the default places. A bare time zone name has none and says "Add a city to see prayer times".
- **Checked:** the tests compare the app's times with three of Adhan's own reference cases (Doha, Makkah, London), every day to the minute.

## Default time zones

Dubai · Hyderabad · London · Toronto

Change these any time via the gear icon → Manage Time Zones.

## Requirements

- macOS Ventura 13.5 or later
- Apple Silicon or Intel Mac
- To build and test from the command line: Swift Package Manager (Swift 5.9 or later, included in Xcode and in the Command Line Tools) and Swift Testing (`import Testing`, included in the same toolchains). Xcode itself is not required.

## Build and test

Run these from the repository root. They work with only the Command Line Tools installed.

| Script | What it makes |
| --- | --- |
| `scripts/test.sh` | Runs the tests and exits non-zero if any fail. It adds the Command Line Tools framework flags when it needs them. Extra arguments go to `swift test`, for example `scripts/test.sh --filter AppStateTests`. |
| `scripts/build-app.sh` | Builds a release `dist/Chronobar.app` (Apple silicon and Intel where the toolchain allows it) with its icon, signed ad hoc with the App Sandbox on and no network access, and zips it as `dist/Chronobar-2.0.0.zip`. |
| `scripts/snapshots.sh` | Writes PNG screenshots of the menu bar panel and the settings views, in light and dark, to `docs/screenshots/`. It needs no screen recording permission. |

## Roadmap

- [x] Menu bar panel with live timezone rows
- [x] Interactive time scrubber
- [x] Inline time editing per zone
- [x] Day rollover badges (Yesterday / Today / Tomorrow)
- [x] Add / remove / rename / reorder zones
- [x] City search by city or country (190+ cities), or any IANA zone name
- [x] Chronobar window: all places at a glance, managed with mouse or keyboard
- [x] Launch at Login
- [x] App icon
- [ ] Working hours shading (9am–6pm highlight)
- [ ] Best overlap indicator
- [ ] Copy formatted time string
- [ ] EventKit calendar integration
