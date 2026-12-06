# Prayer method by country

**Date:** 6 December 2026 · **Session:** 05 · **Item:** CB-15 (decided as OQ-1: "Default by country now", Fasi, 6 December 2026)

Under the calculation method "Automatic (by country)", the default since CB-15, each location's prayer times use the method this table gives its country. A person can pick one method for every location in Settings instead, and an organisation's profile can set `PrayerMethod` (a method, or `automatic`), which wins and is locked.

The table in the app is `PrayerMethodByCountry` in `Chronobar/Models/PrayerMethodByCountry.swift`. This note and that file must stay the same: `PrayerMethodByCountryTests` checks that every country below has the method the code gives it.

## How the rows were chosen

- **Source.** Only Adhan's own description of its methods. The same text is in two places: the doc comment on `CalculationMethod` in `Chronobar/Vendor/Adhan/Models/CalculationMethod.swift` (vendored from commit `2afede7`), and the methods guide Adhan's README links to, [`METHODS.md`](https://github.com/batoulapps/adhan-swift/blob/2afede7ab48570b41d2429d704ae0b872838a72b/METHODS.md) at that commit. The README itself names no countries; it links to the guide.
- **Only the methods the settings offer** (`PrayerSettings.methods`): Adhan's `other` is never used.
- **A country gets a method only where Adhan names it** (or names a city or institution in it, which is said in the row). Every other country uses Muslim World League.
- **Unclear means Muslim World League.** Where Adhan's words could be read to cover a country but do not settle it, the country uses Muslim World League and is listed under "Unclear" below. No row is a guess.
- **Countries are the city list's** (`CityTimeZoneMap`), written as it writes them. All 116 are listed.

## The methods and what Adhan says

- **Umm al-Qura** (`ummAlQura`): "Umm al-Qura University, Makkah." Makkah is in Saudi Arabia: **Saudi Arabia**.
- **Egyptian** (`egyptian`): "Egyptian General Authority of Survey.": **Egypt**.
- **Karachi** (`karachi`): "University of Islamic Sciences, Karachi. A generally applicable method …" Karachi is in Pakistan: **Pakistan**. "Generally applicable" names no country, so no other country is given it.
- **Dubai** (`dubai`): "Used in the UAE.": **United Arab Emirates**.
- **Qatar** (`qatar`): the description gives only its angles; the method is Adhan's `qatar`, its case comment says "Qatar", and Adhan's own reference times for it (`Doha-Qatar.json`) are for Doha: **Qatar**.
- **Kuwait** (`kuwait`): the same: Adhan's `kuwait`, case comment "Kuwait", reference times `Kuwait City-Kuwait.json`: **Kuwait**.
- **Singapore** (`singapore`): "Used in Singapore, Malaysia, and Indonesia.": **Singapore, Malaysia, Indonesia**.
- **Turkey** (`turkey`): "An approximation of the Diyanet method used in Turkey.": **Turkey**.
- **Tehran** (`tehran`): "Institute of Geophysics, University of Tehran." Tehran is in Iran: **Iran**.
- **Moonsighting Committee** (`moonsightingCommittee`): "Recommended for North America and the UK.": **United Kingdom, United States, Canada**. The United States and Canada are North America by any reading.
- **North America (ISNA)** (`northAmerica`): "Can be used for North America, but the moonsightingCommittee method is preferable." So no country gets it: the countries it could cover get the preferred Moonsighting Committee method.
- **Muslim World League** (`muslimWorldLeague`): every other country, and any country not on the city list (a profile's location can name one).

## Unclear: Muslim World League

- **Mexico, Guatemala, Costa Rica, Panama, Cuba, Jamaica, Dominican Republic:** in North America as a continent, but Adhan does not say which countries its "North America" covers, so they are not given Moonsighting Committee.
- **Puerto Rico:** in the Caribbean and a United States territory; Adhan's "North America" does not settle either.
- **Guam:** a United States territory in the Pacific, which the city list names as its own country; Adhan says nothing that covers it.

## Locations with no country

A location saved without a country (the default places, a save from Chronobar 1.0, a typed time zone) takes the country of the city on the list with the same name and zone, as its coordinates already do. With no match it uses Muslim World League. A bare time zone with no match has no coordinates either, so it shows "Add a city to see prayer times" and no times.

## The table

| Country | Method | Why |
|---|---|---|
| Afghanistan | Muslim World League | Adhan names no method for it. |
| Algeria | Muslim World League | Adhan names no method for it. |
| Angola | Muslim World League | Adhan names no method for it. |
| Argentina | Muslim World League | Adhan names no method for it. |
| Armenia | Muslim World League | Adhan names no method for it. |
| Australia | Muslim World League | Adhan names no method for it. |
| Austria | Muslim World League | Adhan names no method for it. |
| Azerbaijan | Muslim World League | Adhan names no method for it. |
| Bahrain | Muslim World League | Adhan names no method for it. |
| Bangladesh | Muslim World League | Adhan names no method for it. |
| Belarus | Muslim World League | Adhan names no method for it. |
| Belgium | Muslim World League | Adhan names no method for it. |
| Bolivia | Muslim World League | Adhan names no method for it. |
| Brazil | Muslim World League | Adhan names no method for it. |
| Bulgaria | Muslim World League | Adhan names no method for it. |
| Cambodia | Muslim World League | Adhan names no method for it. |
| Canada | Moonsighting Committee | "Recommended for North America and the UK." |
| Chile | Muslim World League | Adhan names no method for it. |
| China | Muslim World League | Adhan names no method for it. |
| Colombia | Muslim World League | Adhan names no method for it. |
| Costa Rica | Muslim World League | Unclear (North America). |
| Croatia | Muslim World League | Adhan names no method for it. |
| Cuba | Muslim World League | Unclear (North America). |
| Czechia | Muslim World League | Adhan names no method for it. |
| Democratic Republic of the Congo | Muslim World League | Adhan names no method for it. |
| Denmark | Muslim World League | Adhan names no method for it. |
| Dominican Republic | Muslim World League | Unclear (North America). |
| Ecuador | Muslim World League | Adhan names no method for it. |
| Egypt | Egyptian | "Egyptian General Authority of Survey." |
| Estonia | Muslim World League | Adhan names no method for it. |
| Ethiopia | Muslim World League | Adhan names no method for it. |
| Fiji | Muslim World League | Adhan names no method for it. |
| Finland | Muslim World League | Adhan names no method for it. |
| France | Muslim World League | Adhan names no method for it. |
| French Polynesia | Muslim World League | Adhan names no method for it. |
| Georgia | Muslim World League | Adhan names no method for it. |
| Germany | Muslim World League | Adhan names no method for it. |
| Ghana | Muslim World League | Adhan names no method for it. |
| Greece | Muslim World League | Adhan names no method for it. |
| Guam | Muslim World League | Unclear (United States territory). |
| Guatemala | Muslim World League | Unclear (North America). |
| Hungary | Muslim World League | Adhan names no method for it. |
| Iceland | Muslim World League | Adhan names no method for it. |
| India | Muslim World League | Adhan names no method for it. |
| Indonesia | Singapore | "Used in Singapore, Malaysia, and Indonesia." |
| Iran | Tehran | "Institute of Geophysics, University of Tehran." |
| Iraq | Muslim World League | Adhan names no method for it. |
| Ireland | Muslim World League | Adhan names no method for it. |
| Israel | Muslim World League | Adhan names no method for it. |
| Italy | Muslim World League | Adhan names no method for it. |
| Ivory Coast | Muslim World League | Adhan names no method for it. |
| Jamaica | Muslim World League | Unclear (North America). |
| Japan | Muslim World League | Adhan names no method for it. |
| Jordan | Muslim World League | Adhan names no method for it. |
| Kazakhstan | Muslim World League | Adhan names no method for it. |
| Kenya | Muslim World League | Adhan names no method for it. |
| Kuwait | Kuwait | Adhan's `kuwait` method; reference times for Kuwait City. |
| Latvia | Muslim World League | Adhan names no method for it. |
| Lebanon | Muslim World League | Adhan names no method for it. |
| Lithuania | Muslim World League | Adhan names no method for it. |
| Luxembourg | Muslim World League | Adhan names no method for it. |
| Malaysia | Singapore | "Used in Singapore, Malaysia, and Indonesia." |
| Maldives | Muslim World League | Adhan names no method for it. |
| Mexico | Muslim World League | Unclear (North America). |
| Mongolia | Muslim World League | Adhan names no method for it. |
| Morocco | Muslim World League | Adhan names no method for it. |
| Myanmar | Muslim World League | Adhan names no method for it. |
| Nepal | Muslim World League | Adhan names no method for it. |
| Netherlands | Muslim World League | Adhan names no method for it. |
| New Caledonia | Muslim World League | Adhan names no method for it. |
| New Zealand | Muslim World League | Adhan names no method for it. |
| Nigeria | Muslim World League | Adhan names no method for it. |
| Norway | Muslim World League | Adhan names no method for it. |
| Oman | Muslim World League | Adhan names no method for it. |
| Pakistan | Karachi | "University of Islamic Sciences, Karachi." |
| Panama | Muslim World League | Unclear (North America). |
| Papua New Guinea | Muslim World League | Adhan names no method for it. |
| Paraguay | Muslim World League | Adhan names no method for it. |
| Peru | Muslim World League | Adhan names no method for it. |
| Philippines | Muslim World League | Adhan names no method for it. |
| Poland | Muslim World League | Adhan names no method for it. |
| Portugal | Muslim World League | Adhan names no method for it. |
| Puerto Rico | Muslim World League | Unclear (North America; United States territory). |
| Qatar | Qatar | Adhan's `qatar` method; reference times for Doha. |
| Romania | Muslim World League | Adhan names no method for it. |
| Russia | Muslim World League | Adhan names no method for it. |
| Rwanda | Muslim World League | Adhan names no method for it. |
| Samoa | Muslim World League | Adhan names no method for it. |
| Saudi Arabia | Umm al-Qura | "Umm al-Qura University, Makkah." |
| Senegal | Muslim World League | Adhan names no method for it. |
| Serbia | Muslim World League | Adhan names no method for it. |
| Singapore | Singapore | "Used in Singapore, Malaysia, and Indonesia." |
| South Africa | Muslim World League | Adhan names no method for it. |
| South Korea | Muslim World League | Adhan names no method for it. |
| Spain | Muslim World League | Adhan names no method for it. |
| Sri Lanka | Muslim World League | Adhan names no method for it. |
| Sudan | Muslim World League | Adhan names no method for it. |
| Sweden | Muslim World League | Adhan names no method for it. |
| Switzerland | Muslim World League | Adhan names no method for it. |
| Syria | Muslim World League | Adhan names no method for it. |
| Taiwan | Muslim World League | Adhan names no method for it. |
| Tanzania | Muslim World League | Adhan names no method for it. |
| Thailand | Muslim World League | Adhan names no method for it. |
| Tonga | Muslim World League | Adhan names no method for it. |
| Tunisia | Muslim World League | Adhan names no method for it. |
| Turkey | Turkey | "An approximation of the Diyanet method used in Turkey." |
| Uganda | Muslim World League | Adhan names no method for it. |
| Ukraine | Muslim World League | Adhan names no method for it. |
| United Arab Emirates | Dubai | "Used in the UAE." |
| United Kingdom | Moonsighting Committee | "Recommended for North America and the UK." |
| United States | Moonsighting Committee | "Recommended for North America and the UK." |
| Uruguay | Muslim World League | Adhan names no method for it. |
| Uzbekistan | Muslim World League | Adhan names no method for it. |
| Venezuela | Muslim World League | Adhan names no method for it. |
| Vietnam | Muslim World League | Adhan names no method for it. |
| Zimbabwe | Muslim World League | Adhan names no method for it. |

## Limits

- A method is a country's usual one, not a promise about every mosque in it; local practice differs, which is why a person can pick one method in Settings.
- Adhan's own note on Umm al-Qura ("add a +30 minute custom adjustment for Isha during Ramadan") is not applied: Chronobar adds no adjustments to any method.
- If Adhan's method descriptions change when the library is updated, check this table again (see `Chronobar/Vendor/Adhan/VENDOR.md`).
