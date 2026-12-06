import SwiftUI

struct MenuBarContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        // The times move on at each whole minute, and only while this view is on screen: a
        // TimelineView stops updating when its view is hidden, so a closed panel costs nothing.
        TimelineView(MinuteTimelineSchedule(isLive: appState.isUsingNow)) { _ in
            panel
        }
        .frame(width: 300)
        .onAppear {
            // Prevent DatePicker or any field from auto-focusing when panel opens
            DispatchQueue.main.async {
                NSApp.keyWindow?.makeFirstResponder(nil)
            }
        }
    }

    private var panel: some View {
        VStack(spacing: 0) {
            HeaderView()

            Divider()

            if appState.savedZones.isEmpty {
                EmptyStateView()
            } else {
                let results = appState.conversionResults
                ForEach(Array(results.enumerated()), id: \.element.id) { index, result in
                    TimeZoneRowView(result: result)
                    if index < results.count - 1 {
                        Divider()
                            .padding(.horizontal, 14)
                    }
                }
            }

            Divider()

            TimeScrubbingView()

            Divider()

            QuickActionsView()
        }
    }
}
