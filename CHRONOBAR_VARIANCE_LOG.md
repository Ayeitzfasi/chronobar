# Chronobar — Variance Log

Running record of where the project diverged from intent. Two kinds of entries, kept
distinct:

- **Shipped/operational variances (`V-#`)** — something behaved differently than the
  plan assumed: a wrong default, a gotcha hit on first run, an infra reality the docs
  didn't expect. Records the gap and what closed it, so it isn't repeated.
- **Documentation concerns (`VAR-#`)** — a claim that is stale, best-match, or
  unverified and could be mistaken for confirmed fact. Records what was written, what
  is actually true, and the action needed.

**Related:** `CHRONOBAR_OPEN_ITEMS.md` (forward work) ·
`docs/CHRONOBAR_BUILD_STATUS.md` (scoreboard).
**Last updated:** 7 December 2026 (session 10).

---

## Shipped / operational variances (`V-#`)

### V-1 — macOS lists Kolkata as `Asia/Calcutta`, so typing "Asia/Kolkata" found nothing  · status: resolved in session 01 · logged 6 December 2026
**What the plan assumed:** a person can type any IANA zone name in the add sheet and find it in `TimeZone.knownTimeZoneIdentifiers`.
**What happened:** Foundation lists the older name, `Asia/Calcutta`, and not `Asia/Kolkata`; `TimeZone(identifier: "Asia/Kolkata")` still resolves. The add sheet's zone search returned nothing for the modern name.
**What closed it:** the zone search now combines Foundation's list with the cities' own identifiers, puts an exact match first, and accepts a typed name when `TimeZone(identifier:)` is non-nil. A test covers it. A path-like name such as `../x` is rejected by `TimeZone(identifier:)`, so typed text never reaches a file path.

---

## Documentation concerns (`VAR-#`)

### VAR-1 — README `## Roadmap` is the 1.0 roadmap  · status: resolved in session 04 (once PR #7 merges) · logged 6 December 2026
**What's written:** `README.md` ends with a `## Roadmap` checklist: the 1.0 features ticked, and "Working hours shading", "Best overlap indicator", "Copy formatted time string" and "EventKit calendar integration" unticked.
**What's actually true:** the plan is the Chronobar 2.0 PRD (`docs/2026-12-06-prd-chronobar-2.md`). Calendar integration is out of scope there, and working hours shading, best overlap and copy-time are not in the PRD at all. The scoreboard is the source of truth for "where are we".
**Action needed:** task 6 (CB-6) rewrites the Roadmap section; the Ledger setup left it alone on purpose and only added the "Where are we?" block. Tracked as CB-6. **Severity:** low.
**What closed it:** session 04 rewrote the Roadmap from the 2.0 PRD and the scoreboard: the 2.0 features, the release as Fasi's step, CB-15 next; the 1.0 wishlist items not in the PRD are gone.

### VAR-2 — README Features line quotes 2.0 idle numbers, but the latest release is 1.0.0  · status: resolved in session 04 (once PR #7 merges) · logged 6 December 2026
**What's written:** the README's Features list says Chronobar "idles at about 0.1% CPU and 14 MB with the panel closed (measured with `scripts/measure.sh` on 6 Dec 2026)".
**What's actually true:** the measurement is of the 2.0 work on `main` (PR #2). The only published release is v1.0.0 (14 April 2026), which does not have that work (the PRD records 1.0 as the baseline, measured first). Someone reading the README next to the download link could take the numbers as true of the download.
**Action needed:** CB-6 (README rewrite) should say which version the numbers describe, or keep the line out until 2.0.0 is released. Tracked as CB-6. **Severity:** low.
**What closed it:** session 04's README says the idle numbers describe version 2.0.0 "built from `main`, not the 1.0.0 release", and its version note says the newest published release is still 1.0.0 until the release checklist has been run.

### VAR-3 — README still says to add zones through "gear icon → Manage Time Zones"  · status: resolved in session 04 (once PR #7 merges) · logged 6 December 2026
**What's written:** a line under the README's setup or usage text says default time zones are changed from the gear icon, then Manage Time Zones.
**What's actually true:** from task 3 on (once PR #4 merges) zones are managed in the "Chronobar" window, opened from "Open Chronobar" in the panel; the settings window only holds Launch at Login, and Manage Time Zones no longer exists.
**Action needed:** correct the line when the README is rewritten in CB-6. Task 3 may touch only the README's Features and Roadmap sections, so it left this line alone. **Severity:** low.
**What closed it:** session 04's README says the default places are changed in the Chronobar window, opened from "Open Chronobar" in the panel.

### VAR-4 — The PRD says the London–Toronto gap is 5 hours "otherwise", but it is 4 hours in two weeks of the year  · status: resolved in session 04 (once PR #7 merges) · logged 6 December 2026 (session 02)
**What's written:** PRD F4 (`docs/2026-12-06-prd-chronobar-2.md`) and the task spec say that with London as the base and Toronto added, from 1 March 2027 the gap is 4 hours from 14 to 28 March 2027 and 5 hours otherwise.
**What's actually true:** the gap is also 4 hours from 31 October 2027 01:00 UTC to 7 November 2027 06:00 UTC (the UK has gone back and the US has not yet). The tests in `DaylightSavingServiceTests.swift` check the March period exactly as specified and the autumn week as well, and the Coming changes list shows both.
**Action needed:** Fasi or the coordinator corrects the PRD's test line ("5 hours otherwise, except 31 October to 7 November"). The task could not edit the PRD (not on its file list). **Severity:** low.
**What closed it:** session 04 (on the coordinator's instruction) corrected PRD F4's test line to name both 4-hour periods: 14 to 28 March 2027, and 31 October 2027 01:00 UTC to 7 November 2027 06:00 UTC.

### VAR-5 — The release checklist pushes `prod` directly, which the new pre-push hook refuses  · status: resolved in session 10 (once its pull request merges) · logged 6 December 2026 (session 09)
**What's written:** `docs/release-checklist.md` step 2 merges `main` into `prod` locally and runs `git push origin prod`. Session 09's `hooks/pre-push` (the template's, unchanged) refuses any push to `prod`, and its message says prod is released "through a pull request from main into prod". `CLAUDE.md`'s Production line (the coordinator's wording) says "A person merges main into prod … as docs/release-checklist.md describes".
**What's actually true:** on any Mac where `git config core.hooksPath hooks` is set, step 2 is refused, and so is a push that creates `prod`. A direct push to `prod` also runs no checks, because the workflow runs on pull requests only. A person creates or updates `prod` on GitHub, never by a push.
**Action needed:** change step 2 to a pull request from `main` into `prod`, which runs the checks. Session 09 could not edit the checklist (not on its file list). **Severity:** medium.
**What closed it:** the coordinator decided on 7 December 2026 that releases go through a pull request from `main` into `prod`, merged by a person on GitHub with a merge commit; agents never open or merge it. Session 10 rewrote step 2 that way (the `gh pr create --base prod --head main` command and the web steps, wait for the checks, merge with a merge commit), and step 3 now builds from `origin/prod` after a `git fetch`. Fasi created `prod` on GitHub on 7 December 2026, at `main`'s commit `9fb9bf3`.

---

## Status values

| Status | Meaning |
|---|---|
| Open | Logged, not yet corrected |
| Resolved | Corrected / closed (kept for the trail) |
| Deferred | Known, intentionally not addressed now |
