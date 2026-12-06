# SESSION-05 — prayer method by country (CB-15) — Close-out

**Type:** outcome · **Date:** 2026-12-06 · **Brief:** [`BRIEF-session-05-method-by-country.md`](./BRIEF-session-05-method-by-country.md)

**Disposition:** **DONE**, with the gaps below. "Automatic (by country)" is built, tested and documented, and the pull request is open. Nothing is merged, so the scoreboard says "Current once PR #8 merges".

**PR:** [#8](https://github.com/Ayeitzfasi/chronobar/pull/8) — "feat(prayer): default the calculation method by country"
**Effort:** about 21 minutes of wall-clock time from the session transcript's timestamps (14:12 to 14:33 UTC), up to this close-out, before the pull request. Token totals are not visible to this worker (no `/cost` or status line).

## What was built — the arc
- **One country-to-method table (`PrayerMethodByCountry`):** every one of the city list's 116 countries, each row taken from Adhan's own method descriptions (the `CalculationMethod` doc comment in `Chronobar/Vendor/Adhan/`, the same text as the `METHODS.md` guide Adhan's README links to, at the vendored commit `2afede7`), with the source in a comment per method. Umm al-Qura: Saudi Arabia. Egyptian: Egypt. Karachi: Pakistan. Dubai: United Arab Emirates. Qatar: Qatar. Kuwait: Kuwait. Singapore: Singapore, Malaysia, Indonesia. Turkey: Turkey. Tehran: Iran. Moonsighting Committee: United Kingdom, United States, Canada. North America (ISNA) has no row (Adhan: Moonsighting Committee "is preferable"). Muslim World League: every other country and any country not on the list. Unclear, so Muslim World League: Mexico, Guatemala, Costa Rica, Panama, Cuba, Jamaica, Dominican Republic, Puerto Rico, Guam. The same table is in `docs/research/2026-12-06-prayer-method-by-country.md` (indexed), and a test keeps the two in step.
- **Settings:** a new `PrayerMethodChoice` (`automatic` or `fixed(method)`) is the method setting; Automatic is the default and comes first in the picker, with a divider. A picked method applies to every location. Asr unchanged.
- **Saved settings:** the choice is saved under a new key, `chronobar.prayer.methodChoice` ("automatic" or a method name). Task 5's `chronobar.prayer.method` is read only while the new key has never been saved, and never written: `muslimWorldLeague` there reads as Automatic, any other method is kept. Task 5 wrote all three prayer keys on every change, so a stored Muslim World League cannot be told from the untouched default; the coordinator approved this plan and the two extra doc edits it needs (6 Dec).
- **Managed settings:** `ManagedSettings.prayerMethod` is a `PrayerMethodChoice`, read through `PrayerMethodChoice(savedValue:)`, which accepts "automatic" and otherwise uses `CalculationMethod.init(savedValue:)`. `merged(zones:prayer:)` is unchanged: IT's value wins and locks, `automatic` included.
- **Locations with no country:** `CityTimeZoneMap.country(of:)` (the location's own country, or the list's city with the same name and zone), now also used for the window's subtitle; no match means Muslim World League.
- **Showing it:** under Automatic, each window card's prayer line ends with the method's name in the secondary style ("Umm al-Qura"), with a tooltip and the label "Calculation method: …", and the card's spoken summary ends with it. The panel is unchanged. The prayer cache keys on each location's own method.
- **Docs:** README prayer note and the `PrayerMethod` row (`automatic`); the PRD's F5 method bullet; `docs/privacy.md` (where the country comes from, the new key, and the `replacesOwnLocation` line from task 6's last review). `docs/managed-settings.mobileconfig` unchanged: no comment there lists the allowed values.
- **Screenshots:** the six prayer window shots, the two prayer panel shots and the four settings shots regenerated with `scripts/snapshots.sh`; no other screenshot changed.

## Decisions & assumptions
- **Qatar and Kuwait rows** rest on Adhan's method names and case comments ("Qatar", "Kuwait"), backed by Adhan's own reference times for Doha and Kuwait City; their descriptions give only angles. Egypt, Pakistan, Saudi Arabia and Iran rest on the institution or city Adhan names.
- **"North America"** is read as the United States and Canada only; the rest of the continent and two US territories are listed as unclear.
- **The method name on a card stays bare** ("Dubai", as the spec's example "Umm al-Qura"). super-designer's Review suggested "Dubai method"; logged as CB-18 for Fasi because it makes the UK/US/Canada name truncate at the minimum width.
- **A launch writes the prayer settings back** (`AppState`'s `didSet` runs in `init`, against its comment). Found by a test; the values written are the ones loaded. Logged as CB-19; not changed here.
- **gstack:** `/build-check` found no declared checks (`CHECKS: none`), so `scripts/test.sh` ran as my own check. `/review` ran inline as one critical pass with gstack's checklist and the zeroe-agentic security checklist; specialists, the adversarial subagent and the outside voice were waived (worker rules forbid subagents and outside services). `/qa` was not run: it drives a browser. gstack's onboarding marker files in `~/.gstack` were not written.

## Review pass (same session)
- **Design (super-designer, Review mode):** 2 findings. Fixed: the prayer line's countdown and the rest now share a baseline. Open: the bare method name on a card that shares the place's name (CB-18).
- **Reuse review:** BLOCKED on 2, both fixed: the new tests repeated `PrayerTimesTests`' reference-file check and `SnapshotTests.locations`; both now call the one copy.
- **Security review:** PASS, 0 blocking; 2 notes (task 5's key is kept, not removed; a launch writes the settings back, CB-19).
- **`/review`:** 1 informational, fixed (a stale comment in `PrayerTimesView`).

## Evidence
- `scripts/test.sh`: before, 163 tests in 16 suites passed (156 run, 7 skipped); after, **178 tests in 17 suites passed (171 run, 7 skipped)**. New suite "Prayer method by country" (15 tests, 27 cases); 2 expectations in `PrayerTimesTests` changed to `.automatic` by the decision, other edits are the new type's spelling.
- Makkah under Automatic (country Saudi Arabia, no method picked) gets Umm al-Qura and matches Adhan's `Makkah-UmmAlQura.json` on every day to the minute; Doha and London likewise against theirs.
- `scripts/build-app.sh`: 2.0.0 (arm64, x86_64); `codesign --verify --deep --strict` OK; `codesign -d --entitlements -`: `com.apple.security.app-sandbox` only.
- `scripts/measure.sh` with the prayer layer on (the shared container already had it on): 0.00% (ps), **0.092%** from CPU time, **14.1 MB** peak footprint, **0** idle wake-ups in 120 s. Targets: ≤ 0.1%, ≤ 60 MB, ≤ 1 a minute.
- `git diff origin/main -- Chronobar/Vendor/Adhan`: empty.
- `open -n dist/Chronobar.app`: pid 15575, quit by its PID only; the other Chronobar (pid 1299, another checkout) left running. Launching this build added `chronobar.prayer.methodChoice = automatic` to the shared container, which is how its stored `muslimWorldLeague` reads anyway.

## Known gaps / still open
- **Not seen in the running app** beyond a launch: the cards and the picker were checked by tests and offscreen screenshots (CB-9 carries the walk).
- **The README Roadmap** still lists CB-15 unticked; that line was outside the file list.
- **CB-18** (method wording on a card) and **CB-19** (launch save) are open.

## What's next
The coordinator's review and merge of PR #8; then CB-7 (the rules files) and the 2.0.0 release by `docs/release-checklist.md`, both outside a worker's reach.
