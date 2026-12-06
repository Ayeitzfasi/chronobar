# SESSION-03 — prayer times layer (CB-5) — Close-out

**Type:** outcome · **Date:** 2026-12-06 · **Brief:** [`BRIEF-session-03-prayer-times.md`](./BRIEF-session-03-prayer-times.md)

**Disposition:** **DONE**, with the gaps below. The prayer times layer is built and tested and its pull request is open. Nothing is merged, so the scoreboard says "Current once PR #6 merges".

**PR:** #6 — "feat(prayer): add a prayer times layer per location"
Fix round 1: reuse finding (Adhan's calendar helper) and a coordinate range check.
**Effort:** not measured. Neither the active time nor the token count is visible to this worker (no `/cost` or status line in its session), so neither is given. The session ran in one sitting.

## What was built — the arc
- **Vendored Adhan:** batoulapps/adhan-swift at `2afede7ab48570b41d2429d704ae0b872838a72b` (4 Dec 2026), cloned into a scratch folder outside the repo; its `Sources/` copied unchanged to `Chronobar/Vendor/Adhan/` (checked with `diff -r`), with `LICENSE` and `VENDOR.md`. No existing type or member shares a name with Adhan's (`Prayer`, `Coordinates`, `PrayerTimes`, `CalculationMethod`, its internal `PrayerDay`, and the rest), so nothing was renamed; the new types avoid them too. The Xcode project's synchronised group picks the folder up.
- **Settings (`PrayerSettings`):** "Show prayer times" off by default; the twelve methods (Muslim World League first); Asr Standard or Hanafi. Adhan's own `CalculationMethod` and `Madhab` are the stored types. Saved by `PersistenceService` as three plain keys (`chronobar.prayer.enabled`, `.method`, `.asr`); `DataStore` gained `bool`, `string` and `set`, which `UserDefaults` already has. The high-latitude rule is Adhan's `recommended(for:)` per place.
- **Service (`PrayerTimesService`, `PrayerTimesCache`):** Adhan's `PrayerTimes` is the day's result. A place's coordinates are its own, or the city list's for the same name and zone (the default places and 1.0's saves carry none); a bare zone gives "Add a city to see prayer times". The location's zone goes into Adhan's `Coordinates`, so its day is the place's own. The cache keeps one calculation per place, day and method; the minute redraw only looks up and counts down. No timer.
- **Wording (`PrayerWording`):** the six names, "Asr in 1 h 12 min" (minutes rounded up, durations from `OffsetWording`), the panel line, and the spoken versions.
- **Window:** each card shows the countdown line and today's six times, the next on an accent tint, past ones quieter; after Isha the line says "Fajr in 7 h · tomorrow 4:30 AM". **Panel:** each row adds "Asr 3:53 PM" in small secondary text. **Settings:** a grouped form with Launch at Login and a Prayer times section; `openSettings` now passes `AppState`.
- **Tests (`PrayerTimesTests`, 14):** three Adhan reference files to the minute; names; after Isha is tomorrow's Fajr (and at Isha's minute, and a minute before); after midnight is that day's Fajr; countdown rounding; panel line; no coordinates; defaults use the city list; setting defaults; the method list; persistence across a restart; unknown saved values; the high-latitude rule and Hanafi Asr; once per place per day.
- **Screenshots:** window (560 and 460 wide), an evening window (after Isha in London), panel and settings with the layer on, light and dark; fixed date 15 March 2027 10:30 UTC, places Dubai, Makkah, London, Toronto.
- **README:** a Features line and a "Prayer times" section naming Adhan, its licence and the methods.

## Decisions & assumptions
- **Fixtures: Doha-Qatar, Makkah-UmmAlQura and London-MoonsightingCommittee, not Dubai-Gulf.** The spec offered Dubai-Gulf "for example"; Adhan's own test allows it a minute of variance and 27 of its 72 times are a minute off, so it cannot pass a to-the-minute test. The three chosen match every day exactly (checked in a scratch build first).
- **The reference files use the middle-of-the-night rule; the app uses Adhan's recommended rule.** They agree below 48°; London is above, but the Moonsighting Committee method uses its own seasonal twilight and no high-latitude rule, so the result is the same. The test says so.
- **Sunrise counts as a "next" time**, as Adhan's `nextPrayer` has it, since the spec lists it among the six. So before sunrise the line reads "Sunrise in 1 h". If Fasi wants only the five prayers counted, it is a one-line change (OQ-3).
- **The panel shows nothing for a place without coordinates**, keeping rows short; the window carries the "Add a city" message.
- **The layer-on measure used a launch argument**, `-chronobar.prayer.enabled YES` (the read-only argument domain for that one process), from a scratch copy of `scripts/measure.sh` that adds it to `open -n` and matches the PID by the full command. Writing the app's defaults would also have changed the person's own Chronobar, which shares the bundle id. A scratch program showed the argument reaches `UserDefaults.bool(forKey:)`.
- **`Package.swift` was not changed:** SwiftPM now warns about two unhandled files (`Vendor/Adhan/LICENSE`, `VENDOR.md`); excluding them is outside this task's file list (CB-12).
- **gstack:** `/build-check` found no declared checks (`CHECKS: none`) and ran nothing. `/review` ran inline as one critical pass with the checklist and the security-review checklist; specialists, the adversarial subagent and the outside voice were waived (worker rules forbid subagents and outside services). `/qa` was not run: it drives a browser. `/gstack-ship` was not used: it bumps `VERSION` and writes `CHANGELOG`, which the spec does not list. gstack's one-time onboarding prompts (marker files in `~/.gstack`) were skipped.
- **Reconciled from git:** PR #5 (daylight-saving view) is merged on `main` (`2e29ab2`), so F4 is now Current.

## Review pass (same session)
- **Design (super-designer, Build then Ship gate):** off-grid 6-point gaps went to 4; the settings window lost 46 points of empty space; the next cell's time dropped its bold (the tint and the name mark it); the window screenshot grew to show all four places; an evening screenshot shows the after-Isha case.
- **Reuse review:** BLOCKED on 2, both fixed: the zone calendar was built twice in the service (now one helper), and the snapshot tests had a third copy of the city-to-location mapping (now one `locations(_:labels:)`). Two notes taken: the time formatter matches `TimeZoneService` on purpose (commented), and `TestSupport.zone` takes coordinates now.
- **Security review:** PASS, 0 blocking; 1 note (three keys saved separately; each loads on its own, so a partial save is still valid).
- **`/review`:** 0 critical, 3 informational (the `Package.swift` warning, a formatter per call while the window is open, a test-only counter on `AppState`).

## Evidence
- `scripts/test.sh`: **131 tests in 14 suites pass** (124 run, 7 skipped). Before: 116 tests in 13 suites (110 run, 6 skipped). 15 new (14 prayer tests and one gated screenshot test); nothing that passed failed.
- `MEMORY_PROBE=1 scripts/test.sh --filter MemoryGrowthTests`: 3 pass; the settings window, which now holds `AppState`, is still freed on close; redraws added -1.0 MB.
- `scripts/snapshots.sh`: the new PNGs; only `settings-{light,dark}.png` changed among the existing ones.
- `scripts/build-app.sh`: `dist/Chronobar.app` (arm64 and x86_64, 2.0.0); `codesign --verify --deep --strict` ok; `codesign -d --entitlements -`: `com.apple.security.app-sandbox` only, no network. `open -n` started pid 45875; only it was quit. The Chronobar from another checkout (pid 1299) was left alone.
- `scripts/measure.sh`, layer off: run 1 0.01% (ps), 0.117% from CPU time, 14.1 MB, 0 wake-ups; run 2 0.08% (ps), **0.058%** from CPU time, 14.3 MB, 0 wake-ups. Layer on (scratch copy with the launch argument): 0.02% (ps), **0.058%** from CPU time, 14.1 MB, 0 wake-ups. Run 1's CPU-time figure is over 0.1%: 0.14 s in the window with no wake-ups, start-up spill-over; the repeat and the layer-on run are under.
- Pushed to: branch `session-03-cb5-prayer-times` on `Ayeitzfasi/chronobar`.

## Known gaps / still open
- **Not seen in the running app.** The panel and window with the layer on were checked through offscreen screenshots and tests only; the menu bar panel cannot be opened from a script (CB-9).
- **The idle measure has the window and panel closed**, so the layer does no work in it by design; the cost while the window is open was not measured.
- **SwiftPM warning** for the vendored licence and note (CB-12).
- **Whether Sunrise should count as "next"** (OQ-3), and the per-country default method (OQ-1).

## What's next
CB-6 (ready for companies, PRD F6) once this pull request and the earlier ones are merged: managed settings can now preset the prayer layer and method through the three keys above.
