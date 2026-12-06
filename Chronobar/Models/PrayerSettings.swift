import Foundation

/// The prayer times layer's settings: whether it shows, how the times are worked out and how Asr is reckoned.
/// The method and the Asr choice are Adhan's own types (`CalculationMethod`, `Madhab`), so nothing here
/// restates the library. `PersistenceService` saves each as a plain value under its own key.
/// The high-latitude rule is not a setting: each place uses Adhan's recommended rule for its latitude.
struct PrayerSettings: Equatable {
    /// "Show prayer times". Off until the person turns it on.
    var isEnabled = false
    var method: CalculationMethod = .muslimWorldLeague
    /// `.shafi` is shown as "Standard" (Shafi, Maliki and Hanbali reckon Asr the same way).
    var madhab: Madhab = .shafi

    /// The methods offered, in the order the picker lists them. Adhan's `.other` (angles of 0, for a custom
    /// method) is left out: it gives no usable times on its own.
    static let methods: [CalculationMethod] = [
        .muslimWorldLeague, .ummAlQura, .egyptian, .karachi, .northAmerica, .dubai,
        .qatar, .kuwait, .singapore, .turkey, .tehran, .moonsightingCommittee,
    ]

    /// The Asr choices, in the order the picker lists them.
    static let asrMethods: [Madhab] = [.shafi, .hanafi]
}

extension CalculationMethod {
    /// The name the settings show.
    var displayName: String {
        switch self {
        case .muslimWorldLeague: return "Muslim World League"
        case .egyptian: return "Egyptian"
        case .karachi: return "Karachi"
        case .ummAlQura: return "Umm al-Qura"
        case .dubai: return "Dubai"
        case .moonsightingCommittee: return "Moonsighting Committee"
        case .northAmerica: return "North America (ISNA)"
        case .kuwait: return "Kuwait"
        case .qatar: return "Qatar"
        case .singapore: return "Singapore"
        case .tehran: return "Tehran"
        case .turkey: return "Turkey"
        case .other: return "Custom"
        }
    }

    /// A saved or managed method name, such as "muslimWorldLeague" (Adhan's own case name). Nil for a
    /// name the app does not offer, so `.other` or a typo never reaches the settings.
    init?(savedValue: String) {
        guard let method = CalculationMethod(rawValue: savedValue), PrayerSettings.methods.contains(method) else { return nil }
        self = method
    }
}

extension Madhab {
    /// The name the settings show: "Standard" or "Hanafi".
    var displayName: String {
        switch self {
        case .shafi: return "Standard"
        case .hanafi: return "Hanafi"
        }
    }

    /// How the choice is saved: "standard" or "hanafi". Words, not Adhan's 1 and 2, so a saved value
    /// (or, later, an administrator's profile) reads plainly.
    var savedValue: String {
        switch self {
        case .shafi: return "standard"
        case .hanafi: return "hanafi"
        }
    }

    init?(savedValue: String) {
        guard let match = Madhab.allCases.first(where: { $0.savedValue == savedValue }) else { return nil }
        self = match
    }
}
