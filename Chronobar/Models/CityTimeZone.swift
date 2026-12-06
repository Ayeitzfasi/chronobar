import Foundation

/// A real place a person can add: its name, country, position and IANA time zone.
/// The coordinates are public facts, to 2 decimal places. The prayer times layer relies on them.
struct CityTimeZone: Identifiable, Equatable {
    /// Stable between launches, so a list or a selection does not rebuild itself. Two places can share a
    /// zone (Mumbai and Pune), and a name is unique, so the pair is.
    var id: String { "\(label)|\(identifier)" }
    let label: String
    let country: String
    let latitude: Double
    let longitude: Double
    let identifier: String
}

enum CityTimeZoneMap {
    /// Curated list of cities with their country, coordinates and IANA time zone identifier, sorted by name.
    /// Used to make the zone search human-friendly (search "Mumbai" or "India" finds Asia/Kolkata).
    /// Every city that Chronobar 1.0 offered is still here.
    static let all: [CityTimeZone] = cities.sorted { $0.label.localizedStandardCompare($1.label) == .orderedAscending }

    private static func c(_ label: String, _ country: String, _ latitude: Double, _ longitude: Double, _ identifier: String) -> CityTimeZone {
        CityTimeZone(label: label, country: country, latitude: latitude, longitude: longitude, identifier: identifier)
    }

    private static let cities: [CityTimeZone] = [
        // Cities Chronobar 1.0 already offered
        c("Abu Dhabi", "United Arab Emirates", 24.45, 54.38, "Asia/Dubai"),
        c("Amsterdam", "Netherlands", 52.37, 4.90, "Europe/Amsterdam"),
        c("Athens", "Greece", 37.98, 23.73, "Europe/Athens"),
        c("Auckland", "New Zealand", -36.85, 174.76, "Pacific/Auckland"),
        c("Baghdad", "Iraq", 33.31, 44.36, "Asia/Baghdad"),
        c("Bangalore", "India", 12.97, 77.59, "Asia/Kolkata"),
        c("Bangkok", "Thailand", 13.76, 100.50, "Asia/Bangkok"),
        c("Beijing", "China", 39.90, 116.41, "Asia/Shanghai"),
        c("Berlin", "Germany", 52.52, 13.41, "Europe/Berlin"),
        c("Bogota", "Colombia", 4.71, -74.07, "America/Bogota"),
        c("Brussels", "Belgium", 50.85, 4.35, "Europe/Brussels"),
        c("Buenos Aires", "Argentina", -34.60, -58.38, "America/Argentina/Buenos_Aires"),
        c("Cairo", "Egypt", 30.04, 31.24, "Africa/Cairo"),
        c("Chennai", "India", 13.08, 80.27, "Asia/Kolkata"),
        c("Chicago", "United States", 41.88, -87.63, "America/Chicago"),
        c("Colombo", "Sri Lanka", 6.93, 79.86, "Asia/Colombo"),
        c("Copenhagen", "Denmark", 55.68, 12.57, "Europe/Copenhagen"),
        c("Dallas", "United States", 32.78, -96.80, "America/Chicago"),
        c("Dhaka", "Bangladesh", 23.81, 90.41, "Asia/Dhaka"),
        c("Dubai", "United Arab Emirates", 25.20, 55.27, "Asia/Dubai"),
        c("Dublin", "Ireland", 53.35, -6.26, "Europe/Dublin"),
        c("Frankfurt", "Germany", 50.11, 8.68, "Europe/Berlin"),
        c("Helsinki", "Finland", 60.17, 24.94, "Europe/Helsinki"),
        c("Hong Kong", "China", 22.32, 114.17, "Asia/Hong_Kong"),
        c("Houston", "United States", 29.76, -95.37, "America/Chicago"),
        c("Hyderabad", "India", 17.39, 78.49, "Asia/Kolkata"),
        c("Istanbul", "Turkey", 41.01, 28.98, "Europe/Istanbul"),
        c("Jakarta", "Indonesia", -6.21, 106.85, "Asia/Jakarta"),
        c("Johannesburg", "South Africa", -26.20, 28.05, "Africa/Johannesburg"),
        c("Karachi", "Pakistan", 24.86, 67.01, "Asia/Karachi"),
        c("Kathmandu", "Nepal", 27.72, 85.32, "Asia/Kathmandu"),
        c("Kolkata", "India", 22.57, 88.36, "Asia/Kolkata"),
        c("Kuala Lumpur", "Malaysia", 3.14, 101.69, "Asia/Kuala_Lumpur"),
        c("Kuwait City", "Kuwait", 29.38, 47.99, "Asia/Kuwait"),
        c("Lagos", "Nigeria", 6.52, 3.38, "Africa/Lagos"),
        c("Lahore", "Pakistan", 31.55, 74.34, "Asia/Karachi"),
        c("Lima", "Peru", -12.05, -77.04, "America/Lima"),
        c("Lisbon", "Portugal", 38.72, -9.14, "Europe/Lisbon"),
        c("London", "United Kingdom", 51.51, -0.13, "Europe/London"),
        c("Los Angeles", "United States", 34.05, -118.24, "America/Los_Angeles"),
        c("Madrid", "Spain", 40.42, -3.70, "Europe/Madrid"),
        c("Manila", "Philippines", 14.60, 120.98, "Asia/Manila"),
        c("Melbourne", "Australia", -37.81, 144.96, "Australia/Melbourne"),
        c("Mexico City", "Mexico", 19.43, -99.13, "America/Mexico_City"),
        c("Miami", "United States", 25.76, -80.19, "America/New_York"),
        c("Milan", "Italy", 45.46, 9.19, "Europe/Rome"),
        c("Moscow", "Russia", 55.76, 37.62, "Europe/Moscow"),
        c("Mumbai", "India", 19.08, 72.88, "Asia/Kolkata"),
        c("Nairobi", "Kenya", -1.29, 36.82, "Africa/Nairobi"),
        c("New Delhi", "India", 28.61, 77.21, "Asia/Kolkata"),
        c("New York", "United States", 40.71, -74.01, "America/New_York"),
        c("Osaka", "Japan", 34.69, 135.50, "Asia/Tokyo"),
        c("Oslo", "Norway", 59.91, 10.75, "Europe/Oslo"),
        c("Paris", "France", 48.86, 2.35, "Europe/Paris"),
        c("Perth", "Australia", -31.95, 115.86, "Australia/Perth"),
        c("Pune", "India", 18.52, 73.86, "Asia/Kolkata"),
        c("Riyadh", "Saudi Arabia", 24.71, 46.68, "Asia/Riyadh"),
        c("Rome", "Italy", 41.90, 12.50, "Europe/Rome"),
        c("San Francisco", "United States", 37.77, -122.42, "America/Los_Angeles"),
        c("Santiago", "Chile", -33.45, -70.67, "America/Santiago"),
        c("Sao Paulo", "Brazil", -23.55, -46.63, "America/Sao_Paulo"),
        c("Seattle", "United States", 47.61, -122.33, "America/Los_Angeles"),
        c("Seoul", "South Korea", 37.57, 126.98, "Asia/Seoul"),
        c("Shanghai", "China", 31.23, 121.47, "Asia/Shanghai"),
        c("Singapore", "Singapore", 1.35, 103.82, "Asia/Singapore"),
        c("Stockholm", "Sweden", 59.33, 18.07, "Europe/Stockholm"),
        c("Sydney", "Australia", -33.87, 151.21, "Australia/Sydney"),
        c("Taipei", "Taiwan", 25.03, 121.57, "Asia/Taipei"),
        c("Tehran", "Iran", 35.69, 51.39, "Asia/Tehran"),
        c("Tel Aviv", "Israel", 32.09, 34.78, "Asia/Jerusalem"),
        c("Tokyo", "Japan", 35.68, 139.69, "Asia/Tokyo"),
        c("Toronto", "Canada", 43.65, -79.38, "America/Toronto"),
        c("Vancouver", "Canada", 49.28, -123.12, "America/Vancouver"),
        c("Vienna", "Austria", 48.21, 16.37, "Europe/Vienna"),
        c("Warsaw", "Poland", 52.23, 21.01, "Europe/Warsaw"),
        c("Washington DC", "United States", 38.91, -77.04, "America/New_York"),
        c("Zurich", "Switzerland", 47.38, 8.54, "Europe/Zurich"),

        // Europe
        c("Barcelona", "Spain", 41.39, 2.17, "Europe/Madrid"),
        c("Belgrade", "Serbia", 44.79, 20.45, "Europe/Belgrade"),
        c("Bucharest", "Romania", 44.43, 26.10, "Europe/Bucharest"),
        c("Budapest", "Hungary", 47.50, 19.04, "Europe/Budapest"),
        c("Edinburgh", "United Kingdom", 55.95, -3.19, "Europe/London"),
        c("Geneva", "Switzerland", 46.20, 6.14, "Europe/Zurich"),
        c("Hamburg", "Germany", 53.55, 9.99, "Europe/Berlin"),
        c("Kyiv", "Ukraine", 50.45, 30.52, "Europe/Kiev"),
        c("Luxembourg", "Luxembourg", 49.61, 6.13, "Europe/Luxembourg"),
        c("Manchester", "United Kingdom", 53.48, -2.24, "Europe/London"),
        c("Minsk", "Belarus", 53.90, 27.57, "Europe/Minsk"),
        c("Munich", "Germany", 48.14, 11.58, "Europe/Berlin"),
        c("Prague", "Czechia", 50.08, 14.44, "Europe/Prague"),
        c("Reykjavik", "Iceland", 64.15, -21.94, "Atlantic/Reykjavik"),
        c("Riga", "Latvia", 56.95, 24.11, "Europe/Riga"),
        c("Saint Petersburg", "Russia", 59.93, 30.34, "Europe/Moscow"),
        c("Sofia", "Bulgaria", 42.70, 23.32, "Europe/Sofia"),
        c("Tallinn", "Estonia", 59.44, 24.75, "Europe/Tallinn"),
        c("Vilnius", "Lithuania", 54.69, 25.28, "Europe/Vilnius"),
        c("Zagreb", "Croatia", 45.81, 15.98, "Europe/Zagreb"),

        // Middle East and Africa
        c("Abidjan", "Ivory Coast", 5.36, -4.01, "Africa/Abidjan"),
        c("Accra", "Ghana", 5.60, -0.19, "Africa/Accra"),
        c("Addis Ababa", "Ethiopia", 9.03, 38.74, "Africa/Addis_Ababa"),
        c("Algiers", "Algeria", 36.75, 3.06, "Africa/Algiers"),
        c("Amman", "Jordan", 31.95, 35.93, "Asia/Amman"),
        c("Beirut", "Lebanon", 33.89, 35.50, "Asia/Beirut"),
        c("Cape Town", "South Africa", -33.92, 18.42, "Africa/Johannesburg"),
        c("Casablanca", "Morocco", 33.57, -7.59, "Africa/Casablanca"),
        c("Damascus", "Syria", 33.51, 36.28, "Asia/Damascus"),
        c("Dakar", "Senegal", 14.72, -17.47, "Africa/Dakar"),
        c("Dar es Salaam", "Tanzania", -6.79, 39.21, "Africa/Dar_es_Salaam"),
        c("Doha", "Qatar", 25.29, 51.53, "Asia/Qatar"),
        c("Harare", "Zimbabwe", -17.83, 31.05, "Africa/Harare"),
        c("Jeddah", "Saudi Arabia", 21.54, 39.17, "Asia/Riyadh"),
        c("Jerusalem", "Israel", 31.77, 35.21, "Asia/Jerusalem"),
        c("Kampala", "Uganda", 0.35, 32.58, "Africa/Kampala"),
        c("Khartoum", "Sudan", 15.50, 32.56, "Africa/Khartoum"),
        c("Kigali", "Rwanda", -1.94, 30.06, "Africa/Kigali"),
        c("Kinshasa", "Democratic Republic of the Congo", -4.44, 15.27, "Africa/Kinshasa"),
        c("Luanda", "Angola", -8.84, 13.23, "Africa/Luanda"),
        c("Manama", "Bahrain", 26.23, 50.59, "Asia/Bahrain"),
        c("Mecca", "Saudi Arabia", 21.39, 39.86, "Asia/Riyadh"),
        c("Medina", "Saudi Arabia", 24.47, 39.61, "Asia/Riyadh"),
        c("Muscat", "Oman", 23.59, 58.41, "Asia/Muscat"),
        c("Tunis", "Tunisia", 36.81, 10.18, "Africa/Tunis"),

        // Asia
        c("Ahmedabad", "India", 23.02, 72.57, "Asia/Kolkata"),
        c("Almaty", "Kazakhstan", 43.24, 76.89, "Asia/Almaty"),
        c("Baku", "Azerbaijan", 40.41, 49.87, "Asia/Baku"),
        c("Busan", "South Korea", 35.18, 129.08, "Asia/Seoul"),
        c("Chengdu", "China", 30.57, 104.07, "Asia/Shanghai"),
        c("Guangzhou", "China", 23.13, 113.26, "Asia/Shanghai"),
        c("Hanoi", "Vietnam", 21.03, 105.85, "Asia/Ho_Chi_Minh"),
        c("Ho Chi Minh City", "Vietnam", 10.82, 106.63, "Asia/Ho_Chi_Minh"),
        c("Islamabad", "Pakistan", 33.68, 73.05, "Asia/Karachi"),
        c("Kabul", "Afghanistan", 34.53, 69.17, "Asia/Kabul"),
        c("Male", "Maldives", 4.18, 73.51, "Indian/Maldives"),
        c("Novosibirsk", "Russia", 55.01, 82.93, "Asia/Novosibirsk"),
        c("Phnom Penh", "Cambodia", 11.56, 104.92, "Asia/Phnom_Penh"),
        c("Sapporo", "Japan", 43.06, 141.35, "Asia/Tokyo"),
        c("Shenzhen", "China", 22.54, 114.06, "Asia/Shanghai"),
        c("Tashkent", "Uzbekistan", 41.30, 69.24, "Asia/Tashkent"),
        c("Tbilisi", "Georgia", 41.72, 44.79, "Asia/Tbilisi"),
        c("Ulaanbaatar", "Mongolia", 47.89, 106.91, "Asia/Ulaanbaatar"),
        c("Vladivostok", "Russia", 43.12, 131.89, "Asia/Vladivostok"),
        c("Yangon", "Myanmar", 16.87, 96.20, "Asia/Yangon"),
        c("Yekaterinburg", "Russia", 56.84, 60.60, "Asia/Yekaterinburg"),
        c("Yerevan", "Armenia", 40.18, 44.51, "Asia/Yerevan"),

        // North and Central America and the Caribbean
        c("Anchorage", "United States", 61.22, -149.90, "America/Anchorage"),
        c("Atlanta", "United States", 33.75, -84.39, "America/New_York"),
        c("Austin", "United States", 30.27, -97.74, "America/Chicago"),
        c("Boston", "United States", 42.36, -71.06, "America/New_York"),
        c("Calgary", "Canada", 51.05, -114.07, "America/Edmonton"),
        c("Denver", "United States", 39.74, -104.99, "America/Denver"),
        c("Edmonton", "Canada", 53.55, -113.49, "America/Edmonton"),
        c("Guadalajara", "Mexico", 20.66, -103.35, "America/Mexico_City"),
        c("Guatemala City", "Guatemala", 14.63, -90.51, "America/Guatemala"),
        c("Halifax", "Canada", 44.65, -63.58, "America/Halifax"),
        c("Havana", "Cuba", 23.11, -82.37, "America/Havana"),
        c("Honolulu", "United States", 21.31, -157.86, "Pacific/Honolulu"),
        c("Kingston", "Jamaica", 17.97, -76.79, "America/Jamaica"),
        c("Las Vegas", "United States", 36.17, -115.14, "America/Los_Angeles"),
        c("Minneapolis", "United States", 44.98, -93.27, "America/Chicago"),
        c("Monterrey", "Mexico", 25.69, -100.32, "America/Monterrey"),
        c("Montreal", "Canada", 45.50, -73.57, "America/Toronto"),
        c("Ottawa", "Canada", 45.42, -75.70, "America/Toronto"),
        c("Panama City", "Panama", 8.98, -79.52, "America/Panama"),
        c("Philadelphia", "United States", 39.95, -75.17, "America/New_York"),
        c("Phoenix", "United States", 33.45, -112.07, "America/Phoenix"),
        c("San Diego", "United States", 32.72, -117.16, "America/Los_Angeles"),
        c("San Jose", "Costa Rica", 9.93, -84.08, "America/Costa_Rica"),
        c("San Juan", "Puerto Rico", 18.47, -66.11, "America/Puerto_Rico"),
        c("Santo Domingo", "Dominican Republic", 18.49, -69.93, "America/Santo_Domingo"),
        c("St. John's", "Canada", 47.56, -52.71, "America/St_Johns"),
        c("Tijuana", "Mexico", 32.51, -117.04, "America/Tijuana"),
        c("Winnipeg", "Canada", 49.90, -97.14, "America/Winnipeg"),

        // South America
        c("Asuncion", "Paraguay", -25.26, -57.58, "America/Asuncion"),
        c("Brasilia", "Brazil", -15.79, -47.88, "America/Sao_Paulo"),
        c("Caracas", "Venezuela", 10.48, -66.90, "America/Caracas"),
        c("La Paz", "Bolivia", -16.49, -68.12, "America/La_Paz"),
        c("Manaus", "Brazil", -3.12, -60.02, "America/Manaus"),
        c("Medellin", "Colombia", 6.24, -75.58, "America/Bogota"),
        c("Montevideo", "Uruguay", -34.90, -56.16, "America/Montevideo"),
        c("Quito", "Ecuador", -0.18, -78.47, "America/Guayaquil"),
        c("Rio de Janeiro", "Brazil", -22.91, -43.17, "America/Sao_Paulo"),

        // Oceania
        c("Adelaide", "Australia", -34.93, 138.60, "Australia/Adelaide"),
        c("Apia", "Samoa", -13.83, -171.76, "Pacific/Apia"),
        c("Brisbane", "Australia", -27.47, 153.03, "Australia/Brisbane"),
        c("Canberra", "Australia", -35.28, 149.13, "Australia/Sydney"),
        c("Christchurch", "New Zealand", -43.53, 172.64, "Pacific/Auckland"),
        c("Darwin", "Australia", -12.46, 130.84, "Australia/Darwin"),
        c("Guam", "Guam", 13.44, 144.79, "Pacific/Guam"),
        c("Hobart", "Australia", -42.88, 147.33, "Australia/Hobart"),
        c("Noumea", "New Caledonia", -22.28, 166.46, "Pacific/Noumea"),
        c("Nuku'alofa", "Tonga", -21.14, -175.20, "Pacific/Tongatapu"),
        c("Papeete", "French Polynesia", -17.54, -149.57, "Pacific/Tahiti"),
        c("Port Moresby", "Papua New Guinea", -9.44, 147.18, "Pacific/Port_Moresby"),
        c("Suva", "Fiji", -18.14, 178.44, "Pacific/Fiji"),
        c("Wellington", "New Zealand", -41.29, 174.78, "Pacific/Auckland"),
    ]

    /// Cities whose name, country or zone identifier contains `query`, best matches first: a name that
    /// starts with it, then a name that contains it, then a country, then a zone identifier.
    /// Case and accents do not matter. An empty query returns every city.
    static func search(_ query: String) -> [CityTimeZone] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return all }
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        func rank(_ city: CityTimeZone) -> Int? {
            if let range = city.label.range(of: needle, options: options) {
                return range.lowerBound == city.label.startIndex ? 0 : 1
            }
            if city.country.range(of: needle, options: options) != nil { return 2 }
            if city.identifier.range(of: needle, options: options) != nil { return 3 }
            return nil
        }
        return all.compactMap { city in rank(city).map { (city, $0) } }
            .sorted { $0.1 < $1.1 }   // stable: the names stay in alphabetical order within a rank
            .map(\.0)
    }

    /// The list's city with the same name and zone as a saved location, if there is one. Locations saved
    /// by 1.0 carry no country; this gives a row its country to show without rewriting the save.
    static func city(for zone: SavedTimeZone) -> CityTimeZone? {
        all.first { $0.label == zone.label && $0.identifier == zone.identifier }
    }

    /// A saved location's country: its own, or the list's city with the same name and zone. Nil for a bare
    /// time zone that matches no city. The window shows it, and Automatic picks the prayer method by it.
    static func country(of zone: SavedTimeZone) -> String? {
        zone.country ?? city(for: zone)?.country
    }

    /// IANA zone names that match `query`, for a person who types a zone such as "Asia/Dubai" or
    /// "america/new york" instead of picking a city. An exact name comes first. Only names this Mac knows.
    static func zoneIdentifiers(matching query: String, limit: Int = 12) -> [String] {
        let typed = query.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: " ", with: "_")
        guard typed.count >= 3 else { return [] }   // two letters match half the list
        // macOS lists some zones under an older name ("Asia/Calcutta"), so the names the city list uses
        // count as known too, and a name typed exactly that this Mac accepts is offered as it was typed.
        let known = Set(TimeZone.knownTimeZoneIdentifiers).union(all.map(\.identifier))
        var exact = known.filter { $0.caseInsensitiveCompare(typed) == .orderedSame }.sorted()
        if exact.isEmpty, TimeZone(identifier: typed) != nil { exact = [typed] }
        let others = known.filter { $0.range(of: typed, options: .caseInsensitive) != nil && !exact.contains($0) }
        return Array((exact + others.sorted()).prefix(limit))
    }
}
