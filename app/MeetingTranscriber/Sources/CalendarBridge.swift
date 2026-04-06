import Foundation

/// A calendar event from the external sync script
struct CalendarEvent: Codable {
    let id: String
    let title: String
    let start: Date
    let end: Date
    let attendees: [String]
    let teamsLink: String?
    let isRecurring: Bool
    let series: String?

    enum CodingKeys: String, CodingKey {
        case id, title, start, end, attendees
        case teamsLink = "teams_link"
        case isRecurring = "is_recurring"
        case series
    }
}

/// Bridge to the local calendar JSON file written by external sync script
class CalendarBridge {
    // MARK: - Properties

    let filePath: URL

    // MARK: - Initialization

    init(filePath: URL? = nil) {
        self.filePath = filePath ?? AppPaths.dataDir.appendingPathComponent("upcoming.json")
    }

    // MARK: - Public Methods

    /// Load all upcoming events from the JSON file
    func loadUpcomingEvents() throws -> [CalendarEvent] {
        guard FileManager.default.fileExists(atPath: filePath.path) else {
            return []
        }

        let data = try Data(contentsOf: filePath)
        guard !data.isEmpty else {
            return []
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        return try decoder.decode([CalendarEvent].self, from: data)
    }

    /// Get the next event after a given date
    ///
    /// - Parameter date: Reference date (defaults to now)
    /// - Returns: The next upcoming event, or nil if none
    func nextEvent(after date: Date = Date()) -> CalendarEvent? {
        guard let events = try? loadUpcomingEvents() else { return nil }

        return events
            .filter { $0.start > date }
            .min { $0.start < $1.start }
    }

    /// Get the current event at a given date
    ///
    /// - Parameter date: Reference date (defaults to now)
    /// - Returns: The event currently in progress, or nil if none
    func currentEvent(at date: Date = Date()) -> CalendarEvent? {
        guard let events = try? loadUpcomingEvents() else { return nil }

        return events.first { $0.start <= date && $0.end > date }
    }

    /// Get minutes until the next event
    ///
    /// - Parameter date: Reference date (defaults to now)
    /// - Returns: Minutes until next event, or nil if no upcoming events
    func minutesUntilNext(from date: Date = Date()) -> Int? {
        guard let next = nextEvent(after: date) else { return nil }

        return Int(next.start.timeIntervalSince(date) / 60)
    }

    /// Get attendees for events starting within the given time window
    ///
    /// - Parameters:
    ///   - minutes: Time window in minutes (default 30)
    ///   - date: Reference date (defaults to now)
    /// - Returns: Array of attendee names from upcoming events
    func attendeesForUpcoming(within minutes: Int = 30, from date: Date = Date()) -> [String] {
        guard let events = try? loadUpcomingEvents() else { return [] }

        let cutoff = date.addingTimeInterval(TimeInterval(minutes * 60))

        return events
            .filter { $0.start > date && $0.start <= cutoff }
            .flatMap(\.attendees)
    }
}
