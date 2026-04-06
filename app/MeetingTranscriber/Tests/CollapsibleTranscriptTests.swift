import XCTest
@testable import MeetingTranscriber

final class CollapsibleTranscriptTests: XCTestCase {

    typealias Segment = (speaker: String, start: TimeInterval, end: TimeInterval, text: String)

    private var sampleSegments: [Segment] {
        [
            (speaker: "Dan Gil", start: 0, end: 15.5, text: "Welcome everyone to the meeting."),
            (
                speaker: "Suman Tatiraju", start: 16.0, end: 32.2,
                text: "Thanks for having me. Let's discuss the roadmap."
            ),
            (speaker: "Dan Gil", start: 33.0, end: 45.0, text: "Great idea. I'll share my screen."),
        ]
    }

    // MARK: - Collapsible Transcript Tests

    func testCollapsibleTranscriptContainsDetailsTag() {
        let result = ProtocolOutput.collapsibleTranscript(segments: sampleSegments)
        XCTAssertTrue(result.contains("<details>"), "Must contain opening details tag")
        XCTAssertTrue(result.contains("</details>"), "Must contain closing details tag")
    }

    func testCollapsibleTranscriptContainsSummaryTag() {
        let result = ProtocolOutput.collapsibleTranscript(segments: sampleSegments)
        XCTAssertTrue(result.contains("<summary>"), "Must contain opening summary tag")
        XCTAssertTrue(result.contains("</summary>"), "Must contain closing summary tag")
        XCTAssertTrue(result.contains("Full transcript"), "Summary should say 'Full transcript'")
    }

    func testCollapsibleTranscriptContainsSpeakerNames() {
        let result = ProtocolOutput.collapsibleTranscript(segments: sampleSegments)
        XCTAssertTrue(result.contains("[Dan Gil]"), "Must contain speaker name in brackets")
        XCTAssertTrue(result.contains("[Suman Tatiraju]"), "Must contain speaker name in brackets")
    }

    func testCollapsibleTranscriptContainsTimestamps() {
        let result = ProtocolOutput.collapsibleTranscript(segments: sampleSegments)
        XCTAssertTrue(result.contains("00:00:00"), "Must contain start timestamp")
        XCTAssertTrue(result.contains("00:00:15"), "Must contain end timestamp")
    }

    func testCollapsibleTranscriptTimestampFormat() {
        let result = ProtocolOutput.collapsibleTranscript(segments: sampleSegments)
        let timestampPattern = #"\d{2}:\d{2}:\d{2} - \d{2}:\d{2}:\d{2}"#
        let regex = try! NSRegularExpression(pattern: timestampPattern)
        let range = NSRange(result.startIndex..., in: result)
        XCTAssertGreaterThan(
            regex.numberOfMatches(in: result, range: range), 0,
            "Timestamps must be in HH:MM:SS - HH:MM:SS format")
    }

    func testCollapsibleTranscriptContainsText() {
        let result = ProtocolOutput.collapsibleTranscript(segments: sampleSegments)
        XCTAssertTrue(result.contains("Welcome everyone to the meeting."), "Must contain segment text")
        XCTAssertTrue(result.contains("Let's discuss the roadmap."), "Must contain segment text")
    }

    func testCollapsibleTranscriptEmptySegments() {
        let result = ProtocolOutput.collapsibleTranscript(
            segments: [] as [(speaker: String, start: TimeInterval, end: TimeInterval, text: String)])
        XCTAssertTrue(result.contains("<details>"), "Should still have details wrapper")
        XCTAssertTrue(result.contains("</details>"), "Should still have closing tag")
    }

    func testCollapsibleTranscriptLongTimestamp() {
        let segments: [Segment] = [
            (speaker: "Speaker", start: 3661.5, end: 3722.8, text: "Over an hour in."),
        ]
        let result = ProtocolOutput.collapsibleTranscript(segments: segments)
        XCTAssertTrue(result.contains("01:01:01"), "Must handle hour+ timestamps")
        XCTAssertTrue(result.contains("01:02:02"), "Must handle hour+ timestamps")
    }

    // MARK: - Append Collapsible Transcript Tests

    func testAppendCollapsibleTranscript() {
        let protocolContent = "# Meeting Notes\n\nSome content."
        let result = ProtocolOutput.appendCollapsibleTranscript(
            to: protocolContent, segments: sampleSegments)

        XCTAssertTrue(
            result.hasPrefix("# Meeting Notes"), "Original content must be preserved at start")
        XCTAssertTrue(result.contains("<details>"), "Must contain collapsible block")
    }

    func testAppendCollapsibleTranscriptAtEnd() {
        let protocolContent = "# Meeting Notes"
        let result = ProtocolOutput.appendCollapsibleTranscript(
            to: protocolContent, segments: sampleSegments)

        XCTAssertTrue(result.hasSuffix("</details>\n"), "Collapsible block must be at the end")
    }

    func testAppendCollapsibleTranscriptHasNewlineSeparator() {
        let protocolContent = "# Meeting Notes"
        let result = ProtocolOutput.appendCollapsibleTranscript(
            to: protocolContent, segments: sampleSegments)

        XCTAssertTrue(
            result.contains("# Meeting Notes\n\n---\n\n<details>")
                || result.contains("# Meeting Notes\n\n<details>"),
            "Should have separator between content and transcript")
    }
}
