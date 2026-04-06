import Foundation

/// Metadata about a meeting for protocol generation
public struct MeetingMetadata {
    public let title: String
    public let date: Date
    public let series: String?
    public let attendees: [String]
    public let durationMinutes: Int
    public let speakerCount: Int
    public let meetingId: String
    public let source: String

    public init(
        title: String,
        date: Date,
        series: String?,
        attendees: [String],
        durationMinutes: Int,
        speakerCount: Int,
        meetingId: String,
        source: String
    ) {
        self.title = title
        self.date = date
        self.series = series
        self.attendees = attendees
        self.durationMinutes = durationMinutes
        self.speakerCount = speakerCount
        self.meetingId = meetingId
        self.source = source
    }
}

/// JSON sidecar data for machine-readable meeting output
public struct MeetingSidecar: Codable {
    public let meetingId: String
    public let title: String
    public let series: String?
    public let date: String // YYYY-MM-DD
    public let durationSeconds: Int
    public let attendees: [String]
    public let speakers: [String: SpeakerInfo]
    public let decisions: [Decision]
    public let actionItems: [ActionItem]
    public let topics: [Topic]
    public let source: String
    public let model: String?
    public let transcriptPath: String?

    public struct SpeakerInfo: Codable, Equatable {
        public let name: String
        public let speakingTime: Double
        public let turnCount: Int

        public init(name: String, speakingTime: Double, turnCount: Int) {
            self.name = name
            self.speakingTime = speakingTime
            self.turnCount = turnCount
        }
    }

    public struct Decision: Codable, Equatable {
        public let text: String
        public let owner: String?
        public let date: String?

        public init(text: String, owner: String?, date: String?) {
            self.text = text
            self.owner = owner
            self.date = date
        }
    }

    public struct ActionItem: Codable, Equatable {
        public let text: String
        public let owner: String?
        public let due: String?
        public let priority: String?

        public init(text: String, owner: String?, due: String?, priority: String?) {
            self.text = text
            self.owner = owner
            self.due = due
            self.priority = priority
        }
    }

    public struct Topic: Codable, Equatable {
        public let name: String
        public let raisedBy: String?
        public let summary: String?

        public init(name: String, raisedBy: String?, summary: String?) {
            self.name = name
            self.raisedBy = raisedBy
            self.summary = summary
        }
    }

    public init(
        meetingId: String,
        title: String,
        series: String?,
        date: String,
        durationSeconds: Int,
        attendees: [String],
        speakers: [String: SpeakerInfo],
        decisions: [Decision],
        actionItems: [ActionItem],
        topics: [Topic],
        source: String,
        model: String?,
        transcriptPath: String?
    ) {
        self.meetingId = meetingId
        self.title = title
        self.series = series
        self.date = date
        self.durationSeconds = durationSeconds
        self.attendees = attendees
        self.speakers = speakers
        self.decisions = decisions
        self.actionItems = actionItems
        self.topics = topics
        self.source = source
        self.model = model
        self.transcriptPath = transcriptPath
    }
}

/// Protocol output formatting utilities
public enum ProtocolOutput {

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter
    }()

    /// Generate YAML frontmatter block from meeting metadata
    public static func yamlFrontmatter(from metadata: MeetingMetadata) -> String {
        var lines: [String] = ["---"]

        lines.append("title: \"\(metadata.title)\"")
        lines.append("date: \(dateFormatter.string(from: metadata.date))")

        if let series = metadata.series {
            lines.append("series: \"[[\(series)]]\"")
        }

        if metadata.attendees.isEmpty {
            lines.append("attendees: []")
        } else {
            lines.append("attendees:")
            for attendee in metadata.attendees {
                lines.append("  - \"[[\(attendee)]]\"")
            }
        }

        lines.append("duration_minutes: \(metadata.durationMinutes)")
        lines.append("speaker_count: \(metadata.speakerCount)")
        lines.append("meeting_id: \"\(metadata.meetingId)\"")
        lines.append("source: \"\(metadata.source)\"")
        lines.append("---")

        return lines.joined(separator: "\n") + "\n"
    }

    /// Prepend YAML frontmatter to a protocol markdown document
    public static func prependFrontmatter(to protocolContent: String, metadata: MeetingMetadata) -> String {
        let frontmatter = yamlFrontmatter(from: metadata)
        return frontmatter + "\n" + protocolContent
    }

    /// Encode meeting sidecar to JSON data
    public static func jsonSidecar(from sidecar: MeetingSidecar) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(sidecar)
    }

    /// Format a time interval as HH:MM:SS
    private static func formatTimestamp(_ interval: TimeInterval) -> String {
        let totalSeconds = Int(interval)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }

    /// Generate a collapsible HTML block containing the raw transcript
    public static func collapsibleTranscript(
        segments: [(speaker: String, start: TimeInterval, end: TimeInterval, text: String)]
    ) -> String {
        var lines: [String] = []
        lines.append("<details>")
        lines.append("<summary>Full transcript</summary>")
        lines.append("")

        for segment in segments {
            let startTime = formatTimestamp(segment.start)
            let endTime = formatTimestamp(segment.end)
            lines.append("[\(segment.speaker)] \(startTime) - \(endTime)")
            lines.append(segment.text)
            lines.append("")
        }

        lines.append("</details>")

        return lines.joined(separator: "\n") + "\n"
    }

    /// Append a collapsible transcript block to the end of a protocol
    public static func appendCollapsibleTranscript(
        to protocolContent: String,
        segments: [(speaker: String, start: TimeInterval, end: TimeInterval, text: String)]
    ) -> String {
        let transcript = collapsibleTranscript(segments: segments)
        return protocolContent + "\n\n---\n\n" + transcript
    }
}
