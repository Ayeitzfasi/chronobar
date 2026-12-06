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
    /// The base location: one of the managed locations, by its label or failing that its identifier.
    static let baseLocationKey = "BaseLocation"
    /// Whether the prayer times layer shows (a Bool).
    static let prayerEnabledKey = "PrayerLayerEnabled"
    /// The calculation method: "automatic" (each location's country decides), or one method for every
    /// location by Adhan's case name: "muslimWorldLeague", "ummAlQura", "egyptian", ...
    static let prayerMethodKey = "PrayerMethod"
    /// The Asr method: "standard" or "hanafi".
    static let asrMethodKey = "AsrMethod"

    static let keys = [locationsKey, baseLocationKey, prayerEnabledKey, prayerMethodKey, asrMethodKey]

    /// The organisation's locations, in the profile's order, each marked `isManaged`.
    var locations: [SavedTimeZone]?
    var baseLocation: String?
    var prayerEnabled: Bool?
    var prayerMethod: PrayerMethodChoice?
    var asrMethod: Madhab?

    var isEmpty: Bool { self == ManagedSettings() }
    var isPrayerEnabledLocked: Bool { prayerEnabled != nil }
    var isPrayerMethodLocked: Bool { prayerMethod != nil }
    var isAsrMethodLocked: Bool { asrMethod != nil }

    // MARK: - The merge

    /// The person's locations and prayer settings with the organisation's put over them.
    ///
    /// - Locations: the profile's come first, in its order, marked `isManaged`; the person's own follow, in
    ///   their order, and stay theirs to change. A location saved as managed at an earlier launch is
    ///   replaced by the profile's list: it keeps its id and base choice if the profile still has it, and
    ///   goes if the profile no longer does, unless it took the place of the person's own copy (same label
    ///   and zone), which then becomes theirs again. With no managed locations now or before, the person's
    ///   list comes back exactly as saved.
    /// - Base: `baseLocation`, when it names one of the managed locations, is the base and is locked; the
    ///   person's own choice is kept (`isPersonalBase`) and comes back when the profile stops setting it.
    ///   Otherwise the base is the person's choice, or, when none is marked, the location they had first.
    /// - Prayer: each managed setting replaces the person's.
    func merged(zones userZones: [SavedTimeZone], prayer userPrayer: PrayerSettings)
        -> (zones: [SavedTimeZone], prayer: PrayerSettings) {
        var prayer = userPrayer
        if let prayerEnabled { prayer.isEnabled = prayerEnabled }
        if let prayerMethod { prayer.method = prayerMethod }
        if let asrMethod { prayer.madhab = asrMethod }

        // No profile locations now or at an earlier launch: the person's list exactly as saved.
        guard locations != nil || userZones.contains(where: { $0.isManaged || $0.isPersonalBase }) else {
            return (userZones, prayer)
        }
        let managed = locations ?? []
        let earlierManaged = userZones.filter(\.isManaged)
        // Managed locations the profile dropped that had taken the place of the person's own copy.
        let givenBack = earlierManaged
            .filter { earlier in earlier.replacesOwnLocation && !managed.contains { $0.isSamePlace(as: earlier) } }
            .map { earlier -> SavedTimeZone in
                var zone = earlier
                zone.isManaged = false
                zone.replacesOwnLocation = false
                return zone
            }
        let own = (userZones.filter { !$0.isManaged } + givenBack).sorted { $0.sortOrder < $1.sortOrder }
        var zones = Self.zones(managed: managed, earlier: earlierManaged, own: own)

        // One base. The person's: the one they chose (kept aside while a lock overrides it), else the first
        // marked, else the location that was first in their list (the base when none is marked).
        let firstSaved = userZones.min { $0.sortOrder < $1.sortOrder }?.id
        let personalID = zones.first(where: \.isPersonalBase)?.id
            ?? zones.first(where: \.isBaseZone)?.id
            ?? zones.first { $0.id == firstSaved }?.id
            ?? zones.first?.id
        let lockedID = lockedBase(in: zones)?.id
        for index in zones.indices {
            let id = zones[index].id
            zones[index].isBaseZone = id == (lockedID ?? personalID)
            zones[index].isPersonalBase = lockedID != nil && id == personalID && personalID != lockedID
        }
        return (zones, prayer)
    }

    /// The profile's locations first, then the person's own (in order) that are not copies of one. A managed
    /// location takes over the id, base flags and `replacesOwnLocation` of its earlier saved self, and the
    /// base flags of the person's own copy, which it replaces.
    private static func zones(managed locations: [SavedTimeZone], earlier earlierManaged: [SavedTimeZone],
                              own: [SavedTimeZone]) -> [SavedTimeZone] {
        var zones: [SavedTimeZone] = []
        for location in locations {
            let earlier = earlierManaged.first { $0.isSamePlace(as: location) }
            let ownCopy = own.first { $0.isSamePlace(as: location) }
            var zone = SavedTimeZone(
                id: earlier?.id ?? ownCopy?.id ?? location.id, label: location.label,
                identifier: location.identifier, sortOrder: zones.count,
                isBaseZone: (earlier?.isBaseZone ?? false) || (ownCopy?.isBaseZone ?? false),
                country: location.country, latitude: location.latitude, longitude: location.longitude,
                isManaged: true)
            zone.isPersonalBase = (earlier?.isPersonalBase ?? false) || (ownCopy?.isPersonalBase ?? false)
            zone.replacesOwnLocation = (earlier?.replacesOwnLocation ?? false) || ownCopy != nil
            zones.append(zone)
        }
        for var zone in own where !zones.contains(where: { $0.isSamePlace(as: zone) }) {
            zone.sortOrder = zones.count
            zones.append(zone)
        }
        return zones
    }

    /// The managed location `baseLocation` names, by label first and then by identifier. Nil when the profile
    /// sets no base or names none of its locations; then the base is the person's choice. The person's own
    /// locations never match, so renaming or adding one cannot move or lift the lock.
    func lockedBase(in zones: [SavedTimeZone]) -> SavedTimeZone? {
        guard let baseLocation else { return nil }
        let managed = zones.filter(\.isManaged)
        return managed.first { $0.label == baseLocation } ?? managed.first { $0.identifier == baseLocation }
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
}

// MARK: - Reading the profile

extension ManagedSettings {
    /// Reads a profile's values from a plain dictionary keyed by `keys`. A value of the wrong type, a time
    /// zone this Mac does not know or a method the app does not offer is left out, so a mistake in a profile
    /// never locks a person out of a setting with nothing usable in it.
    init(_ values: [String: Any]) {
        self.init()
        if let entries = values[Self.locationsKey] as? [Any] {
            let parsed = Self.locations(from: entries.compactMap { $0 as? [String: Any] })
            locations = parsed.isEmpty ? nil : parsed
        }
        if let base = (values[Self.baseLocationKey] as? String)?.trimmingCharacters(in: .whitespaces), !base.isEmpty {
            baseLocation = base
        }
        prayerEnabled = values[Self.prayerEnabledKey] as? Bool
        prayerMethod = (values[Self.prayerMethodKey] as? String).flatMap(PrayerMethodChoice.init(savedValue:))
        asrMethod = (values[Self.asrMethodKey] as? String).flatMap(Madhab.init(savedValue:))
    }

    /// The profile's locations that the app can show, without repeats. An entry needs an identifier this Mac
    /// knows; a missing label is made from the identifier, as for a typed zone. Coordinates count only as a
    /// pair of numbers on the globe (`SavedTimeZone.onGlobe`). Anything else, such as a `<real>nan</real>`
    /// or a latitude of 500, leaves the location with none, so it falls back to the city list; a non-finite
    /// number would also make every later save of the zone list fail.
    private static func locations(from entries: [[String: Any]]) -> [SavedTimeZone] {
        var result: [SavedTimeZone] = []
        for entry in entries {
            guard let identifier = (entry["identifier"] as? String)?.trimmingCharacters(in: .whitespaces),
                  TimeZone(identifier: identifier) != nil else { continue }
            let given = (entry["label"] as? String)?.trimmingCharacters(in: .whitespaces) ?? ""
            let label = given.isEmpty ? SavedTimeZone.defaultLabel(for: identifier) : given
            let position = SavedTimeZone.onGlobe(latitude: number(entry["latitude"]),
                                                 longitude: number(entry["longitude"]))
            let location = SavedTimeZone(label: label, identifier: identifier, sortOrder: result.count,
                                         country: entry["country"] as? String,
                                         latitude: position?.latitude, longitude: position?.longitude,
                                         isManaged: true)
            if !result.contains(where: { $0.isSamePlace(as: location) }) { result.append(location) }
        }
        return result
    }

    /// A plist `<real>` or `<integer>`. A `<true/>` or `<false/>` also arrives as an NSNumber, and is refused,
    /// so a boolean typed by mistake never becomes a coordinate of 1 or 0.
    private static func number(_ value: Any?) -> Double? {
        guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() else { return nil }
        return number.doubleValue
    }
}
