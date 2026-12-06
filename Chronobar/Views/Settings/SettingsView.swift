import SwiftUI

/// The settings window. Locations are managed in the Chronobar window; here are Launch at Login and the
/// prayer times layer. The prayer settings are AppState's, so the window and the panel follow each change
/// at once, and each change is saved.
struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var viewModel = SettingsViewModel()

    /// The window's size; `AppState.openSettings` opens it at this size.
    static let size = NSSize(width: 440, height: 284)

    var body: some View {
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
                Toggle("Show prayer times", isOn: $appState.prayerSettings.isEnabled)
                    .accessibilityLabel("Show prayer times")

                Picker("Calculation method", selection: $appState.prayerSettings.method) {
                    ForEach(PrayerSettings.methods, id: \.self) { method in
                        Text(method.displayName).tag(method)
                    }
                }
                .disabled(!appState.prayerSettings.isEnabled)
                .accessibilityLabel("Prayer calculation method")

                Picker("Asr", selection: $appState.prayerSettings.madhab) {
                    ForEach(PrayerSettings.asrMethods, id: \.self) { madhab in
                        Text(madhab.displayName).tag(madhab)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(!appState.prayerSettings.isEnabled)
                .accessibilityLabel("Asr method")
                .help("Standard: Shafi, Maliki and Hanbali. Hanafi: Asr starts later.")
            } header: {
                Text("Prayer times")
            } footer: {
                Text("Worked out on this Mac with the Adhan library, with no network. Places far north or south use Adhan\u{2019}s recommended rule for high latitudes.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .formStyle(.grouped)
        .frame(width: Self.size.width, height: Self.size.height)
    }
}
