import Foundation

/// Each country's usual calculation method, for "Automatic (by country)": the one table, covering every
/// country in `CityTimeZoneMap`. Fasi decided the default by country on 6 December 2026 (OQ-1, CB-15).
///
/// Every row comes from Adhan's own description of its methods: the doc comment on `CalculationMethod` in
/// `Chronobar/Vendor/Adhan/Models/CalculationMethod.swift`, which is the same text as the methods guide its
/// README links to (`METHODS.md`, at the vendored commit `2afede7`). Where Adhan names no country that
/// fits, the country uses Muslim World League. Where the description leaves a country unclear, it uses
/// Muslim World League too, and `unclear` lists it. The same table, with its sources, is in
/// `docs/research/2026-12-06-prayer-method-by-country.md`; keep the two the same.
enum PrayerMethodByCountry {
    /// The countries for each method. Only methods `PrayerSettings.methods` offers. North America (ISNA)
    /// has no row: Adhan says the Moonsighting Committee method "is preferable" for North America.
    private static let rows: [(method: CalculationMethod, countries: [String])] = [
        // "Umm al-Qura University, Makkah." Makkah is in Saudi Arabia.
        (.ummAlQura, ["Saudi Arabia"]),
        // "Egyptian General Authority of Survey."
        (.egyptian, ["Egypt"]),
        // "University of Islamic Sciences, Karachi." Karachi is in Pakistan. Adhan calls the method
        // "generally applicable" but names no other country, so no other country is listed.
        (.karachi, ["Pakistan"]),
        // "Used in the UAE."
        (.dubai, ["United Arab Emirates"]),
        // Adhan's `qatar` method (its case comment: "Qatar"). Adhan's own reference times for it are for Doha.
        (.qatar, ["Qatar"]),
        // Adhan's `kuwait` method (its case comment: "Kuwait"). Adhan's own reference times for it are for
        // Kuwait City.
        (.kuwait, ["Kuwait"]),
        // "Used in Singapore, Malaysia, and Indonesia."
        (.singapore, ["Singapore", "Malaysia", "Indonesia"]),
        // "An approximation of the Diyanet method used in Turkey."
        (.turkey, ["Turkey"]),
        // "Institute of Geophysics, University of Tehran." Tehran is in Iran.
        (.tehran, ["Iran"]),
        // "Recommended for North America and the UK." The United States and Canada are North America by
        // any reading; the rest of the continent is in `unclear`.
        (.moonsightingCommittee, ["United Kingdom", "United States", "Canada"]),
        // "Muslim World League." Every other country in the city list: Adhan names none of them for a method.
        (.muslimWorldLeague, [
            "Afghanistan", "Algeria", "Angola", "Argentina", "Armenia", "Australia", "Austria", "Azerbaijan",
            "Bahrain", "Bangladesh", "Belarus", "Belgium", "Bolivia", "Brazil", "Bulgaria", "Cambodia", "Chile",
            "China", "Colombia", "Croatia", "Czechia", "Democratic Republic of the Congo", "Denmark", "Ecuador",
            "Estonia", "Ethiopia", "Fiji", "Finland", "France", "French Polynesia", "Georgia", "Germany", "Ghana",
            "Greece", "Hungary", "Iceland", "India", "Iraq", "Ireland", "Israel", "Italy", "Ivory Coast", "Japan",
            "Jordan", "Kazakhstan", "Kenya", "Latvia", "Lebanon", "Lithuania", "Luxembourg", "Maldives",
            "Mongolia", "Morocco", "Myanmar", "Nepal", "Netherlands", "New Caledonia", "New Zealand", "Nigeria",
            "Norway", "Oman", "Papua New Guinea", "Paraguay", "Peru", "Philippines", "Poland", "Portugal",
            "Romania", "Russia", "Rwanda", "Samoa", "Senegal", "Serbia", "South Africa", "South Korea", "Spain",
            "Sri Lanka", "Sudan", "Sweden", "Switzerland", "Syria", "Taiwan", "Tanzania", "Thailand", "Tonga",
            "Tunisia", "Uganda", "Ukraine", "Uruguay", "Uzbekistan", "Venezuela", "Vietnam", "Zimbabwe",
        ] + unclear),
    ]

    /// Countries Adhan's descriptions leave unclear, so they use Muslim World League: the rest of North
    /// America, since Adhan does not say which countries its "North America" covers; and Puerto Rico and
    /// Guam, United States territories the city list names as their own countries, which it does not say
    /// either. (Puerto Rico is both.)
    static let unclear = [
        "Costa Rica", "Cuba", "Dominican Republic", "Guatemala", "Jamaica", "Mexico", "Panama",
        "Puerto Rico", "Guam",
    ]

    /// Country name, as `CityTimeZoneMap` writes it, to method. A country listed twice keeps its first row
    /// (a test checks none is).
    static let methods: [String: CalculationMethod] = Dictionary(
        rows.flatMap { row in row.countries.map { ($0, row.method) } }, uniquingKeysWith: { first, _ in first })

    /// Every country the table lists, in its order, for the tests.
    static var listedCountries: [String] { rows.flatMap(\.countries) }

    /// The method for a country. Muslim World League for a country in no row, or none.
    static func method(forCountry country: String?) -> CalculationMethod {
        country.flatMap { methods[$0] } ?? .muslimWorldLeague
    }

    /// The method for a saved location: by its own country, or the city list's for the same name and zone
    /// (`CityTimeZoneMap.country(of:)`); Muslim World League when it has neither.
    static func method(for location: SavedTimeZone) -> CalculationMethod {
        method(forCountry: CityTimeZoneMap.country(of: location))
    }
}
