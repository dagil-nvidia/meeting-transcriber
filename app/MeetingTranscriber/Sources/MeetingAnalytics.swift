import Foundation

/// Analytics for a single speaker in a meeting.
struct SpeakerAnalytics: Equatable {
    let name: String
    let speakingTime: TimeInterval
    let percentage: Double
    let turnCount: Int
    let averageTurnDuration: TimeInterval
    let longestTurn: TimeInterval
}

/// Overall meeting analytics result.
struct MeetingAnalyticsResult {
    let totalDuration: TimeInterval
    let speakers: [SpeakerAnalytics]
    let longestMonologue: (speaker: String, duration: TimeInterval)?
}

/// Compute speaking time analytics from diarization segments.
enum MeetingAnalytics {
    /// Analyze meeting segments to compute per-speaker analytics.
    static func analyze(
        segments: [DiarizationResult.Segment],
        speakingTimes: [String: TimeInterval],
        autoNames: [String: String]
    ) -> MeetingAnalyticsResult {
        let totalDuration = segments.last.map { $0.end } ?? 0

        // Track turn counts and longest segment per speaker (using raw labels)
        var turnCounts: [String: Int] = [:]
        var longestTurns: [String: TimeInterval] = [:]
        var previousSpeaker: String?

        for segment in segments {
            let duration = segment.end - segment.start
            let label = segment.speaker

            // A new turn starts when the speaker changes
            if label != previousSpeaker {
                turnCounts[label, default: 0] += 1
            }

            if duration > (longestTurns[label] ?? 0) {
                longestTurns[label] = duration
            }

            previousSpeaker = label
        }

        // Build per-speaker analytics
        let speakerAnalytics = speakingTimes.map { label, time -> SpeakerAnalytics in
            let name = autoNames[label] ?? label
            let turns = turnCounts[label] ?? 0
            let avgTurn = turns > 0 ? time / Double(turns) : time
            let longest = longestTurns[label] ?? 0
            let pct = totalDuration > 0 ? (time / totalDuration) * 100 : 0

            return SpeakerAnalytics(
                name: name,
                speakingTime: time,
                percentage: pct,
                turnCount: turns,
                averageTurnDuration: avgTurn,
                longestTurn: longest
            )
        }.sorted { $0.speakingTime > $1.speakingTime }

        // Find the longest monologue across all speakers (using raw labels)
        let longestMonologue = longestTurns.max { $0.value < $1.value }
            .map { (speaker: autoNames[$0.key] ?? $0.key, duration: $0.value) }

        return MeetingAnalyticsResult(
            totalDuration: totalDuration,
            speakers: speakerAnalytics,
            longestMonologue: longestMonologue
        )
    }
}
