@testable import MeetingTranscriber
import XCTest

final class MeetingHistoryLoaderTests: XCTestCase {
    private var tmpDir: URL!

    override func setUp() {
        super.setUp()
        tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("history_test_\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tmpDir)
        super.tearDown()
    }

    // MARK: - loadItems Tests

    func testLoadItemsFromEmptyDirectory() {
        let items = MeetingHistoryLoader.loadItems(from: tmpDir)
        XCTAssertEqual(items.count, 0, "Empty directory should return no items")
    }

    func testLoadItemsFindsMarkdownFiles() {
        let content = """
        ---
        title: "Team Standup"
        date: 2026-04-06
        attendees:
          - "Alice"
          - "Bob"
        ---
        # Team Standup

        Discussion notes here.
        """
        let filePath = tmpDir.appendingPathComponent("2026-04-06 Team Standup.md")
        try! content.write(to: filePath, atomically: true, encoding: .utf8)

        let items = MeetingHistoryLoader.loadItems(from: tmpDir)

        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items[0].title, "Team Standup")
        XCTAssertEqual(items[0].speakerCount, 2)
        XCTAssertEqual(items[0].protocolPath, filePath)
    }

    func testLoadItemsIgnoresNonMarkdownFiles() {
        try! "Some text".write(
            to: tmpDir.appendingPathComponent("notes.txt"),
            atomically: true, encoding: .utf8
        )
        try! "{}".write(
            to: tmpDir.appendingPathComponent("data.json"),
            atomically: true, encoding: .utf8
        )

        let content = """
        ---
        title: "Valid Meeting"
        date: 2026-04-06
        ---
        Content.
        """
        try! content.write(
            to: tmpDir.appendingPathComponent("meeting.md"),
            atomically: true, encoding: .utf8
        )

        let items = MeetingHistoryLoader.loadItems(from: tmpDir)

        XCTAssertEqual(items.count, 1, "Should only find .md files")
        XCTAssertEqual(items[0].title, "Valid Meeting")
    }

    func testLoadItemsSortsByDateDescending() {
        let older = """
        ---
        title: "Older Meeting"
        date: 2026-04-01
        ---
        """
        let newer = """
        ---
        title: "Newer Meeting"
        date: 2026-04-06
        ---
        """
        try! older.write(
            to: tmpDir.appendingPathComponent("older.md"),
            atomically: true, encoding: .utf8
        )
        try! newer.write(
            to: tmpDir.appendingPathComponent("newer.md"),
            atomically: true, encoding: .utf8
        )

        let items = MeetingHistoryLoader.loadItems(from: tmpDir)

        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items[0].title, "Newer Meeting", "Newer meeting should be first")
        XCTAssertEqual(items[1].title, "Older Meeting", "Older meeting should be second")
    }

    func testLoadItemsHandlesFilesWithoutFrontmatter() {
        let content = """
        # Meeting Notes

        Just some plain markdown without YAML frontmatter.
        """
        let filePath = tmpDir.appendingPathComponent("no-frontmatter.md")
        try! content.write(to: filePath, atomically: true, encoding: .utf8)

        let items = MeetingHistoryLoader.loadItems(from: tmpDir)

        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items[0].title, "no-frontmatter", "Should use filename as title fallback")
    }

    func testLoadItemsHandlesInvalidDirectory() {
        let invalidPath = URL(fileURLWithPath: "/nonexistent/path")
        let items = MeetingHistoryLoader.loadItems(from: invalidPath)
        XCTAssertEqual(items.count, 0, "Invalid directory should return empty array")
    }

    func testLoadItemsDetectsAssociatedTranscript() {
        let content = """
        ---
        title: "With Transcript"
        ---
        Protocol content.
        """
        try! content.write(
            to: tmpDir.appendingPathComponent("meeting.md"),
            atomically: true, encoding: .utf8
        )
        try! "Raw transcript text".write(
            to: tmpDir.appendingPathComponent("meeting.txt"),
            atomically: true, encoding: .utf8
        )

        let items = MeetingHistoryLoader.loadItems(from: tmpDir)

        XCTAssertEqual(items.count, 1)
        XCTAssertTrue(items[0].hasTranscript, "Should detect associated .txt file")
    }

    func testLoadItemsNoTranscriptWhenTxtMissing() {
        let content = """
        ---
        title: "No Transcript"
        ---
        Protocol only.
        """
        try! content.write(
            to: tmpDir.appendingPathComponent("meeting.md"),
            atomically: true, encoding: .utf8
        )

        let items = MeetingHistoryLoader.loadItems(from: tmpDir)

        XCTAssertEqual(items.count, 1)
        XCTAssertFalse(items[0].hasTranscript)
    }

    // MARK: - parseMetadata Tests

    func testParseMetadataExtractsAllFields() {
        let content = """
        ---
        title: "Weekly Sync"
        date: 2026-04-06
        attendees:
          - "Dan Gil"
          - "Alice Smith"
        duration: 3600
        ---
        Content here.
        """

        let meta = MeetingHistoryLoader.parseMetadata(from: content)

        XCTAssertNotNil(meta)
        XCTAssertEqual(meta?.title, "Weekly Sync")
        XCTAssertNotNil(meta?.date)
        XCTAssertEqual(meta?.attendees, ["Dan Gil", "Alice Smith"])
        XCTAssertEqual(meta?.duration, 3600)
    }

    func testParseMetadataWithMinimalFields() {
        let content = """
        ---
        title: "Quick Chat"
        ---
        Content.
        """

        let meta = MeetingHistoryLoader.parseMetadata(from: content)

        XCTAssertNotNil(meta)
        XCTAssertEqual(meta?.title, "Quick Chat")
        XCTAssertNil(meta?.date)
        XCTAssertEqual(meta?.attendees, [])
    }

    func testParseMetadataReturnsNilForNoFrontmatter() {
        let content = "Just some text without any YAML frontmatter."

        let meta = MeetingHistoryLoader.parseMetadata(from: content)

        XCTAssertNil(meta, "Content without frontmatter should return nil")
    }

    func testParseMetadataHandlesMalformedYAML() {
        let content = """
        ---
        title: This has no quotes
        date: not-a-date
        ---
        Content.
        """

        let meta = MeetingHistoryLoader.parseMetadata(from: content)

        XCTAssertEqual(meta?.title, "This has no quotes")
        XCTAssertNil(meta?.date, "Invalid date string should result in nil date")
    }

    func testParseMetadataHandlesQuotedAndUnquotedStrings() {
        let content = """
        ---
        title: Unquoted Title
        date: 2026-04-06
        attendees:
          - Alice
          - "Bob Smith"
        ---
        """

        let meta = MeetingHistoryLoader.parseMetadata(from: content)

        XCTAssertEqual(meta?.title, "Unquoted Title")
        XCTAssertEqual(meta?.attendees.count, 2)
        XCTAssertEqual(meta?.attendees[0], "Alice")
        XCTAssertEqual(meta?.attendees[1], "Bob Smith")
    }
}
