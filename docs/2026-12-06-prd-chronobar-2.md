# PRD: Chronobar 2.0, an enterprise-ready world clock

Status: Ready. An independent session ran `prd-ready-check` on this PRD on 6 December 2026: READY, all seven items yes.
Owner: Fasi. The coordinator wrote it with a free hand from Fasi: "you can do a little bit of a brainstorm on what you want it to be like, create the PRD and I guess do the pilot" (6 December 2026).
This is the pilot for Zeroe's agentic loop: the first real product built through it.

## 1. Problem and user
People who work across countries need to see the time where their colleagues and clients are and plan around daylight-saving changes. That means Zeroe's team first, then any company that rolls the app out to its staff. Muslim users also want prayer times for those places. The app must not slow the laptop down. Chronobar 1.0 does the basics in the menu bar, but it has:
- no full window;
- no daylight-saving view;
- no prayer times;
- no tests and no repeatable build;
- an install that only works by switching off a macOS security check.

## 2. Features and acceptance criteria

### F1. Build, test and screenshot from the command line
- Given a Mac with only Apple's Command Line Tools, when `scripts/test.sh` runs, then every test passes and it exits 0.
- When `scripts/build-app.sh` runs, then `dist/Chronobar.app` exists and passes `codesign --verify --deep --strict`. Its Info.plist has:
  - `LSUIElement` true, so there is no Dock icon;
  - bundle id `com.chronobar.app`;
  - version 2.0.0.

  Its entitlements turn the App Sandbox on and give no network access.
- When `scripts/snapshots.sh` runs, then PNG screenshots of the menu bar panel and of every new window are written to `docs/screenshots/`, in light and dark.
- The Xcode project stays in the repo. It picks up new files in `Chronobar/` on its own.

### F2. Light on resources
- Given the app has been idle for 2 minutes with the panel and window closed, then `scripts/measure.sh` reports average CPU at or below 0.1% and a physical memory footprint at or below 60 MB. The same script records Chronobar 1.0's numbers first, as the baseline.
- The time display changes on each minute boundary. A test checks the function that works out the next refresh.
- While the panel and window are closed, nothing in the app wakes more than once a minute.
- Timers allow macOS some leeway (tolerance), so it can batch wake-ups.

### F3. World clock window, like Apple's Clock app
- "Open Chronobar" in the menu bar panel opens one window. Clicking it again brings that window forward and never opens a second.
- Each saved location shows:
  - its name;
  - its local time;
  - Yesterday, Today or Tomorrow;
  - its UTC offset;
  - its difference from the base location;
  - whether daylight saving is on.
- Add a location by searching:
  - a city list of at least 150 cities, each with country, coordinates and time zone;
  - or any IANA time zone name.
- Remove, rename, reorder, or set a location as the base. Each change shows in the menu bar panel at once and survives a restart. Removed a location by mistake? Press ⌘Z or click Undo.
- A test checks every city's coordinates against its time zone: the longitude must fit the zone's standard offset within 3 hours, with listed exceptions. This catches a wrong sign or swapped numbers.
- Every button, toggle and text field in the new views has an accessibility label, which the QA reviewer checks in the code. The window works by keyboard alone: Tab, Return, Delete and the arrow keys.

### F4. Daylight-saving view
- Each location shows whether daylight saving is on now, the date of its next change and its offset afterwards. A location without daylight saving says "No daylight saving".
- A "Coming changes" section lists the next 12 months in date order:
  - each change at any saved location;
  - each period when the gap between the base location and another location changes.
- Test: with London as the base and Toronto added, from 1 March 2027 the gap is 4 hours from 14 to 28 March 2027 and from 31 October 2027 01:00 UTC to 7 November 2027 06:00 UTC, and 5 hours otherwise.
- Tests also cover:
  - a zone with no daylight saving (Asia/Dubai);
  - a southern-hemisphere zone (Australia/Sydney);
  - half-hour zones (Asia/Kolkata, Australia/Adelaide).

### F5. Prayer times layer
- Off by default. It is turned on in Settings.
- When on, each location that has coordinates shows today's Fajr, Sunrise, Dhuhr, Asr, Maghrib and Isha in that location's own time, plus the next prayer and the time left until it.
- A location without coordinates (a bare time zone) says "Add a city to see prayer times".
- Two settings:
  - the calculation method: Automatic (by country) by default, so each location uses its country's usual method; a person, or IT with `PrayerMethod`, can pick one method for every location instead: Muslim World League, Umm al-Qura, Egyptian, Karachi, North America (ISNA), Dubai, Qatar, Kuwait, Singapore, Turkey, Tehran or Moonsighting Committee;
  - the Asr method: Standard or Hanafi.
- Times are calculated on the Mac with no network, using the Adhan library (MIT licence). The library's code and licence are kept in the repo under `Chronobar/Vendor/Adhan/`.
- Tests: in at least three reference cases from Adhan's own test data, every prayer time matches to the minute.

### F6. Ready for companies
- **Managed settings:** an administrator can preset the locations, the base location, the prayer layer and the method with a configuration profile. A sample profile is in `docs/`. Managed values win over the user's and show as locked. Test: the settings loader puts a managed dictionary over the user's values.
- **Privacy:** no network access (no network entitlement), no analytics, and nothing leaves the Mac. `docs/privacy.md` and the README say so.
- **README:** covers install, build, test, managed settings and privacy. The `xattr` workaround stays only until the app is notarised, and says so.
- **`docs/release-checklist.md`:** the steps Fasi takes to sign with a Developer ID, notarise and publish a release. These are person-only.
- Check for Updates… opens the releases page in the browser; the app makes no network connection (Fasi, 6 Dec).
- Version 2.0.0 everywhere.

### F7. Nothing that works today breaks
- The menu bar features keep working:
  - live rows;
  - the time scrubber;
  - typing a time;
  - day badges;
  - managing zones;
  - launch at login;
  - saved zones.
- Zones saved by 1.0 load unchanged after the upgrade. A test loads a 1.0 save.

## 3. Scope
**In:** F1 to F7.

**Out:**
- the App Store;
- Windows and Linux;
- calendar integration;
- prayer notifications or the adhan sound;
- automatic updates;
- iCloud sync;
- translations (Arabic later);
- Developer ID signing and notarisation, which needs Fasi's paid Apple Developer account and is documented only;
- a public release, which Fasi does.

## 4. Repo, stack and affected areas
- **Repo:** github.com/Ayeitzfasi/chronobar (public, MIT licence).
- **Stack:**
  - Swift with SwiftUI and AppKit, on macOS 13.5 or later;
  - Swift Package Manager is the build of record, and the Xcode project is kept;
  - tests use Swift Testing.
- **Areas:**
  - existing: `Chronobar/App`, `Models`, `Services`, `Views`;
  - new: `Chronobar/Vendor/Adhan`, `Tests/`, `scripts/`, `docs/`, `Package.swift`.

## 5. Client-specific facts
None. This is an internal Zeroe tool with no customer data. City names and coordinates are public facts.

## 6. Dependencies
- **The Adhan Swift library** (batoulapps/adhan-swift, MIT), copied into the repo with its licence.
- **Fasi:**
  - Developer ID signing and notarisation, which needs the paid Apple Developer Program. Zeroe's decision 12 says free plans first, and anything paid needs Fasi's yes;
  - creating `prod`;
  - publishing releases;
  - merging the pull request that adds the loop's rules files (`CLAUDE.md`, `hooks/`, the CI workflow).
- **Xcode is not installed** on the Zeroe MacBook Air. Builds and tests run with the Command Line Tools.

## 7. Open questions
- Should the prayer method default by country, for example Umm al-Qura for Saudi cities? Decided: the method defaults by the location's country unless the person picks one or IT sets PrayerMethod (Fasi, 6 Dec). Built in CB-15.
- Is Chronobar for Zeroe staff only, or also for clients? This does not change what gets built in this pilot.

## Tasks, in order
1. Build, test and screenshot from the command line (F1, plus baseline tests for F7).
2. Light on resources (F2).
3. World clock window (F3).
4. Daylight-saving view (F4). This task also tests the handoff note mid-task.
5. Prayer times layer (F5).
6. Ready for companies (F6).

The coordinator does two more things itself:
- the pull request that adds the loop's rules files, which goes to Fasi;
- the checklist test (does gstack's `/review` follow Zeroe's checklist?).
