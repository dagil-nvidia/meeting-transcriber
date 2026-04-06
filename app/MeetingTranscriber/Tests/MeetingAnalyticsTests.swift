import XCTest
@testable import MeetingTranscriber

final class MeetingAnalyticsTests: XCTestCase {
    private func makeSegment(speaker: String, start: TimeInterval, end: TimeInterval) -> DiarizationResult.Segment {
        DiarizationResult.Segment(start: start, end: end, speaker: speaker)
    }

    // MARK: - Basic Analytics

    func testAnalyzeEmptySegments() {
        let result = MeetingAnalytics.analyze(
            segments: [],
            speakingTimes: [:],
            autoNames: [:]
        )
        XCTAssertEqual(result.totalDuration, 0)
        XCTAssertTrue(result.speakers.isEmpty)
        XCTAssertNil(result.longestMonologue)
    }

    func testAnalyzeSingleSpeaker() {
        let segments = [
            makeSegment(speaker: "SPEAKER_00", start: 0, end: 60),
        ]
        let speakingTimes = ["SPEAKER_00": 60.0]

        let result = MeetingAnalytics.analyze(
            segments: segments,
            speakingTimes: speakingTimes,
            autoNames: [:]
        )

        XCTAssertEqual(result.totalDuration, 60)
        XCTAssertEqual(result.speakers.count, 1)
        XCTAssertEqual(result.speakers[0].name, "SPEAKER_00")
        XCTAssertEqual(result.speakers[0].speakingTime, 60)
        XCTAssertEqual(result.speakers[0].percentage, 100, accuracy: 0.1)
    }

    func testAnalyzeMultipleSpeakers() {
        let segments = [
            makeSegment(speaker: "SPEAKER_00", start: 0, end: 30),
            makeSegment(speaker: "SPEAKER_01", start: 30, end: 60),
            makeSegment(speaker: "SPEAKER_00", start: 60, end: 90),
        ]
        let speakingTimes = ["SPEAKER_00": 60.0, "SPEAKER_01": 30.0]

        let result = MeetingAnalytics.analyze(
            segments: segments,
            speakingTimes: speakingTimes,
            autoNames: [:]
        )

        XCTAssertEqual(result.totalDuration, 90)
        XCTAssertEqual(result.speakers.count, 2)

        // Sorted by speaking time descending
        XCTAssertEqual(result.speakers[0].name, "SPEAKER_00")
        XCTAssertEqual(result.speakers[0].speakingTime, 60)
        XCTAssertEqual(result.speakers[1].name, "SPEAKER_01")
        XCTAssertEqual(result.speakers[1].speakingTime, 30)
    }

    func testAnalyzeWithAutoNames() {
        let segments = [
            makeSegment(speaker: "SPEAKER_00", start: 0, end: 60),
        ]
        let speakingTimes = ["SPEAKER_00": 60.0]
        let autoNames = ["SPEAKER_00": "Alice"]

        let result = MeetingAnalytics.analyze(
            segments: segments,
            speakingTimes: speakingTimes,
            autoNames: autoNames
        )

        XCTAssertEqual(result.speakers[0].name, "Alice")
    }

    // MARK: - Turn Count

    func testTurnCountSingleTurn() {
        let segments = [
            makeSegment(speaker: "SPEAKER_00", start: 0, end: 60),
        ]
        let speakingTimes = ["SPEAKER_00": 60.0]

        let result = MeetingAnalytics.analyze(
            segments: segments,
            speakingTimes: speakingTimes,
            autoNames: [:]
        )

        XCTAssertEqual(result.speakers[0].turnCount, 1)
    }

    func testTurnCountMultipleTurns() {
        let segments = [
            makeSegment(speaker: "SPEAKER_00", start: 0, end: 30),
            makeSegment(speaker: "SPEAKER_01", start: 30, end: 60),
            makeSegment(speaker: "SPEAKER_00", start: 60, end: 90),
            makeSegment(speaker: "SPEAKER_01", start: 90, end: 120),
        ]
        let speakingTimes = ["SPEAKER_00": 60.0, "SPEAKER_01": 60.0]

        let result = MeetingAnalytics.analyze(
            segments: segments,
            speakingTimes: speakingTimes,
            autoNames: [:]
        )

        let speaker00 = result.speakers.first { $0.name == "SPEAKER_00" }
        let speaker01 = result.speakers.first { $0.name == "SPEAKER_01" }

        XCTAssertEqual(speaker00?.turnCount, 2)
        XCTAssertEqual(speaker01?.turnCount, 2)
    }

    func testConsecutiveSegmentsSameSpeakerCountAsOneTurn() {
        let segments = [
            makeSegment(speaker: "SPEAKER_00", start: 0, end: 30),
            makeSegment(speaker: "SPEAKER_00", start: 30, end: 60),
            makeSegment(speaker: "SPEAKER_01", start: 60, end: 90),
        ]
        let speakingTimes = ["SPEAKER_00": 60.0, "SPEAKER_01": 30.0]

        let result = MeetingAnalytics.analyze(
            segments: segments,
            speakingTimes: speakingTimes,
            autoNames: [:]
        )

        let speaker00 = result.speakers.first { $0.name == "SPEAKER_00" }
        XCTAssertEqual(speaker00?.turnCount, 1)
    }

    // MARK: - Average Turn Duration

    func testAverageTurnDuration() {
        let segments = [
            makeSegment(speaker: "SPEAKER_00", start: 0, end: 30),
            makeSegment(speaker: "SPEAKER_01", start: 30, end: 60),
            makeSegment(speaker: "SPEAKER_00", start: 60, end: 90),
        ]
        let speakingTimes = ["SPEAKER_00": 60.0, "SPEAKER_01": 30.0]

        let result = MeetingAnalytics.analyze(
            segments: segments,
            speakingTimes: speakingTimes,
            autoNames: [:]
        )

        let speaker00 = result.speakers.first { $0.name == "SPEAKER_00" }
        XCTAssertEqual(speaker00?.averageTurnDuration, 30, accuracy: 0.1)
    }

    // MARK: - Longest Turn

    func testLongestTurn() {
        let segments = [
            makeSegment(speaker: "SPEAKER_00", start: 0, end: 10),
            makeSegment(speaker: "SPEAKER_01", start: 10, end: 30),
            makeSegment(speaker: "SPEAKER_00", start: 30, end: 90),
        ]
        let speakingTimes = ["SPEAKER_00": 70.0, "SPEAKER_01": 20.0]

        let result = MeetingAnalytics.analyze(
            segments: segments,
            speakingTimes: speakingTimes,
            autoNames: [:]
        )

        let speaker00 = result.speakers.first { $0.name == "SPEAKER_00" }
        XCTAssertEqual(speaker00?.longestTurn, 60)
    }

    // MARK: - Longest Monologue

    func testLongestMonologue() {
        let segments = [
            makeSegment(speaker: "SPEAKER_00", start: 0, end: 30),
            makeSegment(speaker: "SPEAKER_01", start: 30, end: 120),
            makeSegment(speaker: "SPEAKER_00", start: 120, end: 150),
        ]
        let speakingTimes = ["SPEAKER_00": 60.0, "SPEAKER_01": 90.0]

        let result = MeetingAnalytics.analyze(
            segments: segments,
            speakingTimes: speakingTimes,
            autoNames: [:]
        )

        XCTAssertNotNil(result.longestMonologue)
        XCTAssertEqual(result.longestMonologue?.speaker, "SPEAKER_01")
        XCTAssertEqual(result.longestMonologue?.duration, 90)
    }

    // MARK: - Percentage Calculation

    func testPercentageCalculation() {
        let segments = [
            makeSegment(speaker: "SPEAKER_00", start: 0, end: 100),
        ]
        let speakingTimes = ["SPEAKER_00": 75.0]

        let result = MeetingAnalytics.analyze(
            segments: segments,
            speakingTimes: speakingTimes,
            autoNames: [:]
        )

        XCTAssertEqual(result.speakers[0].percentage, 75, accuracy: 0.1)
    }

    // MARK: - Sorting

    func testSpeakersSortedByTimeDescending() {
        let segments = [
            makeSegment(speaker: "SPEAKER_00", start: 0, end: 100),
        ]
        let speakingTimes = [
            "SPEAKER_00": 20.0,
            "SPEAKER_01": 50.0,
            "SPEAKER_02": 30.0,
        ]

        let result = MeetingAnalytics.analyze(
            segments: segments,
            speakingTimes: speakingTimes,
            autoNames: [:]
        )

        XCTAssertEqual(result.speakers[0].speakingTime, 50)
        XCTAssertEqual(result.speakers[1].speakingTime, 30)
        XCTAssertEqual(result.speakers[2].speakingTime, 20)
    }
}
