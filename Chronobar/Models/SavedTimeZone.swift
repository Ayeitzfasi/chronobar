import Foundation

struct SavedTimeZone: Identifiable, Codable, Equatable {
    let id: UUID
    var label: String
    var identifier: String  // IANA timezone identifier, e.g. "Asia/Dubai"
    var sortOrder: Int
    var isBaseZone: Bool
    /// The city's country and position, when the location was added from the city list. Zones saved by
    /// 1.0, and a bare IANA zone name, have none. Optional, so a 1.0 save decodes unchanged and,
    /// saved again, is written without these keys (the prayer times layer reads the coordinates).
    var country: String?
    var latitude: Double?
    var longitude: Double?
    /// The three flags the organisation's profile needs, each saved only when true, so a person's own
    /// locations (and a 1.0 save) keep their keys.
    private var managedFlag: Bool?
    private var replacesOwnFlag: Bool?
    private var personalBaseFlag: Bool?

    /// Set by the organisation's configuration profile (`ManagedSettings`): shown with a lock, and it cannot
    /// be renamed, moved or removed. It is saved with the flag only so its id and base choice survive a
    /// restart; at each launch the profile's list replaces every saved location that has the flag.
    var isManaged: Bool {
        get { managedFlag == true }
        set { managedFlag = newValue ? true : nil }
    }

    /// A managed location that took the place of the person's own copy of it. If the profile stops listing
    /// it, it goes back to being theirs instead of going.
    var replacesOwnLocation: Bool {
        get { replacesOwnFlag == true }
        set { replacesOwnFlag = newValue ? true : nil }
    }

    /// The person's own base choice, kept while the profile's `BaseLocation` overrides it, so it comes back
    /// when the profile stops setting the base.
    var isPersonalBase: Bool {
        get { personalBaseFlag == true }
        set { personalBaseFlag = newValue ? true : nil }
    }

    /// The same place: the same time zone and the same name (Mumbai and Hyderabad share a zone but are two places).
    func isSamePlace(as other: SavedTimeZone) -> Bool {
        isSamePlace(identifier: other.identifier, label: other.label)
    }

    /// The same check against a place not yet saved, by its zone and name.
    func isSamePlace(identifier: String, label: String) -> Bool {
        self.identifier == identifier && self.label == label
    }

    /// The pair when both are on the globe (latitude -90...90, longitude -180...180), else nil. NaN and
    /// ±infinity are in neither range, so they are refused too. The one check for coordinates that did not
    /// come from the city list: a managed profile's (`ManagedSettings`) and a saved one's before it reaches
    /// Adhan (`PrayerTimesService`), which can crash on one far out of range.
    static func onGlobe(latitude: Double?, longitude: Double?) -> (latitude: Double, longitude: Double)? {
        guard let latitude, let longitude,
              (-90...90).contains(latitude), (-180...180).contains(longitude) else { return nil }
        return (latitude, longitude)
    }

    /// The name a bare IANA zone is given when no label is: "America/New_York" becomes "New York".
    static func defaultLabel(for identifier: String) -> String {
        identifier.components(separatedBy: "/").last?.replacingOccurrences(of: "_", with: " ") ?? identifier
    }

    private enum CodingKeys: String, CodingKey {
        case id, label, identifier, sortOrder, isBaseZone, country, latitude, longitude
        case managedFlag = "isManaged"
        case replacesOwnFlag = "replacesOwnLocation"
        case personalBaseFlag = "isPersonalBase"
    }

    init(id: UUID = UUID(), label: String, identifier: String, sortOrder: Int, isBaseZone: Bool = false,
         country: String? = nil, latitude: Double? = nil, longitude: Double? = nil, isManaged: Bool = false) {
        self.id = id
        self.label = label
        self.identifier = identifier
        self.sortOrder = sortOrder
        self.isBaseZone = isBaseZone
        self.country = country
        self.latitude = latitude
        self.longitude = longitude
        self.managedFlag = isManaged ? true : nil
    }

    static let defaults: [SavedTimeZone] = [
        SavedTimeZone(label: "Dubai", identifier: "Asia/Dubai", sortOrder: 0, isBaseZone: true),
        SavedTimeZone(label: "Hyderabad", identifier: "Asia/Kolkata", sortOrder: 1),
        SavedTimeZone(label: "London", identifier: "Europe/London", sortOrder: 2),
        SavedTimeZone(label: "Toronto", identifier: "America/Toronto", sortOrder: 3)
    ]
}
