# Adhan (vendored)

- **Source:** https://github.com/batoulapps/adhan-swift
- **Commit:** `2afede7ab48570b41d2429d704ae0b872838a72b` ("Merge pull request #111 from batoulapps/fix/date-line-solar-day", committed 4 December 2026)
- **Copied:** 6 December 2026
- **Licence:** MIT, in `LICENSE` next to this file (Copyright (c) 2016 Batoul Apps)
- **What was copied:** every file under the library's `Sources/`, in the same folders. Nothing else from the repository.
- **Local changes:** no local changes.

Chronobar compiles these files into its own module (Swift Package Manager and the Xcode project both pick up this folder), so the app has no package dependency and needs no network. The app's own code uses the library from `Chronobar/Services/PrayerTimesService.swift`.

To update: clone the repository into a temporary folder outside this repo, check out the new commit, copy its `Sources/` here unchanged, and change the commit, the date and the note above. Then run `scripts/test.sh`: the reference cases in `Tests/ChronobarTests/Fixtures/` must still match to the minute.
