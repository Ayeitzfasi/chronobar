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

    init(id: UUID = UUID(), label: String, identifier: String, sortOrder: Int, isBaseZone: Bool = false,
         country: String? = nil, latitude: Double? = nil, longitude: Double? = nil) {
        self.id = id
        self.label = label
        self.identifier = identifier
        self.sortOrder = sortOrder
        self.isBaseZone = isBaseZone
        self.country = country
        self.latitude = latitude
        self.longitude = longitude
    }

    static let defaults: [SavedTimeZone] = [
        SavedTimeZone(label: "Dubai", identifier: "Asia/Dubai", sortOrder: 0, isBaseZone: true),
        SavedTimeZone(label: "Hyderabad", identifier: "Asia/Kolkata", sortOrder: 1),
        SavedTimeZone(label: "London", identifier: "Europe/London", sortOrder: 2),
        SavedTimeZone(label: "Toronto", identifier: "America/Toronto", sortOrder: 3)
    ]
}
