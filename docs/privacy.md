# Chronobar privacy

Chronobar 2.0.0 is a world clock that runs entirely on your Mac. This page says what it does and does not do with data, and how an IT team can check it.

## In short

- **No network connections.** Chronobar never connects to the internet or your local network.
- **No analytics, no tracking, no crash reporting.** Nothing about how you use it is collected or sent anywhere.
- **No location services.** Chronobar never asks where you are. You pick cities by name from its built-in list, or type a time zone name.
- **Only settings are stored, on your Mac**, inside Chronobar's own sandbox container: your own, and, while your organisation's profile is installed, its locations.

## No network connections

Chronobar is built with the macOS App Sandbox turned on and **no network entitlement**: no `com.apple.security.network.client` and no `com.apple.security.network.server`. Inside the sandbox, macOS itself blocks any network connection the app tried to make.

To check this on a copy of the app:

```bash
codesign -d --entitlements - /Applications/Chronobar.app
```

The output lists one entitlement, `com.apple.security.app-sandbox`, set to true, and nothing else. (`codesign` comes with macOS's Command Line Tools; the `-` sends the entitlements to the terminal.)

Prayer times are worked out on the Mac by the [Adhan](https://github.com/batoulapps/adhan-swift) library, which is copied into the app. Time zones and daylight-saving dates come from macOS's own time zone data. Neither needs the network.

**Check for Updates…** in the menu bar panel opens Chronobar's releases page (`https://github.com/Ayeitzfasi/chronobar/releases/latest`) in your default browser. Your browser makes that visit, as it would for any link. Chronobar itself connects to nothing and does not check for updates on its own. The panel shows the version you are running, so you can compare it with the newest release.

## What is stored, and where

Chronobar stores only settings, in its sandbox container at `~/Library/Containers/com.chronobar.app/` (the standard macOS preferences for a sandboxed app). These are:

| Setting | Key | What it holds |
| --- | --- | --- |
| Your locations | `chronobar.savedZones` | Each place's name, time zone, order, whether it is the base, and, for a city from the list, its country and coordinates. While an organisation's profile is installed, its locations are saved here too, with the profile's country and coordinates and the flags `isManaged`, `replacesOwnLocation` and `isPersonalBase`, so their ids and the base choice survive a restart. At the first launch after the profile is removed they are dropped, except one that took the place of your own copy of the same location (`replacesOwnLocation`): that one is given back to you and stays in your list, keeping the profile's country and coordinates. |
| Saves that could not be read | `chronobar.savedZones.unreadable` and `chronobar.savedZones.unreadable.latest` | Written only if `chronobar.savedZones` could not be read: a copy of that save, exactly as it was, so a later save cannot lose it. The first copy is never overwritten; a later, different one goes under `.latest`, replacing an earlier one there, so at most two copies are kept. Local like the rest: Chronobar itself never sends them anywhere. If you copy them to the clipboard, see the clipboard note below the table. |
| A dismissed notice about those saves | `chronobar.savedZones.unreadable.dismissed` | Written only when you dismiss the window's notice that your saved places could not be read: a fingerprint of the kept copies it was about (a SHA-256 digest of each), so the notice stays hidden until a different copy is kept. No place names or coordinates. It stays on your Mac like the rest. |
| Prayer times on or off | `chronobar.prayer.enabled` | True or false. |
| Prayer calculation method | `chronobar.prayer.methodChoice` | `automatic` (each place's country picks the method) or one method, for example `ummAlQura`. Chronobar 2.0.0 before this key saved the method as `chronobar.prayer.method`; that key is read only while the new one has never been saved, is never written, and is removed the first time the new one is saved. |
| Asr method | `chronobar.prayer.asr` | `standard` or `hanafi`. |
| Launch at Login | (macOS's login items) | Managed by macOS, not by Chronobar's settings. |

The coordinates are those of the city you picked from the list, or those your organisation's profile gives, never your own position. Under the automatic prayer method, a place's country, which picks its method, comes from the city you picked (or the profile's location), never from where you are, and it never leaves the Mac. Nothing is stored anywhere else, and nothing is synced to iCloud or any server. Two buttons put text on the clipboard, the same shared clipboard any app uses: **Copy** in the menu bar panel copies each place's name, time and day, and **Copy to Clipboard**, in the window's notice that your saved places could not be read, copies the kept data. macOS may share the clipboard with your other Apple devices through Universal Clipboard.

To remove everything Chronobar has stored, quit it and delete `~/Library/Containers/com.chronobar.app/`.

## Sensitive settings: prayer times

The prayer settings can show a person's religious practice:

- `chronobar.prayer.enabled`, `chronobar.prayer.methodChoice` (and, from before it, `chronobar.prayer.method`) and `chronobar.prayer.asr` (the person's own settings);
- `PrayerLayerEnabled`, `PrayerMethod` and `AsrMethod` (the same settings when an organisation presets them; see [Managed settings](../README.md#managed-settings-for-it)).

Data that reveals religious beliefs is **special-category data** under the GDPR (Article 9), which needs extra care. Chronobar treats it that way:

- These settings **never leave the Mac**. Chronobar sends nothing anywhere, and the settings stay in its sandbox container.
- The prayer layer is **off by default**. A person turns it on themselves in Settings, unless their organisation's profile sets `PrayerLayerEnabled`.
- When an organisation's profile sets a prayer setting, Chronobar keeps it apart from the person's own choice and never saves the organisation's value as theirs. If the profile is removed, the person's own settings come back.

**For IT teams:** a configuration profile that turns the prayer layer on, or picks a method or Asr school, for some staff and not others says something about those staff's religion. The profile and its assignment live in your device management system, not in Chronobar. Before presetting these keys, think about what that says about your staff, who in your organisation can see which profile a person has, and whether you need to preset them at all. Leaving them out leaves each person free to choose for themselves.

## Managed settings

An organisation can preset Chronobar's locations, base location and prayer settings with a configuration profile (see the README and `docs/managed-settings.mobileconfig`). macOS delivers the profile's values to the app on the Mac; Chronobar reads them, and saves the profile's locations with your own in its sandbox container while the profile is installed (see the table above). Chronobar sends nothing back to the organisation or anyone else.

## The Xcode project

Released builds are made with `scripts/build-app.sh`, which signs the app with `scripts/Chronobar.entitlements` (the App Sandbox and nothing else). The Xcode project kept in the repo no longer asks for calendar, location or user-selected-file access: the settings Chronobar 1.0 left there were turned off or removed (open item CB-16). An Xcode build has not been checked yet, because the Mac this was done on has no Xcode; `codesign -d --entitlements -` on such a build shows what it asks for.

## Questions

Chronobar is open source under the MIT licence: the code that does all of the above is at <https://github.com/Ayeitzfasi/chronobar>.
