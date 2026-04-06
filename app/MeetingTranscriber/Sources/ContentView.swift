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
        }
    }

    @ViewBuilder
    private var detailView: some View {
        switch selectedItem {
        case .live:
            placeholderView("Live Recording", icon: "waveform",
                            description: "Monitor and control live transcription")
        case .history:
            placeholderView("Recording History", icon: "clock",
                            description: "Browse past transcriptions")
        case .analytics:
            placeholderView("Analytics", icon: "chart.bar",
                            description: "View transcription insights and statistics")
        case .calendar:
            placeholderView("Calendar", icon: "calendar",
                            description: "Schedule and manage recording sessions")
        case .settings:
            placeholderView("Settings", icon: "gear",
                            description: "Configure app preferences")
        case nil:
            placeholderView("Welcome", icon: "sidebar.left",
                            description: "Select an item from the sidebar")
        }
    }

    /// Placeholder view for sections not yet implemented.
    /// These will be replaced by Agent C's implementations.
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

            Text("Placeholder — implemented by Agent C")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .padding(.top, DesignSystem.Spacing.md)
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
