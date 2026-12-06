import Foundation

/// What an organisation's IT team presets with a configuration profile for `com.chronobar.app`
/// (`docs/managed-settings.mobileconfig` is a sample). macOS passes the profile's values through
/// UserDefaults; `PersistenceService.loadManagedSettings` reads the ones a profile forces, and this type
/// checks them. Each setting is nil when the profile does not set it (or sets it to something the app
/// cannot use), and then it stays the person's own.
///
/// `merged(zones:prayer:)` is the one place managed values are put over the person's: managed values win,
/// and what they set is locked (the views show a lock and AppState refuses to change it).
struct ManagedSettings: Equatable {
    /// An array of dictionaries, each with `label` and `identifier` (an IANA time zone such as
    /// "Europe/London"), and optionally `country`, `latitude` and `longitude`.
    static let locationsKey = "ManagedLocations"
    /// The base location: a location's label, or failing that its identifier.
    static let baseLocationKey = "BaseLocation"
    /// Whether the prayer times layer shows (a Bool).
    static let prayerEnabledKey = "PrayerLayerEnabled"
    /// The calculation method, by Adhan's case name: "muslimWorldLeague", "ummAlQura", "egyptian", ...
    static let prayerMethodKey = "PrayerMethod"
    /// The Asr method: "standard" or "hanafi".
    static let asrMethodKey = "AsrMethod"

    static let keys = [locationsKey, baseLocationKey, prayerEnabledKey, prayerMethodKey, asrMethodKey]

    /// The organisation's locations, in the profile's order, each marked `isManaged`.
    var locations: [SavedTimeZone]?
    var baseLocation: String?
    var prayerEnabled: Bool?
    var prayerMethod: CalculationMethod?
    var asrMethod: Madhab?

    init(locations: [SavedTimeZone]? = nil, baseLocation: String? = nil, prayerEnabled: Bool? = nil,
         prayerMethod: CalculationMethod? = nil, asrMethod: Madhab? = nil) {
        self.locations = locations
        self.baseLocation = baseLocation
        self.prayerEnabled = prayerEnabled
        self.prayerMethod = prayerMethod
        self.asrMethod = asrMethod
    }

    /// Reads a profile's values from a plain dictionary keyed by `keys`. A value of the wrong type, a time
    /// zone this Mac does not know or a method the app does not offer is left out, so a mistake in a profile
    /// never locks a person out of a setting with nothing usable in it.
    init(_ values: [String: Any]) {
        self.init()
        if let entries = values[Self.locationsKey] as? [[String: Any]] {
            let parsed = Self.locations(from: entries)
            locations = parsed.isEmpty ? nil : parsed
        }
        if let base = (values[Self.baseLocationKey] as? String)?.trimmingCharacters(in: .whitespaces), !base.isEmpty {
            baseLocation = base
        }
        prayerEnabled = values[Self.prayerEnabledKey] as? Bool
        prayerMethod = (values[Self.prayerMethodKey] as? String).flatMap(CalculationMethod.init(savedValue:))
        asrMethod = (values[Self.asrMethodKey] as? String).flatMap(Madhab.init(savedValue:))
    }

    var isEmpty: Bool { self == ManagedSettings() }
    var isPrayerEnabledLocked: Bool { prayerEnabled != nil }
    var isPrayerMethodLocked: Bool { prayerMethod != nil }
    var isAsrMethodLocked: Bool { asrMethod != nil }

    // MARK: - The merge

    /// The person's locations and prayer settings with the organisation's put over them.
    ///
    /// - Locations: the profile's come first, in its order, marked `isManaged`; the person's own follow, in
    ///   their order, and stay theirs to change. A location saved as managed at an earlier launch is
    ///   replaced by the profile's list (it keeps its id and base choice if the profile still has it, and
    ///   goes if the profile no longer does). A person's own copy of a managed location (same label and
    ///   zone) gives way to it, passing on its base choice. With no managed locations, the person's list
    ///   comes back exactly as saved, less any location an earlier profile managed.
    /// - Base: `baseLocation`, when it names one of the locations, is the base and is locked. Otherwise the
    ///   base stays the person's choice.
    /// - Prayer: each managed setting replaces the person's.
    func merged(zones userZones: [SavedTimeZone], prayer userPrayer: PrayerSettings)
        -> (zones: [SavedTimeZone], prayer: PrayerSettings) {
        let earlierManaged = userZones.filter(\.isManaged)
        let own = userZones.filter { !$0.isManaged }
        var zones = own   // with no managed locations, the person's list exactly as saved
        if let locations {
            zones = Self.zones(managed: locations, earlier: earlierManaged,
                               own: own.sorted { $0.sortOrder < $1.sortOrder })
        }

        // A managed base is the one base. Otherwise the flags stay as the person left them.
        if let baseID = lockedBase(in: zones)?.id {
            for index in zones.indices { zones[index].isBaseZone = zones[index].id == baseID }
        }

        var prayer = userPrayer
        if let prayerEnabled { prayer.isEnabled = prayerEnabled }
        if let prayerMethod { prayer.method = prayerMethod }
        if let asrMethod { prayer.madhab = asrMethod }
        return (zones, prayer)
    }

    /// The profile's locations first, then the person's own (in order) that are not copies of one.
    private static func zones(managed locations: [SavedTimeZone], earlier earlierManaged: [SavedTimeZone],
                              own: [SavedTimeZone]) -> [SavedTimeZone] {
        var zones: [SavedTimeZone] = []
        for location in locations {
            let earlier = earlierManaged.first { Self.isSamePlace($0, location) }
            let ownCopy = own.first { Self.isSamePlace($0, location) }
            zones.append(SavedTimeZone(
                id: earlier?.id ?? location.id, label: location.label, identifier: location.identifier,
                sortOrder: zones.count, isBaseZone: (earlier?.isBaseZone ?? false) || (ownCopy?.isBaseZone ?? false),
                country: location.country, latitude: location.latitude, longitude: location.longitude,
                isManaged: true))
        }
        for var zone in own where !zones.contains(where: { Self.isSamePlace($0, zone) }) {
            zone.sortOrder = zones.count
            zones.append(zone)
        }
        // One base at most: the first flagged (a managed one before the person's own).
        let baseID = zones.first(where: \.isBaseZone)?.id
        for index in zones.indices { zones[index].isBaseZone = zones[index].id == baseID }
        return zones
    }

    /// The location `baseLocation` names, matched by label first and then by identifier, managed locations
    /// first. Nil when the profile sets no base or names none of `zones`; then the base is the person's choice.
    func lockedBase(in zones: [SavedTimeZone]) -> SavedTimeZone? {
        guard let baseLocation else { return nil }
        let ordered = zones.filter(\.isManaged) + zones.filter { !$0.isManaged }
        return ordered.first { $0.label == baseLocation } ?? ordered.first { $0.identifier == baseLocation }
    }

    /// What to save as the person's own prayer settings: `effective` where the person may choose, and their
    /// earlier saved value where the profile decides. So removing the profile gives back their own choices,
    /// and the organisation's values are never written into the person's settings.
    func personalPrayer(from effective: PrayerSettings, saved: PrayerSettings) -> PrayerSettings {
        var personal = effective
        if isPrayerEnabledLocked { personal.isEnabled = saved.isEnabled }
        if isPrayerMethodLocked { personal.method = saved.method }
        if isAsrMethodLocked { personal.madhab = saved.madhab }
        return personal
    }

    // MARK: - Reading the profile

    private static func isSamePlace(_ a: SavedTimeZone, _ b: SavedTimeZone) -> Bool {
        a.identifier == b.identifier && a.label == b.label
    }

    /// The profile's locations that the app can show, without repeats. An entry needs an identifier this Mac
    /// knows; a missing label is made from the identifier, as for a typed zone. Coordinates count only as a
    /// pair; `PrayerTimesService` still checks that they are on the globe.
    private static func locations(from entries: [[String: Any]]) -> [SavedTimeZone] {
        var result: [SavedTimeZone] = []
        for entry in entries {
            guard let identifier = (entry["identifier"] as? String)?.trimmingCharacters(in: .whitespaces),
                  TimeZone(identifier: identifier) != nil else { continue }
            let given = (entry["label"] as? String)?.trimmingCharacters(in: .whitespaces) ?? ""
            let label = given.isEmpty ? AppState.defaultLabel(for: identifier) : given
            let latitude = (entry["latitude"] as? NSNumber)?.doubleValue
            let longitude = (entry["longitude"] as? NSNumber)?.doubleValue
            let hasPair = latitude != nil && longitude != nil
            let location = SavedTimeZone(label: label, identifier: identifier, sortOrder: result.count,
                                         country: entry["country"] as? String,
                                         latitude: hasPair ? latitude : nil, longitude: hasPair ? longitude : nil,
                                         isManaged: true)
            if !result.contains(where: { isSamePlace($0, location) }) { result.append(location) }
        }
        return result
    }
}
