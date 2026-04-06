import Foundation

/// Navigation items for the main sidebar.
/// Each case represents a top-level section of the app.
enum SidebarItem: String, CaseIterable, Identifiable {
    case live
    case history
    case analytics
    case calendar
    case settings

    var id: String { rawValue }

    /// Human-readable label for the sidebar item
    var label: String {
        switch self {
        case .live: "Live"
        case .history: "History"
        case .analytics: "Analytics"
        case .calendar: "Calendar"
        case .settings: "Settings"
        }
    }

    /// SF Symbol name for the sidebar item icon
    var icon: String {
        switch self {
        case .live: "waveform"
        case .history: "clock"
        case .analytics: "chart.bar"
        case .calendar: "calendar"
        case .settings: "gear"
        }
    }
}
