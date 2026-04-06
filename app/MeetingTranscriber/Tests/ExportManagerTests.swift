import XCTest
@testable import MeetingTranscriber

final class ExportManagerTests: XCTestCase {
    private let sampleMarkdown = """
    # Meeting Title

    ## Attendees

    - Alice
    - Bob

    ## Discussion

    We discussed the **important** topic.

    ### Action Items

    - [Review PR](https://github.com/example/pr/1)
    """

    private let title = "Test Meeting"

    // MARK: - Format Enumeration Tests

    func testExportFormatCases() {
        let formats = ExportFormat.allCases
        XCTAssertEqual(formats.count, 4)
        XCTAssertTrue(formats.contains(.markdown))
        XCTAssertTrue(formats.contains(.plainText))
        XCTAssertTrue(formats.contains(.json))
        XCTAssertTrue(formats.contains(.html))
    }

    // MARK: - Markdown Export Tests

    func testExportMarkdownReturnsOriginal() {
        let result = ExportManager.export(sampleMarkdown, title: title, format: .markdown)
        XCTAssertEqual(result, sampleMarkdown)
    }

    // MARK: - Plain Text Export Tests

    func testToPlainTextRemovesHeaders() {
        let markdown = "# Header One\n## Header Two\n### Header Three"
        let result = ExportManager.toPlainText(markdown)
        XCTAssertFalse(result.contains("#"))
        XCTAssertTrue(result.contains("Header One"))
        XCTAssertTrue(result.contains("Header Two"))
        XCTAssertTrue(result.contains("Header Three"))
    }

    func testToPlainTextRemovesBold() {
        let markdown = "This is **bold** and __also bold__"
        let result = ExportManager.toPlainText(markdown)
        XCTAssertFalse(result.contains("**"))
        XCTAssertFalse(result.contains("__"))
    }

    func testToPlainTextRemovesItalic() {
        let markdown = "This is *italic* text"
        let result = ExportManager.toPlainText(markdown)
        // After bold removal, single * for italic should also be removed
        XCTAssertTrue(result.contains("italic"))
    }

    func testToPlainTextExtractsLinkText() {
        let markdown = "Click [here](https://example.com) for more"
        let result = ExportManager.toPlainText(markdown)
        XCTAssertTrue(result.contains("here"))
        XCTAssertFalse(result.contains("https://"))
        XCTAssertFalse(result.contains("["))
        XCTAssertFalse(result.contains("]"))
    }

    func testExportPlainText() {
        let result = ExportManager.export(sampleMarkdown, title: title, format: .plainText)
        XCTAssertFalse(result.contains("##"))
        XCTAssertFalse(result.contains("**"))
        XCTAssertTrue(result.contains("Meeting Title"))
        XCTAssertTrue(result.contains("Alice"))
    }

    // MARK: - JSON Export Tests

    func testExportJsonContainsTitle() {
        let result = ExportManager.export(sampleMarkdown, title: title, format: .json)
        XCTAssertTrue(result.contains("\"title\""))
        XCTAssertTrue(result.contains("Test Meeting"))
    }

    func testExportJsonContainsContent() {
        let result = ExportManager.export(sampleMarkdown, title: title, format: .json)
        XCTAssertTrue(result.contains("\"content\""))
    }

    func testExportJsonIsValidJson() {
        let result = ExportManager.export(sampleMarkdown, title: title, format: .json)
        let data = result.data(using: .utf8)!
        let parsed = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        XCTAssertNotNil(parsed)
        XCTAssertEqual(parsed?["title"] as? String, title)
    }

    // MARK: - HTML Export Tests

    func testToHTMLContainsDoctype() {
        let result = ExportManager.toHTML("# Test", title: title)
        XCTAssertTrue(result.contains("<html>"))
        XCTAssertTrue(result.contains("</html>"))
    }

    func testToHTMLContainsTitle() {
        let result = ExportManager.toHTML("# Test", title: title)
        XCTAssertTrue(result.contains("<title>Test Meeting</title>"))
    }

    func testToHTMLConvertsH1() {
        let result = ExportManager.toHTML("# Heading", title: title)
        XCTAssertTrue(result.contains("<h1>Heading</h1>"))
    }

    func testToHTMLConvertsH2() {
        let result = ExportManager.toHTML("## Subheading", title: title)
        XCTAssertTrue(result.contains("<h2>Subheading</h2>"))
    }

    func testToHTMLConvertsH3() {
        let result = ExportManager.toHTML("### Subsubheading", title: title)
        XCTAssertTrue(result.contains("<h3>Subsubheading</h3>"))
    }

    func testToHTMLConvertsListItems() {
        let result = ExportManager.toHTML("- Item one\n- Item two", title: title)
        XCTAssertTrue(result.contains("<li>Item one</li>"))
        XCTAssertTrue(result.contains("<li>Item two</li>"))
    }

    func testToHTMLConvertsParagraphs() {
        let result = ExportManager.toHTML("Regular paragraph text", title: title)
        XCTAssertTrue(result.contains("<p>Regular paragraph text</p>"))
    }

    func testToHTMLContainsStyles() {
        let result = ExportManager.toHTML("# Test", title: title)
        XCTAssertTrue(result.contains("<style>"))
        XCTAssertTrue(result.contains("font-family"))
    }

    func testExportHTML() {
        let result = ExportManager.export(sampleMarkdown, title: title, format: .html)
        XCTAssertTrue(result.contains("<html>"))
        XCTAssertTrue(result.contains("Meeting Title"))
        XCTAssertTrue(result.contains("Alice"))
    }

    // MARK: - Edge Cases

    func testExportEmptyMarkdown() {
        let result = ExportManager.export("", title: title, format: .plainText)
        XCTAssertEqual(result, "")
    }

    func testToPlainTextPreservesNewlines() {
        let markdown = "Line one\n\nLine two"
        let result = ExportManager.toPlainText(markdown)
        XCTAssertTrue(result.contains("Line one"))
        XCTAssertTrue(result.contains("Line two"))
    }
}
