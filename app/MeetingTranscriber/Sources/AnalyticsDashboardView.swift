import Charts
import SwiftUI

// MARK: - Duration Formatter

enum DurationFormatter {
    /// Format seconds as "M:SS" string.
    static func format(seconds: TimeInterval) -> String {
        let totalSeconds = Int(seconds)
        let minutes = totalSeconds / 60
        let secs = totalSeconds % 60
        return String(format: "%d:%02d", minutes, secs)
    }
}

// MARK: - Speaker Stats

struct SpeakerStats: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let speakingTime: TimeInterval
    let turnCount: Int
    let totalDuration: TimeInterval

    var percentage: Double {
        guard totalDuration > 0 else { return 0 }
        return (speakingTime / totalDuration) * 100
    }

    var formattedSpeakingTime: String {
        DurationFormatter.format(seconds: speakingTime)
    }

    static func == (lhs: SpeakerStats, rhs: SpeakerStats) -> Bool {
        lhs.name == rhs.name
            && lhs.speakingTime == rhs.speakingTime
            && lhs.turnCount == rhs.turnCount
            && lhs.totalDuration == rhs.totalDuration
    }
}

// MARK: - Analytics View Model

struct AnalyticsViewModel: Equatable {
    let totalDuration: TimeInterval
    let speakers: [SpeakerStats]

    var speakersSortedByTime: [SpeakerStats] {
        speakers.sorted { $0.speakingTime > $1.speakingTime }
    }

    var formattedTotalDuration: String {
        DurationFormatter.format(seconds: totalDuration)
    }

    init(from result: MeetingAnalyticsResult) {
        self.totalDuration = result.totalDuration
        self.speakers = result.speakers.map { speaker in
            SpeakerStats(
                name: speaker.name,
                speakingTime: speaker.speakingTime,
                turnCount: speaker.turnCount,
                totalDuration: result.totalDuration
            )
        }
    }

    init(totalDuration: TimeInterval, speakers: [SpeakerStats]) {
        self.totalDuration = totalDuration
        self.speakers = speakers
    }

    static func == (lhs: AnalyticsViewModel, rhs: AnalyticsViewModel) -> Bool {
        lhs.totalDuration == rhs.totalDuration && lhs.speakers == rhs.speakers
    }
}

// MARK: - Analytics Dashboard View

struct AnalyticsDashboardView: View {
    let analytics: AnalyticsViewModel?

    var body: some View {
        Group {
            if let analytics {
                ScrollView {
                    VStack(spacing: DesignSystem.Spacing.lg) {
                        kpiCardsSection(analytics)
                        speakingTimeChart(analytics)
                        speakerDetailsSection(analytics)
                    }
                    .padding(DesignSystem.Spacing.lg)
                }
            } else {
                emptyState
            }
        }
    }

    // MARK: - KPI Cards

    private func kpiCardsSection(_ analytics: AnalyticsViewModel) -> some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            KPICard(
                title: "Duration",
                value: analytics.formattedTotalDuration,
                icon: "clock"
            )

            KPICard(
                title: "Speakers",
                value: "\(analytics.speakers.count)",
                icon: "person.2"
            )

            if let topSpeaker = analytics.speakersSortedByTime.first {
                KPICard(
                    title: "Top Speaker",
                    value: topSpeaker.name,
                    icon: "star"
                )
            }
        }
    }

    // MARK: - Speaking Time Chart

    private func speakingTimeChart(_ analytics: AnalyticsViewModel) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Speaking Time")
                .font(.headline)

            Chart(analytics.speakersSortedByTime) { speaker in
                BarMark(
                    x: .value("Time", speaker.speakingTime),
                    y: .value("Speaker", speaker.name)
                )
                .foregroundStyle(by: .value("Speaker", speaker.name))
                .annotation(position: .trailing) {
                    Text(speaker.formattedSpeakingTime)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .chartXAxis {
                AxisMarks(values: .automatic) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let seconds = value.as(Double.self) {
                            Text(DurationFormatter.format(seconds: seconds))
                        }
                    }
                }
            }
            .chartLegend(.hidden)
            .frame(height: CGFloat(max(analytics.speakers.count, 1) * 50 + 40))
        }
        .padding(DesignSystem.Spacing.md)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.md))
    }

    // MARK: - Speaker Details

    private func speakerDetailsSection(_ analytics: AnalyticsViewModel) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Speaker Details")
                .font(.headline)

            ForEach(analytics.speakersSortedByTime) { speaker in
                HStack {
                    Text(speaker.name)
                        .fontWeight(.medium)

                    Spacer()

                    Text("\(speaker.turnCount) turns")
                        .foregroundStyle(.secondary)

                    Text("\u{2022}")
                        .foregroundStyle(.tertiary)

                    Text(speaker.formattedSpeakingTime)
                        .foregroundStyle(.secondary)

                    Text("\u{2022}")
                        .foregroundStyle(.tertiary)

                    Text(String(format: "%.0f%%", speaker.percentage))
                        .fontWeight(.semibold)
                        .frame(width: 45, alignment: .trailing)
                }
                .padding(.horizontal, DesignSystem.Spacing.md)
                .padding(.vertical, DesignSystem.Spacing.xs)
            }
        }
        .padding(DesignSystem.Spacing.md)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.md))
    }

    // MARK: - Empty State

    private var emptyState: some View {
        ContentUnavailableView(
            "No Analytics",
            systemImage: "chart.bar",
            description: Text("Complete a diarized meeting to see speaking time analytics.")
        )
    }
}

// MARK: - KPI Card

struct KPICard: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.tint)

            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(DesignSystem.Spacing.md)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.md))
    }
}
