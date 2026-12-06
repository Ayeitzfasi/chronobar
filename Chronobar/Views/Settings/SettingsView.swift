import SwiftUI

/// The settings window. Locations are managed in the Chronobar window; what is left here is Launch at Login.
struct SettingsView: View {
    @StateObject private var viewModel = SettingsViewModel()

    var body: some View {
        HStack {
            Toggle(
                "Launch at Login",
                isOn: Binding(
                    get: { viewModel.launchAtLogin },
                    set: { viewModel.toggleLaunchAtLogin($0) }
                )
            )
            .accessibilityLabel("Launch at Login")
            Spacer()
        }
        .padding(20)
        .frame(width: 360, height: 110, alignment: .center)
    }
}
