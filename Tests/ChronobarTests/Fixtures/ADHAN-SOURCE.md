# Adhan reference times

`Doha-Qatar.json`, `Makkah-UmmAlQura.json` and `London-MoonsightingCommittee.json` are copied unchanged from
the Adhan Swift library's `Tests/Resources/Times/`:

- **Source:** https://github.com/batoulapps/adhan-swift, commit `2afede7ab48570b41d2429d704ae0b872838a72b`
  (the same commit as the library in `Chronobar/Vendor/Adhan/`)
- **Licence:** MIT, Copyright (c) 2016 Batoul Apps (`Chronobar/Vendor/Adhan/LICENSE`)
- **Copied:** 6 December 2026

`PrayerTimesTests` checks that the app's own prayer service gives every time in them to the minute.
Dubai-Gulf was not used: Adhan's own test allows it a minute of variance, and 27 of its 72 times are a
minute off, so it cannot be held to the minute.

`v1-saved-zones.json` in this folder is not from Adhan: see `Version1CompatibilityTests`.
