import XCTest
@testable import MeetingTranscriber

final class VocabularyStoreTests: XCTestCase {

    private var tempFileURL: URL!

    override func setUp() {
        super.setUp()
        tempFileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("txt")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempFileURL)
        super.tearDown()
    }

    // MARK: - Initialization Tests

    func testInitWithFilePath() {
        let store = VocabularyStore(filePath: tempFileURL)
        XCTAssertEqual(store.filePath, tempFileURL)
        XCTAssertTrue(store.terms.isEmpty, "New store should have empty terms")
    }

    // MARK: - Add/Remove Tests

    func testAddTerm() {
        let store = VocabularyStore(filePath: tempFileURL)
        store.add("Dynamo")

        XCTAssertTrue(store.terms.contains("Dynamo"))
        XCTAssertEqual(store.terms.count, 1)
    }

    func testAddMultipleTerms() {
        let store = VocabularyStore(filePath: tempFileURL)
        store.add("Dynamo")
        store.add("NVIDIA")
        store.add("TensorRT")

        XCTAssertEqual(store.terms.count, 3)
    }

    func testAddDuplicateTerm() {
        let store = VocabularyStore(filePath: tempFileURL)
        store.add("Dynamo")
        store.add("Dynamo")

        XCTAssertEqual(store.terms.count, 1, "Duplicate terms should not be added")
    }

    func testRemoveTerm() {
        let store = VocabularyStore(filePath: tempFileURL)
        store.add("Dynamo")
        store.add("NVIDIA")

        store.remove("Dynamo")

        XCTAssertFalse(store.terms.contains("Dynamo"))
        XCTAssertTrue(store.terms.contains("NVIDIA"))
    }

    func testRemoveNonexistentTerm() {
        let store = VocabularyStore(filePath: tempFileURL)
        store.add("Dynamo")

        store.remove("NotHere")

        XCTAssertEqual(store.terms.count, 1, "Removing nonexistent term should not affect store")
    }

    // MARK: - Save/Load Tests

    func testSaveCreatesFile() throws {
        let store = VocabularyStore(filePath: tempFileURL)
        store.add("Dynamo")

        try store.save()

        XCTAssertTrue(FileManager.default.fileExists(atPath: tempFileURL.path))
    }

    func testSaveAndLoadRoundTrip() throws {
        let store = VocabularyStore(filePath: tempFileURL)
        store.add("Dynamo")
        store.add("NVIDIA")
        store.add("TensorRT-LLM")

        try store.save()

        let loadedStore = VocabularyStore(filePath: tempFileURL)
        try loadedStore.load()

        XCTAssertEqual(loadedStore.terms.count, 3)
        XCTAssertTrue(loadedStore.terms.contains("Dynamo"))
        XCTAssertTrue(loadedStore.terms.contains("NVIDIA"))
        XCTAssertTrue(loadedStore.terms.contains("TensorRT-LLM"))
    }

    func testLoadFromEmptyFile() throws {
        try "".write(to: tempFileURL, atomically: true, encoding: .utf8)

        let store = VocabularyStore(filePath: tempFileURL)
        try store.load()

        XCTAssertTrue(store.terms.isEmpty)
    }

    func testLoadFromNonexistentFile() {
        let store = VocabularyStore(filePath: tempFileURL)

        XCTAssertThrowsError(try store.load(), "Should throw when file doesn't exist")
    }

    func testSaveFormat() throws {
        let store = VocabularyStore(filePath: tempFileURL)
        store.add("Dynamo")
        store.add("NVIDIA")

        try store.save()

        let content = try String(contentsOf: tempFileURL, encoding: .utf8)
        XCTAssertTrue(content.contains("Dynamo"))
        XCTAssertTrue(content.contains("NVIDIA"))
    }

    // MARK: - Import Tests

    func testImportFromFile() throws {
        let importURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("txt")
        defer { try? FileManager.default.removeItem(at: importURL) }

        try "Term1\nTerm2\nTerm3".write(to: importURL, atomically: true, encoding: .utf8)

        let store = VocabularyStore(filePath: tempFileURL)
        try store.importFromFile(importURL)

        XCTAssertEqual(store.terms.count, 3)
        XCTAssertTrue(store.terms.contains("Term1"))
        XCTAssertTrue(store.terms.contains("Term2"))
        XCTAssertTrue(store.terms.contains("Term3"))
    }

    func testImportMergesWithExisting() throws {
        let importURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("txt")
        defer { try? FileManager.default.removeItem(at: importURL) }

        try "NewTerm".write(to: importURL, atomically: true, encoding: .utf8)

        let store = VocabularyStore(filePath: tempFileURL)
        store.add("ExistingTerm")
        try store.importFromFile(importURL)

        XCTAssertEqual(store.terms.count, 2)
        XCTAssertTrue(store.terms.contains("ExistingTerm"))
        XCTAssertTrue(store.terms.contains("NewTerm"))
    }

    func testImportSkipsEmptyLines() throws {
        let importURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("txt")
        defer { try? FileManager.default.removeItem(at: importURL) }

        try "Term1\n\n\nTerm2\n".write(to: importURL, atomically: true, encoding: .utf8)

        let store = VocabularyStore(filePath: tempFileURL)
        try store.importFromFile(importURL)

        XCTAssertEqual(store.terms.count, 2)
    }

    func testImportTrimsWhitespace() throws {
        let importURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("txt")
        defer { try? FileManager.default.removeItem(at: importURL) }

        try "  Term1  \n\tTerm2\t".write(to: importURL, atomically: true, encoding: .utf8)

        let store = VocabularyStore(filePath: tempFileURL)
        try store.importFromFile(importURL)

        XCTAssertTrue(store.terms.contains("Term1"), "Should trim leading/trailing whitespace")
        XCTAssertTrue(store.terms.contains("Term2"), "Should trim tabs")
    }

    func testImportFromNonexistentFile() {
        let store = VocabularyStore(filePath: tempFileURL)
        let nonexistent = URL(fileURLWithPath: "/nonexistent/\(UUID().uuidString).txt")

        XCTAssertThrowsError(try store.importFromFile(nonexistent))
    }
}
