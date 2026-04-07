@testable import MeetingTranscriber
import XCTest

final class AnalyticsDashboardTests: XCTestCase {

    // MARK: - DurationFormatter Tests

    func testFormatDurationUnderOneMinute() {
        XCTAssertEqual(DurationFormatter.format(seconds: 45), "0:45")
    }

    func testFormatDurationOneMinute() {
        XCTAssertEqual(DurationFormatter.format(seconds: 60), "1:00")
    }

    func testFormatDurationWithSeconds() {
        XCTAssertEqual(DurationFormatter.format(seconds: 125), "2:05")
    }

    func testFormatDurationOneHour() {
        XCTAssertEqual(DurationFormatter.format(seconds: 3600), "60:00")
    }

    func testFormatDurationLongMeeting() {
        XCTAssertEqual(DurationFormatter.format(seconds: 5432), "90:32")
    }

    func testFormatDurationZero() {
        XCTAssertEqual(DurationFormatter.format(seconds: 0), "0:00")
    }

    // MARK: - SpeakerStats Tests

    func testSpeakerStatsPercentageCalculation() {
        let stats = SpeakerStats(
            name: "Alice",
            speakingTime: 300,
            turnCount: 10,
            totalDuration: 600
        )

        XCTAssertEqual(stats.percentage, 50.0, accuracy: 0.1)
    }

    func testSpeakerStatsZeroTotalDuration() {
        let stats = SpeakerStats(
            name: "Bob",
            speakingTime: 100,
            turnCount: 5,
            totalDuration: 0
        )

        XCTAssertEqual(stats.percentage, 0.0)
    }

    func testSpeakerStatsFormattedTime() {
        let stats = SpeakerStats(
            name: "Carol",
            speakingTime: 185,
            turnCount: 8,
            totalDuration: 1000
        )

        XCTAssertEqual(stats.formattedSpeakingTime, "3:05")
    }
}

final class MeetingAnalyticsResultTests: XCTestCase {

    func testInitializationWithValidData() {
        let speakers = [
            SpeakerStats(name: "Alice", speakingTime: 300, turnCount: 10, totalDuration: 600),
            SpeakerStats(name: "Bob", speakingTime: 200, turnCount: 8, totalDuration: 600),
        ]

        let result = MeetingAnalyticsResult(
            totalDuration: 600,
            speakers: speakers
        )

        XCTAssertEqual(result.totalDuration, 600)
        XCTAssertEqual(result.speakers.count, 2)
    }

    func testSpeakersSortedBySpeakingTime() {
        let speakers = [
            SpeakerStats(name: "Less", speakingTime: 100, turnCount: 5, totalDuration: 500),
            SpeakerStats(name: "Most", speakingTime: 300, turnCount: 15, totalDuration: 500),
            SpeakerStats(name: "Mid", speakingTime: 200, turnCount: 10, totalDuration: 500),
        ]

        let result = MeetingAnalyticsResult(totalDuration: 500, speakers: speakers)
        let sorted = result.speakersSortedByTime

        XCTAssertEqual(sorted[0].name, "Most")
        XCTAssertEqual(sorted[1].name, "Mid")
        XCTAssertEqual(sorted[2].name, "Less")
    }

    func testFormattedTotalDuration() {
        let result = MeetingAnalyticsResult(totalDuration: 3665, speakers: [])
        XCTAssertEqual(result.formattedTotalDuration, "61:05")
    }

    func testEmptySpeakers() {
        let result = MeetingAnalyticsResult(totalDuration: 300, speakers: [])
        XCTAssertTrue(result.speakersSortedByTime.isEmpty)
    }
}
