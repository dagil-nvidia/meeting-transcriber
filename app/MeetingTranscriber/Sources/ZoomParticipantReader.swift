import Foundation

/// Reads participant list from Zoom/Webex applications via accessibility APIs
///
/// This requires research into:
/// - macOS Accessibility API for reading window contents
/// - Zoom's AX tree structure for participant list
/// - Webex's AX tree structure for participant list
/// - Handling permission requests for Accessibility
struct ZoomParticipantReader {
    /// Read participant names from Zoom's participant panel
    func readZoomParticipants() -> [String] {
        fatalError("Not implemented: requires AX tree research for Zoom/Webex")
    }

    /// Read participant names from Webex's participant panel
    func readWebexParticipants() -> [String] {
        fatalError("Not implemented: requires AX tree research for Zoom/Webex")
    }

    /// Detect which meeting app is currently active
    func detectActiveMeetingApp() -> MeetingApp? {
        fatalError("Not implemented: requires AX tree research for Zoom/Webex")
    }

    enum MeetingApp {
        case zoom
        case webex
        case teams
        case none
    }
}
