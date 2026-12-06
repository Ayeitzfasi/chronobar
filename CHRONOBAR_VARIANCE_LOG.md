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
**Last updated:** 6 December 2026.

---

## Shipped / operational variances (`V-#`)

None logged yet. The Ledger starts at session 00; earlier surprises are in the commit history and the bugs log.

---

## Documentation concerns (`VAR-#`)

### VAR-1 — README `## Roadmap` is the 1.0 roadmap  · status: open · logged 6 December 2026
**What's written:** `README.md` ends with a `## Roadmap` checklist: the 1.0 features ticked, and "Working hours shading", "Best overlap indicator", "Copy formatted time string" and "EventKit calendar integration" unticked.
**What's actually true:** the plan is the Chronobar 2.0 PRD (`docs/2026-12-06-prd-chronobar-2.md`). Calendar integration is out of scope there, and working hours shading, best overlap and copy-time are not in the PRD at all. The scoreboard is the source of truth for "where are we".
**Action needed:** task 6 (CB-6) rewrites the Roadmap section; the Ledger setup left it alone on purpose and only added the "Where are we?" block. Tracked as CB-6. **Severity:** low.

### VAR-2 — README Features line quotes 2.0 idle numbers, but the latest release is 1.0.0  · status: open · logged 6 December 2026
**What's written:** the README's Features list says Chronobar "idles at about 0.1% CPU and 14 MB with the panel closed (measured with `scripts/measure.sh` on 6 Dec 2026)".
**What's actually true:** the measurement is of the 2.0 work on `main` (PR #2). The only published release is v1.0.0 (14 April 2026), which does not have that work (the PRD records 1.0 as the baseline, measured first). Someone reading the README next to the download link could take the numbers as true of the download.
**Action needed:** CB-6 (README rewrite) should say which version the numbers describe, or keep the line out until 2.0.0 is released. Tracked as CB-6. **Severity:** low.

---

## Status values

| Status | Meaning |
|---|---|
| Open | Logged, not yet corrected |
| Resolved | Corrected / closed (kept for the trail) |
| Deferred | Known, intentionally not addressed now |
