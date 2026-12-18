# Chronobar

A native macOS menu bar app for comparing time zones and converting meeting times.

![macOS 13.5+](https://img.shields.io/badge/macOS-13.5%2B-blue) ![Swift](https://img.shields.io/badge/Swift-5.9-orange)

**Version 2.0.0.** This README describes Chronobar 2.0.0, the [latest release](https://github.com/Ayeitzfasi/chronobar/releases/latest) (18 December 2026). It is signed ad hoc and not yet notarised, so the install steps below still clear the quarantine flag.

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

## How this repo is worked on

Agents work on their own branches and open pull requests into `main`; checks run on every pull request, and a merge into `main` releases nothing. A person releases from `prod`, following the [release checklist](docs/release-checklist.md). The working rules are in [`CLAUDE.md`](./CLAUDE.md).

## Install

> **Temporary: the `xattr` step.** Chronobar's releases are not yet signed with an Apple Developer ID or notarised by Apple, so macOS's Gatekeeper refuses to open a downloaded copy until its quarantine flag is cleared. Both options below clear it with `xattr -cr`. This step is only needed **until notarised releases exist**; once a release is signed and notarised ([release checklist](docs/release-checklist.md)), it opens normally and this step will be removed from this README.

### Option A — One-line Terminal install

Paste this into Terminal. It downloads, installs, and clears the quarantine flag (the temporary `xattr` step above):

```bash
curl -L https://github.com/Ayeitzfasi/chronobar/releases/latest/download/Chronobar.dmg -o /tmp/Chronobar.dmg && hdiutil attach /tmp/Chronobar.dmg -mountpoint /tmp/ChronobarMount -quiet && cp -r "/tmp/ChronobarMount/Chronobar.app" /Applications/ && xattr -cr /Applications/Chronobar.app && hdiutil detach /tmp/ChronobarMount -quiet && rm /tmp/Chronobar.dmg && echo "Chronobar installed. Launch it from /Applications or Spotlight."
```

Then open Chronobar from Spotlight (`Cmd+Space` → type Chronobar) or `/Applications`.

---

### Option B — Manual install

1. Download **Chronobar.dmg** from the [latest release](https://github.com/Ayeitzfasi/chronobar/releases/latest)
2. Open the DMG → drag **Chronobar.app** to `/Applications`
3. Remove the quarantine flag in Terminal (temporary, until notarised releases exist):
   ```bash
   xattr -cr /Applications/Chronobar.app
   ```
4. Open Chronobar normally

> **Why the xattr step?** macOS marks apps downloaded from the internet as quarantined, and Gatekeeper opens a quarantined app only if Apple has notarised it. Chronobar's releases are not notarised yet, so the flag has to be cleared once. `xattr -cr` removes only that flag; it does not change the app. Notarising needs a paid Apple Developer Program membership, which is planned but not done.

### Updates

Chronobar does not update itself, because it makes no network connections. To see whether there is a newer version, open the menu bar panel and click **Check for Updates…**: it opens the [releases page](https://github.com/Ayeitzfasi/chronobar/releases/latest) in your browser, and the panel shows the version you are running. Install a newer one the same way as above.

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
- Ready for companies: an IT team can preset locations, the base location and the prayer settings with a configuration profile, and they show locked. See [Managed settings](#managed-settings-for-it)
- Private: no network connections, no analytics, no location services. See [Privacy](#privacy)
- Light on resources: version 2.0.0 idles at about 0.1% CPU and 14 MB with the panel closed (measured with `scripts/measure.sh` on 6 Dec 2026)

## Prayer times

Turn on **Show prayer times** in Settings (the gear in the panel). It is off by default.

- **Next prayer:** only the five prayers count. Sunrise is shown with the day's times but is never the next prayer: before sunrise, the countdown is to Dhuhr.
- **Calculation:** on your Mac, with no network, by the [Adhan](https://github.com/batoulapps/adhan-swift) Swift library (MIT licence, Copyright (c) 2016 Batoul Apps). Its code and licence are copied into this repo, unchanged, under `Chronobar/Vendor/Adhan/`; `VENDOR.md` there names the commit.
- **Calculation methods:** **Automatic (by country)** is the default: each place uses its country's usual method, for example Umm al-Qura in Saudi Arabia, Karachi in Pakistan and Moonsighting Committee in Canada, and its card in the window names the method. A country Adhan's documentation names for no method uses Muslim World League. The table, with its sources, is in [`docs/research/2026-12-06-prayer-method-by-country.md`](docs/research/2026-12-06-prayer-method-by-country.md). Instead, you can pick one method for every place: Muslim World League, Umm al-Qura, Egyptian, Karachi, North America (ISNA), Dubai, Qatar, Kuwait, Singapore, Turkey, Tehran or Moonsighting Committee. A method you picked before Automatic existed is kept; Muslim World League, the old default, becomes Automatic.
- **Asr:** Standard (Shafi, Maliki, Hanbali) or Hanafi.
- **High latitudes:** each place uses Adhan's recommended rule for its latitude.
- **Which places:** a place added from the city list has coordinates, and so do the default places. A bare time zone name has none and says "Add a city to see prayer times".
- **Checked:** the tests compare the app's times with three of Adhan's own reference cases (Doha, Makkah, London), every day to the minute.

## Default time zones

Dubai · Hyderabad · London · Toronto

Change these any time in the Chronobar window: click **Open Chronobar** in the menu bar panel, then add, rename, reorder or remove places, or set the base. (An organisation's profile can preset the locations instead; see below.)

Removed a location by mistake? Press ⌘Z or click Undo.

## Managed settings (for IT)

An IT team can roll Chronobar out to staff and preset it with a configuration profile for the preference domain **`com.chronobar.app`**, delivered by your device management (MDM) system. A sample profile is in [`docs/managed-settings.mobileconfig`](docs/managed-settings.mobileconfig): it presets four locations, London as the base, and the prayer layer. Replace its placeholder UUIDs and "Example Co" with your own before you use it.

| Key | Type | What it sets |
| --- | --- | --- |
| `ManagedLocations` | Array of dictionaries | The organisation's locations, in order. Each has `label` (the name shown) and `identifier` (an IANA time zone such as `Europe/London`), and optionally `country` (text), `latitude` and `longitude` (numbers, both or neither). Without coordinates, a city in Chronobar's list with the same label and time zone gives them. A location's `country` must be spelled as Chronobar's city list spells it, because under Automatic it decides the prayer method (for example "UAE" is not on the list and gets Muslim World League, where "United Arab Emirates" gets Dubai); see [the method by country](docs/research/2026-12-06-prayer-method-by-country.md). |
| `BaseLocation` | String | The base location: one of the `ManagedLocations`, by its `label` or failing that its `identifier`. A person's own locations never match. |
| `PrayerLayerEnabled` | Boolean | Whether prayer times show. |
| `PrayerMethod` | String | The calculation method: `automatic` (each location uses its country's usual method), or one method for every location: `muslimWorldLeague`, `ummAlQura`, `egyptian`, `karachi`, `northAmerica`, `dubai`, `qatar`, `kuwait`, `singapore`, `turkey`, `tehran` or `moonsightingCommittee`. |
| `AsrMethod` | String | `standard` or `hanafi`. |

How Chronobar uses them:

- **Managed values win over the person's, and are locked.** A managed setting shows a lock and cannot be changed in the app. A key you leave out stays the person's choice.
- **Locations:** the organisation's locations come first, each with a lock; they cannot be renamed, moved or removed. People can still add their own places below them. A person's own copy of a managed location gives way to it, and comes back if the profile stops listing it.
- **Base:** when `BaseLocation` names one of the managed locations, it is the base and is locked; the person's own base choice comes back if the profile stops setting it. Otherwise people choose their own base, which may be one of the organisation's locations.
- **Prayer settings:** a managed setting is shown locked in Settings. The person's own choice is kept separately and comes back if the profile is removed.
- **A value written by hand locks nothing.** Chronobar reads each key only when macOS reports it as set by an administrator (`UserDefaults.objectIsForced(forKey:)`), so a value written with `defaults write` is ignored. It then reads the value through the normal UserDefaults search order, so whether a launch argument can override a profile's value for one launch has not been checked (open item OQ-4).
- **Mistakes are ignored, not enforced:** an unknown time zone, a method name not in the list, or a value of the wrong type is left out, so it locks nothing.
- **Chronobar reads the profile when it starts.** After installing or changing a profile, quit and reopen Chronobar.
- **The prayer keys are sensitive.** Presetting them for some staff says something about their religion. Read [Privacy](docs/privacy.md#sensitive-settings-prayer-times) before you use them.

## Privacy

Chronobar makes **no network connections**: it is sandboxed with no network entitlement, which you can check with `codesign -d --entitlements - /Applications/Chronobar.app`. It collects **no analytics**, uses **no location services** (you pick cities by name), and stores only your settings, on your Mac, in its sandbox container. **Check for Updates…** opens the releases page in your browser; the app itself connects to nothing. The prayer settings are treated as sensitive. Details: [`docs/privacy.md`](docs/privacy.md).

## Accessibility

Every button, toggle, picker and text field has a VoiceOver label, each location card is read as one sentence, and the Chronobar window works by keyboard alone (Tab, Return to rename, Delete to remove, the arrow keys, ⌥⌘↑/↓ to reorder, ⌘N to add).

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

The plan for 2.0 is the [PRD](docs/2026-12-06-prd-chronobar-2.md); the honest, node-by-node state is the [scoreboard](docs/CHRONOBAR_BUILD_STATUS.md). Items under "Next" are not in a release yet.

Chronobar 1.0 (released 14 April 2026):
- [x] Menu bar panel with live time zone rows, time scrubber, inline time editing, day badges, zone management, Launch at Login

Chronobar 2.0.0 (released 18 December 2026):
- [x] Build, test and screenshot from the command line
- [x] Light on resources
- [x] Chronobar window: all places at a glance, 190+ cities, managed with mouse or keyboard
- [x] Daylight-saving view and Coming changes
- [x] Prayer times layer
- [x] Prayer method defaults by each location's country (CB-15)
- [x] Ready for companies: managed settings, privacy statement, release checklist, Check for Updates…
- [x] Published as a release ([v2.0.0](https://github.com/Ayeitzfasi/chronobar/releases/tag/v2.0.0)), signed ad hoc

Next:
- [ ] Signed with a Developer ID and notarised, so the `xattr` step can go (Fasi; needs the Apple Developer Program; see the [release checklist](docs/release-checklist.md))
