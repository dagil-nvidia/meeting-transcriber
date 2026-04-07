import SwiftUI

// MARK: - Data Model

struct MeetingHistoryItem: Identifiable, Equatable {
    let id: UUID
    let title: String
    let date: Date?
    let duration: TimeInterval?
    let speakerCount: Int
    let protocolPath: URL
    let hasTranscript: Bool

    init(
        id: UUID = UUID(),
        title: String,
        date: Date? = nil,
        duration: TimeInterval? = nil,
        speakerCount: Int = 0,
        protocolPath: URL,
        hasTranscript: Bool = false
    ) {
        self.id = id
        self.title = title
        self.date = date
        self.duration = duration
        self.speakerCount = speakerCount
        self.protocolPath = protocolPath
        self.hasTranscript = hasTranscript
    }
}

// MARK: - Metadata

struct HistoryItemMetadata {
    let title: String
    let date: Date?
    let attendees: [String]
    let duration: TimeInterval?
}

// MARK: - Loader

enum MeetingHistoryLoader {

    /// Scan a directory for protocol .md files and extract metadata from YAML frontmatter.
    /// Returns items sorted by date descending (newest first).
    static func loadItems(from directory: URL) -> [MeetingHistoryItem] {
        let fileManager = FileManager.default

        guard let contents = try? fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        let mdFiles = contents.filter { $0.pathExtension.lowercased() == "md" }

        var items: [MeetingHistoryItem] = []

        for fileURL in mdFiles {
            guard let content = try? String(contentsOf: fileURL, encoding: .utf8) else {
                continue
            }

            let metadata = parseMetadata(from: content)
            let filename = fileURL.deletingPathExtension().lastPathComponent

            // Check for associated transcript file
            let transcriptPath = fileURL.deletingPathExtension().appendingPathExtension("txt")
            let hasTranscript = fileManager.fileExists(atPath: transcriptPath.path)

            let item = MeetingHistoryItem(
                title: metadata?.title ?? filename,
                date: metadata?.date,
                duration: metadata?.duration,
                speakerCount: metadata?.attendees.count ?? 0,
                protocolPath: fileURL,
                hasTranscript: hasTranscript
            )

            items.append(item)
        }

        // Sort by date descending (newest first), nil dates at end
        return items.sorted { lhs, rhs in
            switch (lhs.date, rhs.date) {
            case let (l?, r?):
                return l > r
            case (nil, _):
                return false
            case (_, nil):
                return true
            }
        }
    }

    /// Parse YAML frontmatter from a protocol file.
    /// Returns nil if no valid frontmatter is found.
    static func parseMetadata(from content: String) -> HistoryItemMetadata? {
        guard content.hasPrefix("---") else { return nil }

        let lines = content.components(separatedBy: .newlines)

        // Find closing delimiter
        var endIndex: Int?
        for (index, line) in lines.enumerated() where index > 0 {
            if line == "---" {
                endIndex = index
                break
            }
        }

        guard let end = endIndex else { return nil }

        let frontmatterLines = Array(lines[1 ..< end])

        var title: String?
        var date: Date?
        var attendees: [String] = []
        var duration: TimeInterval?
        var inAttendeesList = false

        let simpleDateFormatter = DateFormatter()
        simpleDateFormatter.dateFormat = "yyyy-MM-dd"

        for line in frontmatterLines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if inAttendeesList {
                if trimmed.hasPrefix("- ") {
                    let value = String(trimmed.dropFirst(2))
                        .trimmingCharacters(in: .whitespaces)
                        .trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
                    attendees.append(value)
                    continue
                } else if !trimmed.isEmpty {
                    inAttendeesList = false
                }
            }

            if trimmed.hasPrefix("title:") {
                title = extractValue(from: trimmed, key: "title")
            } else if trimmed.hasPrefix("date:") {
                if let dateStr = extractValue(from: trimmed, key: "date") {
                    date = simpleDateFormatter.date(from: dateStr)
                }
            } else if trimmed.hasPrefix("duration:") {
                if let durationStr = extractValue(from: trimmed, key: "duration"),
                   let durationVal = TimeInterval(durationStr)
                {
                    duration = durationVal
                }
            } else if trimmed == "attendees:" {
                inAttendeesList = true
            }
        }

        guard let extractedTitle = title else { return nil }

        return HistoryItemMetadata(
            title: extractedTitle,
            date: date,
            attendees: attendees,
            duration: duration
        )
    }

    private static func extractValue(from line: String, key: String) -> String? {
        let pattern = "^\(key):\\s*"
        guard let range = line.range(of: pattern, options: .regularExpression) else { return nil }

        var value = String(line[range.upperBound...])
            .trimmingCharacters(in: .whitespaces)

        // Remove surrounding quotes
        if (value.hasPrefix("\"") && value.hasSuffix("\""))
            || (value.hasPrefix("'") && value.hasSuffix("'"))
        {
            value = String(value.dropFirst().dropLast())
        }

        return value.isEmpty ? nil : value
    }
}

// MARK: - History View

struct MeetingHistoryView: View {
    let outputDir: URL

    @State private var items: [MeetingHistoryItem] = []
    @State private var searchText = ""
    @State private var selectedItem: MeetingHistoryItem?
    @State private var isLoading = true

    var filteredItems: [MeetingHistoryItem] {
        if searchText.isEmpty { return items }
        return items.filter { item in
            item.title.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading meetings...")
            } else if items.isEmpty {
                ContentUnavailableView(
                    "No Meeting History",
                    systemImage: "doc.text",
                    description: Text("Completed meetings will appear here.")
                )
            } else {
                List(filteredItems, selection: Binding(
                    get: { selectedItem?.id },
                    set: { id in selectedItem = items.first { $0.id == id } }
                )) { item in
                    MeetingHistoryRow(item: item)
                        .tag(item.id)
                }
                .searchable(text: $searchText, prompt: "Search meetings")
            }
        }
        .task {
            await loadItems()
        }
        .refreshable {
            await loadItems()
        }
    }

    private func loadItems() async {
        isLoading = true
        let dir = outputDir
        let loadedItems = await Task.detached {
            MeetingHistoryLoader.loadItems(from: dir)
        }.value
        items = loadedItems
        isLoading = false
    }
}

// MARK: - Row View

struct MeetingHistoryRow: View {
    let item: MeetingHistoryItem

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            Text(item.title)
                .font(.headline)
                .lineLimit(1)

            HStack(spacing: DesignSystem.Spacing.md) {
                if let date = item.date {
                    Label {
                        Text(date, style: .date)
                    } icon: {
                        Image(systemName: "calendar")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                if item.speakerCount > 0 {
                    Label {
                        Text("\(item.speakerCount) speakers")
                    } icon: {
                        Image(systemName: "person.2")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                if let duration = item.duration {
                    Label {
                        Text(formatDuration(duration))
                    } icon: {
                        Image(systemName: "clock")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, DesignSystem.Spacing.xs)
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds) / 60
        if minutes < 60 {
            return "\(minutes) min"
        }
        let hours = minutes / 60
        let remainingMinutes = minutes % 60
        return "\(hours)h \(remainingMinutes)m"
    }
}
