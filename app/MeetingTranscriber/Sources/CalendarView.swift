import SwiftUI

// MARK: - Calendar Types (stubs until CalendarBridge is implemented)

/// A calendar event from the system calendar bridge.
struct CalendarEvent: Identifiable {
    let id: String
    let title: String
    let start: Date
    let end: Date
    let attendees: [String]
    let meetingURL: URL?
}

/// Loads upcoming calendar events from a bridge file.
/// Stub implementation — returns empty array until calendar integration is built.
struct CalendarBridge {
    let bridgeFilePath: URL

    func loadUpcomingEvents() throws -> [CalendarEvent] {
        // Stub: no bridge file yet
        []
    }
}

// MARK: - Calendar View

struct CalendarView: View {
    let bridge: CalendarBridge

    @State private var events: [CalendarEvent] = []
    @State private var isLoading = true
    @State private var loadError: Error?

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading calendar...")
            } else if let error = loadError {
                errorState(error)
            } else if events.isEmpty {
                emptyState
            } else {
                eventsList
            }
        }
        .task {
            await loadEvents()
        }
        .refreshable {
            await loadEvents()
        }
    }

    // MARK: - Events List

    private var eventsList: some View {
        List {
            ForEach(groupedEvents, id: \.key) { date, dayEvents in
                Section {
                    ForEach(dayEvents) { event in
                        CalendarEventRow(event: event)
                    }
                } header: {
                    Text(date, style: .date)
                }
            }
        }
    }

    private var groupedEvents: [(key: Date, value: [CalendarEvent])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: events) { event in
            calendar.startOfDay(for: event.start)
        }
        return grouped.sorted { $0.key < $1.key }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        ContentUnavailableView(
            "No Upcoming Meetings",
            systemImage: "calendar",
            description: Text("Your calendar is clear, or the calendar bridge is not configured.")
        )
    }

    // MARK: - Error State

    private func errorState(_ error: Error) -> some View {
        ContentUnavailableView(
            "Calendar Error",
            systemImage: "exclamationmark.triangle",
            description: Text(error.localizedDescription)
        )
    }

    // MARK: - Loading

    private func loadEvents() async {
        isLoading = true
        loadError = nil

        let calendarBridge = bridge
        do {
            let loadedEvents = try await Task.detached {
                try calendarBridge.loadUpcomingEvents()
            }.value
            events = loadedEvents
        } catch {
            loadError = error
        }

        isLoading = false
    }
}

// MARK: - Event Row

struct CalendarEventRow: View {
    let event: CalendarEvent

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            Text(event.title)
                .font(.headline)
                .lineLimit(2)

            HStack(spacing: DesignSystem.Spacing.sm) {
                Label {
                    HStack(spacing: 4) {
                        Text(event.start, style: .time)
                        Text("\u{2014}")
                        Text(event.end, style: .time)
                    }
                } icon: {
                    Image(systemName: "clock")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                if let duration = eventDuration {
                    Text("(\(duration))")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }

            if !event.attendees.isEmpty {
                Label {
                    Text(attendeeSummary)
                } icon: {
                    Image(systemName: "person.2")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }

            if event.meetingURL != nil {
                Label("Meeting link available", systemImage: "video")
                    .font(.caption)
                    .foregroundStyle(.tint)
            }
        }
        .padding(.vertical, DesignSystem.Spacing.xs)
        .contentShape(Rectangle())
        .contextMenu {
            if let url = event.meetingURL {
                Button {
                    NSWorkspace.shared.open(url)
                } label: {
                    Label("Join Meeting", systemImage: "video")
                }
            }

            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(event.title, forType: .string)
            } label: {
                Label("Copy Title", systemImage: "doc.on.doc")
            }
        }
    }

    private var attendeeSummary: String {
        let names = event.attendees.prefix(3).joined(separator: ", ")
        if event.attendees.count > 3 {
            return "\(names) +\(event.attendees.count - 3) more"
        }
        return names
    }

    private var eventDuration: String? {
        let duration = event.end.timeIntervalSince(event.start)
        let minutes = Int(duration) / 60

        if minutes < 60 {
            return "\(minutes)m"
        }

        let hours = minutes / 60
        let remainingMinutes = minutes % 60

        if remainingMinutes == 0 {
            return "\(hours)h"
        }

        return "\(hours)h \(remainingMinutes)m"
    }
}
