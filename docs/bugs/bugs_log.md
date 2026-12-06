# Chronobar — Bugs Log

> A running log of defects found, reported, and fixed. Distinct from the Variance Log:
> the Variance Log (`V-#` / `VAR-#`) is "the plan or system surprised us" at a design or
> doc level; this is "a defect was found and fixed." Stable IDs `BUG-#`, never recycled.
> Reconciled on `close` — new bugs added under **Open**, fixed bugs moved to **Fixed**
> keeping their ID + a one-line resolution.

**Last updated:** 6 December 2026.

---

## Open

None known. Add new defects here with a `BUG-#` ID.

---

## Fixed (carried for the trail)

These three were fixed before the Ledger existed, so they carry no session number. They are taken from the commit messages on `main`, not re-tested.

### BUG-1 — A failed `swift build` could still produce a packaged app — FIXED (before the Ledger, 6 December 2026)
`scripts/build-app.sh` carried on after a failed build, because `set -e` does not apply inside command substitution, so an older binary could be packaged. Fixed in `5458187` (PR #1).

### BUG-2 — The menu bar panel's memory grew on every redraw — FIXED (before the Ledger, 6 December 2026)
Each conversion made a new UUID per row, so every redraw rebuilt every row; over 1,250 redraws the footprint grew by about 14 MB. Fixed by giving each row the zone's id, in `24f467f` (PR #2).

### BUG-3 — `scripts/measure.sh` could signal an unrelated process — FIXED (before the Ledger, 6 December 2026)
If the app quit on its own and the system reused its pid, the cleanup trap could have signalled an unrelated process. It now signals only a pid whose command is still the binary it launched. Fixed in `1127b01` (PR #2).
