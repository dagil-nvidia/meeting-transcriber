import XCTest
@testable import MeetingTranscriber

final class FilenameTemplateTests: XCTestCase {

    // Fixed date for testing: 2024-04-06
    private let testDate = Date(timeIntervalSince1970: 1_712_419_200)

    // MARK: - Default Template Tests

    func testDefaultTemplateFormat() {
        let template = FilenameTemplate()
        let result = template.render(
            date: testDate,
            series: "Execution",
            title: "Dynamo Weekly Sync",
            speakerCount: 4,
            durationMinutes: 45
        )
        XCTAssertEqual(result, "2024-04-06 Execution Dynamo Weekly Sync")
    }

    func testDefaultTemplateValue() {
        let template = FilenameTemplate()
        XCTAssertEqual(template.template, "{date} {series} {title}")
    }

    // MARK: - Custom Template Tests

    func testCustomTemplateWithSpeakers() {
        let template = FilenameTemplate("{date}_{title}_{speakers}speakers")
        let result = template.render(
            date: testDate,
            series: nil,
            title: "Meeting",
            speakerCount: 3,
            durationMinutes: 30
        )
        XCTAssertEqual(result, "2024-04-06_Meeting_3speakers")
    }

    func testCustomTemplateWithDuration() {
        let template = FilenameTemplate("{title} ({duration}min)")
        let result = template.render(
            date: testDate,
            series: nil,
            title: "Standup",
            speakerCount: 5,
            durationMinutes: 15
        )
        XCTAssertEqual(result, "Standup (15min)")
    }

    func testCustomTemplateAllPlaceholders() {
        let template = FilenameTemplate("{date}-{series}-{title}-{speakers}-{duration}")
        let result = template.render(
            date: testDate,
            series: "Team",
            title: "Review",
            speakerCount: 2,
            durationMinutes: 60
        )
        XCTAssertEqual(result, "2024-04-06-Team-Review-2-60")
    }

    // MARK: - Nil Series Handling

    func testNilSeriesCollapsesSpaces() {
        let template = FilenameTemplate("{date} {series} {title}")
        let result = template.render(
            date: testDate,
            series: nil,
            title: "Meeting",
            speakerCount: 1,
            durationMinutes: 10
        )
        XCTAssertEqual(result, "2024-04-06 Meeting", "Should not have double spaces")
    }

    func testNilSeriesWithUnderscores() {
        let template = FilenameTemplate("{date}_{series}_{title}")
        let result = template.render(
            date: testDate,
            series: nil,
            title: "Meeting",
            speakerCount: 1,
            durationMinutes: 10
        )
        XCTAssertEqual(result, "2024-04-06__Meeting", "Underscores preserved (only spaces collapse)")
    }

    func testNilSeriesAtStart() {
        let template = FilenameTemplate("{series} {date} {title}")
        let result = template.render(
            date: testDate,
            series: nil,
            title: "Test",
            speakerCount: 1,
            durationMinutes: 5
        )
        XCTAssertEqual(result, "2024-04-06 Test", "Leading space should be trimmed")
    }

    func testNilSeriesAtEnd() {
        let template = FilenameTemplate("{title} {date} {series}")
        let result = template.render(
            date: testDate,
            series: nil,
            title: "Test",
            speakerCount: 1,
            durationMinutes: 5
        )
        XCTAssertEqual(result, "Test 2024-04-06", "Trailing space should be trimmed")
    }

    // MARK: - Sanitization Tests

    func testSanitizeRemovesSlash() {
        XCTAssertEqual(FilenameTemplate.sanitizeForFilesystem("file/name"), "filename")
    }

    func testSanitizeRemovesBackslash() {
        XCTAssertEqual(FilenameTemplate.sanitizeForFilesystem("file\\name"), "filename")
    }

    func testSanitizeRemovesColon() {
        XCTAssertEqual(FilenameTemplate.sanitizeForFilesystem("file:name"), "filename")
    }

    func testSanitizeRemovesAsterisk() {
        XCTAssertEqual(FilenameTemplate.sanitizeForFilesystem("file*name"), "filename")
    }

    func testSanitizeRemovesQuestionMark() {
        XCTAssertEqual(FilenameTemplate.sanitizeForFilesystem("file?name"), "filename")
    }

    func testSanitizeRemovesQuotes() {
        XCTAssertEqual(FilenameTemplate.sanitizeForFilesystem("file\"name"), "filename")
    }

    func testSanitizeRemovesAngleBrackets() {
        XCTAssertEqual(FilenameTemplate.sanitizeForFilesystem("file<name>"), "filename")
    }

    func testSanitizeRemovesPipe() {
        XCTAssertEqual(FilenameTemplate.sanitizeForFilesystem("file|name"), "filename")
    }

    func testSanitizeMultipleInvalidChars() {
        XCTAssertEqual(
            FilenameTemplate.sanitizeForFilesystem("file/name:test*what?"),
            "filenametestwhat"
        )
    }

    func testSanitizeTrimsWhitespace() {
        XCTAssertEqual(FilenameTemplate.sanitizeForFilesystem("  filename  "), "filename")
    }

    func testSanitizePreservesSpacesInMiddle() {
        XCTAssertEqual(FilenameTemplate.sanitizeForFilesystem("file name test"), "file name test")
    }

    func testSanitizePreservesHyphensAndUnderscores() {
        XCTAssertEqual(FilenameTemplate.sanitizeForFilesystem("file-name_test"), "file-name_test")
    }

    // MARK: - Title Sanitization in Render

    func testRenderSanitizesTitle() {
        let template = FilenameTemplate("{date} {title}")
        let result = template.render(
            date: testDate,
            series: nil,
            title: "Meeting: Q&A / Discussion",
            speakerCount: 1,
            durationMinutes: 30
        )
        XCTAssertEqual(result, "2024-04-06 Meeting Q&A  Discussion")
    }

    // MARK: - Edge Cases

    func testEmptyTemplate() {
        let template = FilenameTemplate("")
        let result = template.render(
            date: testDate,
            series: "Test",
            title: "Meeting",
            speakerCount: 1,
            durationMinutes: 10
        )
        XCTAssertEqual(result, "")
    }

    func testNoPlaceholders() {
        let template = FilenameTemplate("static-filename")
        let result = template.render(
            date: testDate,
            series: "Test",
            title: "Meeting",
            speakerCount: 1,
            durationMinutes: 10
        )
        XCTAssertEqual(result, "static-filename")
    }

    func testDateFormat() {
        let template = FilenameTemplate("{date}")
        let result = template.render(
            date: testDate,
            series: nil,
            title: "",
            speakerCount: 0,
            durationMinutes: 0
        )
        XCTAssertEqual(result, "2024-04-06", "Date must be in YYYY-MM-DD format")
    }
}
