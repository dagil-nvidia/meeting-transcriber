import SwiftUI

/// Main content view with NavigationSplitView layout.
/// The sidebar provides navigation between app sections.
struct ContentView: View {
    @State private var selectedItem: SidebarItem? = .live
    let appState: AppState

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selectedItem)
        } detail: {
            detailView
                .frame(minWidth: DesignSystem.Layout.minDetailWidth)
                .animation(DesignSystem.Animation.standard, value: selectedItem)
        }
    }

    @ViewBuilder
    private var detailView: some View {
        switch selectedItem {
        case .live:
            placeholderView("Live Recording", icon: "waveform",
                            description: "Monitor and control live transcription")
        case .history:
            MeetingHistoryView(outputDir: appState.settings.effectiveOutputDir)
                .transition(.opacity)
        case .analytics:
            AnalyticsDashboardView(analytics: nil)
                .transition(.opacity)
        case .calendar:
            CalendarView(bridge: CalendarBridge(filePath: AppPaths.dataDir.appendingPathComponent("upcoming.json")))
                .transition(.opacity)
        case .settings:
            settingsDetailView
                .transition(.opacity)
        case nil:
            placeholderView("Welcome", icon: "sidebar.left",
                            description: "Select an item from the sidebar")
        }
    }

    private var settingsDetailView: some View {
        let qwen3: (any TranscribingEngine)? = {
            if #available(macOS 15, *) { return appState.qwen3Engine as any TranscribingEngine }
            return nil
        }()
        return SettingsView(
            settings: appState.settings,
            whisperKitEngine: appState.whisperKit,
            parakeetEngine: appState.parakeetEngine,
            qwen3Engine: qwen3,
            updateChecker: appState.updateChecker
        )
    }

    /// Placeholder view for sections not yet implemented.
    private func placeholderView(_ title: String, icon: String, description: String) -> some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            Image(systemName: icon)
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text(title)
                .font(.title)
                .fontWeight(.semibold)

            Text(description)
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#if DEBUG
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView(appState: AppState(notifier: NotificationManager.shared))
            .frame(width: 800, height: 600)
    }
}
#endif
