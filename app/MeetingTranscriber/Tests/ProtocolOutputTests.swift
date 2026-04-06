import XCTest
@testable import MeetingTranscriber

final class ProtocolOutputTests: XCTestCase {

    // MARK: - Test Data

    private var sampleMetadata: MeetingMetadata {
        MeetingMetadata(
            title: "Execution Meeting",
            date: Date(timeIntervalSince1970: 1_712_419_200), // 2024-04-06 12:00:00 UTC
            series: "Execution",
            attendees: ["Dan Gil", "Suman Tatiraju"],
            durationMinutes: 45,
            speakerCount: 2,
            meetingId: "abc123",
            source: "MeetingTranscriber"
        )
    }

    private var metadataWithoutSeries: MeetingMetadata {
        MeetingMetadata(
            title: "Ad Hoc Discussion",
            date: Date(timeIntervalSince1970: 1_712_419_200),
            series: nil,
            attendees: ["Alice", "Bob"],
            durationMinutes: 30,
            speakerCount: 2,
            meetingId: "xyz789",
            source: "MeetingTranscriber"
        )
    }

    private var metadataEmptyAttendees: MeetingMetadata {
        MeetingMetadata(
            title: "Solo Notes",
            date: Date(timeIntervalSince1970: 1_712_419_200),
            series: nil,
            attendees: [],
            durationMinutes: 15,
            speakerCount: 1,
            meetingId: "solo1",
            source: "MeetingTranscriber"
        )
    }

    // MARK: - YAML Frontmatter Tests

    func testYamlFrontmatterStartsWithDashes() {
        let yaml = ProtocolOutput.yamlFrontmatter(from: sampleMetadata)
        XCTAssertTrue(yaml.hasPrefix("---\n"), "YAML frontmatter must start with ---")
    }

    func testYamlFrontmatterEndsWithDashes() {
        let yaml = ProtocolOutput.yamlFrontmatter(from: sampleMetadata)
        XCTAssertTrue(yaml.hasSuffix("---\n"), "YAML frontmatter must end with ---")
    }

    func testYamlFrontmatterContainsTitle() {
        let yaml = ProtocolOutput.yamlFrontmatter(from: sampleMetadata)
        XCTAssertTrue(yaml.contains("title: \"Execution Meeting\""), "YAML must contain title field")
    }

    func testYamlFrontmatterContainsDate() {
        let yaml = ProtocolOutput.yamlFrontmatter(from: sampleMetadata)
        XCTAssertTrue(yaml.contains("date: 2024-04-06"), "YAML must contain date in YYYY-MM-DD format")
    }

    func testYamlFrontmatterContainsAttendeesAsWikilinks() {
        let yaml = ProtocolOutput.yamlFrontmatter(from: sampleMetadata)
        XCTAssertTrue(yaml.contains("\"[[Dan Gil]]\""), "Attendees must be formatted as wikilinks")
        XCTAssertTrue(yaml.contains("\"[[Suman Tatiraju]]\""), "Attendees must be formatted as wikilinks")
    }

    func testYamlFrontmatterAttendeesInArrayFormat() {
        let yaml = ProtocolOutput.yamlFrontmatter(from: sampleMetadata)
        XCTAssertTrue(yaml.contains("attendees:"), "YAML must contain attendees field")
        XCTAssertTrue(yaml.contains("  - \"[[Dan Gil]]\""), "Attendees must be in YAML array format")
    }

    func testYamlFrontmatterContainsSeriesAsWikilink() {
        let yaml = ProtocolOutput.yamlFrontmatter(from: sampleMetadata)
        XCTAssertTrue(yaml.contains("series: \"[[Execution]]\""), "Series must be formatted as wikilink")
    }

    func testYamlFrontmatterNoSeriesOmitsField() {
        let yaml = ProtocolOutput.yamlFrontmatter(from: metadataWithoutSeries)
        XCTAssertFalse(yaml.contains("series:"), "Series field should be omitted when nil")
    }

    func testYamlFrontmatterContainsDuration() {
        let yaml = ProtocolOutput.yamlFrontmatter(from: sampleMetadata)
        XCTAssertTrue(yaml.contains("duration_minutes: 45"), "YAML must contain duration")
    }

    func testYamlFrontmatterContainsSpeakerCount() {
        let yaml = ProtocolOutput.yamlFrontmatter(from: sampleMetadata)
        XCTAssertTrue(yaml.contains("speaker_count: 2"), "YAML must contain speaker count")
    }

    func testYamlFrontmatterContainsMeetingId() {
        let yaml = ProtocolOutput.yamlFrontmatter(from: sampleMetadata)
        XCTAssertTrue(yaml.contains("meeting_id: \"abc123\""), "YAML must contain meeting ID")
    }

    func testYamlFrontmatterContainsSource() {
        let yaml = ProtocolOutput.yamlFrontmatter(from: sampleMetadata)
        XCTAssertTrue(yaml.contains("source: \"MeetingTranscriber\""), "YAML must contain source")
    }

    func testYamlFrontmatterEmptyAttendeesShowsEmptyArray() {
        let yaml = ProtocolOutput.yamlFrontmatter(from: metadataEmptyAttendees)
        XCTAssertTrue(yaml.contains("attendees: []"), "Empty attendees should show as empty array")
    }

    // MARK: - Prepend Frontmatter Tests

    func testPrependFrontmatterToProtocol() {
        let protocolContent = "# Meeting Notes\n\nSome content here."
        let result = ProtocolOutput.prependFrontmatter(to: protocolContent, metadata: sampleMetadata)

        XCTAssertTrue(result.hasPrefix("---\n"), "Result must start with YAML frontmatter")
        XCTAssertTrue(result.contains("# Meeting Notes"), "Result must contain original content")
    }

    func testPrependFrontmatterPreservesOriginalContent() {
        let protocolContent = "# Meeting Notes\n\n## Decisions\n\n- Item 1\n- Item 2"
        let result = ProtocolOutput.prependFrontmatter(to: protocolContent, metadata: sampleMetadata)

        XCTAssertTrue(result.contains("## Decisions"), "Original headings must be preserved")
        XCTAssertTrue(result.contains("- Item 1"), "Original list items must be preserved")
    }

    func testPrependFrontmatterHasNewlineBetweenFrontmatterAndContent() {
        let protocolContent = "# Meeting Notes"
        let result = ProtocolOutput.prependFrontmatter(to: protocolContent, metadata: sampleMetadata)

        XCTAssertTrue(result.contains("---\n\n#"), "Must have blank line between frontmatter and content")
    }

    func testPrependFrontmatterWithEmptyProtocol() {
        let result = ProtocolOutput.prependFrontmatter(to: "", metadata: sampleMetadata)

        XCTAssertTrue(result.hasPrefix("---\n"), "Should still generate frontmatter for empty content")
        XCTAssertTrue(result.hasSuffix("---\n\n"), "Should end with frontmatter closing and newlines")
    }

    // MARK: - JSON Sidecar Tests

    private var sampleSidecar: MeetingSidecar {
        MeetingSidecar(
            meetingId: "abc123",
            title: "Execution Meeting",
            series: "Execution",
            date: "2024-04-06",
            durationSeconds: 2700,
            attendees: ["Dan Gil", "Suman Tatiraju"],
            speakers: [
                "Dan Gil": MeetingSidecar.SpeakerInfo(name: "Dan Gil", speakingTime: 1200.5, turnCount: 45),
                "Suman Tatiraju": MeetingSidecar.SpeakerInfo(
                    name: "Suman Tatiraju", speakingTime: 1400.2, turnCount: 52),
            ],
            decisions: [
                MeetingSidecar.Decision(text: "Approve the design", owner: "Dan Gil", date: "2024-04-06"),
            ],
            actionItems: [
                MeetingSidecar.ActionItem(
                    text: "Update docs", owner: "Suman Tatiraju", due: "2024-04-10", priority: "high"),
            ],
            topics: [
                MeetingSidecar.Topic(
                    name: "Architecture Review", raisedBy: "Dan Gil", summary: "Discussed system design"),
            ],
            source: "MeetingTranscriber",
            model: "whisper-large-v3",
            transcriptPath: "/path/to/transcript.json"
        )
    }

    func testJsonSidecarEncodesSuccessfully() throws {
        let data = try ProtocolOutput.jsonSidecar(from: sampleSidecar)
        XCTAssertGreaterThan(data.count, 0, "JSON data should not be empty")
    }

    func testJsonSidecarRoundTrips() throws {
        let encoded = try ProtocolOutput.jsonSidecar(from: sampleSidecar)
        let decoded = try JSONDecoder().decode(MeetingSidecar.self, from: encoded)

        XCTAssertEqual(decoded.meetingId, sampleSidecar.meetingId)
        XCTAssertEqual(decoded.title, sampleSidecar.title)
        XCTAssertEqual(decoded.series, sampleSidecar.series)
        XCTAssertEqual(decoded.date, sampleSidecar.date)
        XCTAssertEqual(decoded.attendees, sampleSidecar.attendees)
    }

    func testJsonSidecarContainsAllRequiredFields() throws {
        let data = try ProtocolOutput.jsonSidecar(from: sampleSidecar)
        let jsonString = String(data: data, encoding: .utf8)!

        XCTAssertTrue(jsonString.contains("\"meetingId\""), "JSON must contain meetingId")
        XCTAssertTrue(jsonString.contains("\"title\""), "JSON must contain title")
        XCTAssertTrue(jsonString.contains("\"date\""), "JSON must contain date")
        XCTAssertTrue(jsonString.contains("\"durationSeconds\""), "JSON must contain durationSeconds")
        XCTAssertTrue(jsonString.contains("\"attendees\""), "JSON must contain attendees")
        XCTAssertTrue(jsonString.contains("\"speakers\""), "JSON must contain speakers")
        XCTAssertTrue(jsonString.contains("\"decisions\""), "JSON must contain decisions")
        XCTAssertTrue(jsonString.contains("\"actionItems\""), "JSON must contain actionItems")
        XCTAssertTrue(jsonString.contains("\"topics\""), "JSON must contain topics")
        XCTAssertTrue(jsonString.contains("\"source\""), "JSON must contain source")
    }

    func testJsonSidecarIsPrettyPrinted() throws {
        let data = try ProtocolOutput.jsonSidecar(from: sampleSidecar)
        let jsonString = String(data: data, encoding: .utf8)!

        XCTAssertTrue(jsonString.contains("\n"), "JSON should be pretty printed with newlines")
        XCTAssertTrue(jsonString.contains("  "), "JSON should have indentation")
    }

    func testJsonSidecarHasSortedKeys() throws {
        let data = try ProtocolOutput.jsonSidecar(from: sampleSidecar)
        let jsonString = String(data: data, encoding: .utf8)!

        if let actionItemsRange = jsonString.range(of: "\"actionItems\""),
            let attendeesRange = jsonString.range(of: "\"attendees\"")
        {
            XCTAssertTrue(
                actionItemsRange.lowerBound < attendeesRange.lowerBound,
                "Keys should be sorted alphabetically")
        }
    }

    func testJsonSidecarHandlesNilOptionals() throws {
        let sidecarWithNils = MeetingSidecar(
            meetingId: "test",
            title: "Test",
            series: nil,
            date: "2024-04-06",
            durationSeconds: 100,
            attendees: [],
            speakers: [:],
            decisions: [],
            actionItems: [],
            topics: [],
            source: "Test",
            model: nil,
            transcriptPath: nil
        )

        let data = try ProtocolOutput.jsonSidecar(from: sidecarWithNils)
        let jsonString = String(data: data, encoding: .utf8)!

        XCTAssertTrue(
            !jsonString.contains("\"series\" : \"") || jsonString.contains("\"series\" : null"),
            "Nil series should be null or omitted")
    }

    func testJsonSidecarSpeakerInfoEncodesCorrectly() throws {
        let data = try ProtocolOutput.jsonSidecar(from: sampleSidecar)
        let jsonString = String(data: data, encoding: .utf8)!

        XCTAssertTrue(jsonString.contains("\"speakingTime\""), "Speaker info must contain speakingTime")
        XCTAssertTrue(jsonString.contains("\"turnCount\""), "Speaker info must contain turnCount")
    }

    func testJsonSidecarDecisionEncodesCorrectly() throws {
        let data = try ProtocolOutput.jsonSidecar(from: sampleSidecar)
        let jsonString = String(data: data, encoding: .utf8)!

        XCTAssertTrue(jsonString.contains("\"Approve the design\""), "Decision text must be encoded")
    }

    func testJsonSidecarActionItemEncodesCorrectly() throws {
        let data = try ProtocolOutput.jsonSidecar(from: sampleSidecar)
        let jsonString = String(data: data, encoding: .utf8)!

        XCTAssertTrue(jsonString.contains("\"Update docs\""), "Action item text must be encoded")
        XCTAssertTrue(jsonString.contains("\"priority\""), "Action item priority must be encoded")
    }
}
