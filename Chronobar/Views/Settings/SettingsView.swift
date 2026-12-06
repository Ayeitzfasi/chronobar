import SwiftUI

/// The settings window. Locations are managed in the Chronobar window; here are Launch at Login and the
/// prayer times layer. The prayer settings are AppState's, so the window and the panel follow each change
/// at once, and each change is saved. A setting the organisation's profile sets shows a lock and is disabled.
struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var viewModel = SettingsViewModel()

    /// The window's size; `AppState.openSettings` opens it at `size(for:)`.
    static let size = NSSize(width: 440, height: 284)

    /// A little taller when the profile locks a prayer setting, for the line that says what the lock means.
    static func size(for managed: ManagedSettings) -> NSSize {
        hasPrayerLock(managed) ? NSSize(width: size.width, height: size.height + 20) : size
    }

    private static func hasPrayerLock(_ managed: ManagedSettings) -> Bool {
        managed.isPrayerEnabledLocked || managed.isPrayerMethodLocked || managed.isAsrMethodLocked
    }

    var body: some View {
        let managed = appState.managed
        let isOn = appState.prayerSettings.isEnabled
        let size = Self.size(for: managed)
        Form {
            Section {
                Toggle(
                    "Launch at Login",
                    isOn: Binding(
                        get: { viewModel.launchAtLogin },
                        set: { viewModel.toggleLaunchAtLogin($0) }
                    )
                )
                .accessibilityLabel("Launch at Login")
            }

            Section {
                Toggle(isOn: $appState.prayerSettings.isEnabled) {
                    title("Show prayer times", locked: managed.isPrayerEnabledLocked)
                }
                .disabled(managed.isPrayerEnabledLocked)
                .accessibilityLabel(spoken("Show prayer times", locked: managed.isPrayerEnabledLocked))

                Picker(selection: $appState.prayerSettings.method) {
                    Text(PrayerMethodChoice.automatic.displayName).tag(PrayerMethodChoice.automatic)
                    Divider()
                    ForEach(PrayerSettings.methods, id: \.self) { method in
                        Text(method.displayName).tag(PrayerMethodChoice.fixed(method))
                    }
                } label: {
                    title("Calculation method", locked: managed.isPrayerMethodLocked)
                }
                .disabled(!isOn || managed.isPrayerMethodLocked)
                .accessibilityLabel(spoken("Prayer calculation method", locked: managed.isPrayerMethodLocked))
                .help("Automatic: each place uses its country\u{2019}s usual method. Any other choice applies to every place.")

                Picker(selection: $appState.prayerSettings.madhab) {
                    ForEach(PrayerSettings.asrMethods, id: \.self) { madhab in
                        Text(madhab.displayName).tag(madhab)
                    }
                } label: {
                    title("Asr", locked: managed.isAsrMethodLocked)
                }
                .pickerStyle(.segmented)
                .disabled(!isOn || managed.isAsrMethodLocked)
                .accessibilityLabel(spoken("Asr method", locked: managed.isAsrMethodLocked))
                .help("Standard: Shafi, Maliki and Hanbali. Hanafi: Asr starts later.")
            } header: {
                Text("Prayer times")
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Worked out on this Mac with the Adhan library, with no network. Places far north or south use Adhan\u{2019}s recommended rule for high latitudes.")
                    if Self.hasPrayerLock(managed) {
                        Label("A lock marks a setting your organisation sets.", systemImage: "lock.fill")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .formStyle(.grouped)
        .frame(width: size.width, height: size.height)
    }

    /// A setting's name, with the lock after it when the organisation sets it.
    private func title(_ text: String, locked: Bool) -> some View {
        HStack(spacing: 4) {
            Text(text)
            if locked { ManagedLock() }
        }
    }

    private func spoken(_ text: String, locked: Bool) -> String {
        locked ? "\(text), \(ManagedLock.text.lowercased())" : text
    }
}
