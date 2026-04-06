@testable import MeetingTranscriber
import XCTest

final class SpeakerStoreTests: XCTestCase {
    private var tmpDir: URL!
    private var dbPath: URL!

    override func setUp() {
        tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("speaker_store_\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        dbPath = tmpDir.appendingPathComponent("speakers.json")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tmpDir)
    }

    private func storeWithSpeakers() -> SpeakerStore {
        let store = SpeakerStore(dbPath: dbPath)
        let speakers = [
            StoredSpeaker(name: "Alice", embeddings: [[1, 0, 0], [0.9, 0.1, 0]]),
            StoredSpeaker(name: "Bob", embeddings: [[0, 1, 0]]),
        ]
        let data = try! JSONEncoder().encode(speakers)
        try! data.write(to: dbPath)
        try! store.load()
        return store
    }

    // MARK: - Load Tests

    func testLoadSpeakers() throws {
        let store = storeWithSpeakers()
        XCTAssertEqual(store.speakers.count, 2)
        XCTAssertEqual(store.sortedNames, ["Alice", "Bob"])
    }

    func testLoadEmptyFile() throws {
        let store = SpeakerStore(dbPath: dbPath)
        try store.load()
        XCTAssertEqual(store.speakers.count, 0)
    }

    func testLoadMissingFile() throws {
        let store = SpeakerStore(dbPath: tmpDir.appendingPathComponent("nonexistent.json"))
        try store.load()
        XCTAssertEqual(store.speakers.count, 0)
    }

    // MARK: - Delete Tests

    func testDeleteSpeaker() throws {
        let store = storeWithSpeakers()
        store.deleteSpeaker(named: "Bob")
        XCTAssertEqual(store.speakers.count, 1)
        XCTAssertEqual(store.sortedNames, ["Alice"])
    }

    func testDeleteNonexistentSpeaker() throws {
        let store = storeWithSpeakers()
        store.deleteSpeaker(named: "Charlie")
        XCTAssertEqual(store.speakers.count, 2)
    }

    // MARK: - Merge Tests

    func testMergeSpeakers() throws {
        let store = storeWithSpeakers()
        try store.mergeSpeakers(name1: "Alice", name2: "Bob")
        XCTAssertEqual(store.speakers.count, 1)
        XCTAssertEqual(store.speakers.first?.name, "Alice")
        XCTAssertEqual(store.speakers.first?.embeddings.count, 3)
    }

    func testMergeSpeakersKeepsFirstName() throws {
        let store = storeWithSpeakers()
        try store.mergeSpeakers(name1: "Bob", name2: "Alice")
        XCTAssertEqual(store.speakers.first?.name, "Bob")
    }

    func testMergeNonexistentSpeakerThrows() throws {
        let store = storeWithSpeakers()
        XCTAssertThrowsError(try store.mergeSpeakers(name1: "Alice", name2: "Charlie"))
    }

    // MARK: - Cosine Distance Tests

    func testCosineDistanceIdenticalVectors() {
        let d = SpeakerStore.cosineDistance([1, 0, 0], [1, 0, 0])
        XCTAssertEqual(d, 0.0, accuracy: 0.001)
    }

    func testCosineDistanceOrthogonalVectors() {
        let d = SpeakerStore.cosineDistance([1, 0, 0], [0, 1, 0])
        XCTAssertEqual(d, 1.0, accuracy: 0.001)
    }

    func testCosineDistanceOppositeVectors() {
        let d = SpeakerStore.cosineDistance([1, 0, 0], [-1, 0, 0])
        XCTAssertEqual(d, 2.0, accuracy: 0.001)
    }

    func testCosineDistanceSimilarVectors() {
        let d = SpeakerStore.cosineDistance([1, 0, 0], [0.9, 0.1, 0])
        XCTAssertLessThan(d, 0.1)
    }

    // MARK: - Embedding Tests

    func testEmbeddingCount() throws {
        let store = storeWithSpeakers()
        XCTAssertEqual(store.embeddingCount(for: "Alice"), 2)
        XCTAssertEqual(store.embeddingCount(for: "Bob"), 1)
        XCTAssertEqual(store.embeddingCount(for: "Unknown"), 0)
    }

    func testAverageEmbedding() throws {
        let store = storeWithSpeakers()
        let avg = store.averageEmbedding(for: "Alice")
        XCTAssertNotNil(avg)
        XCTAssertEqual(avg!.count, 3)
        XCTAssertEqual(avg![0], 0.95, accuracy: 0.01)
        XCTAssertEqual(avg![1], 0.05, accuracy: 0.01)
        XCTAssertEqual(avg![2], 0.0, accuracy: 0.01)
    }

    func testAverageEmbeddingUnknownSpeaker() throws {
        let store = storeWithSpeakers()
        let avg = store.averageEmbedding(for: "Unknown")
        XCTAssertNil(avg)
    }

    // MARK: - Merge Preview Tests

    func testMergePreview() throws {
        let store = storeWithSpeakers()
        let distance = store.mergePreview(name1: "Alice", name2: "Bob")
        XCTAssertNotNil(distance)
        XCTAssertGreaterThan(distance!, 0)
    }

    func testMergePreviewUnknownSpeaker() throws {
        let store = storeWithSpeakers()
        let distance = store.mergePreview(name1: "Alice", name2: "Unknown")
        XCTAssertNil(distance)
    }

    // MARK: - Save Tests

    func testSaveAndReload() throws {
        let store = storeWithSpeakers()
        store.deleteSpeaker(named: "Bob")
        try store.save()

        let store2 = SpeakerStore(dbPath: dbPath)
        try store2.load()
        XCTAssertEqual(store2.speakers.count, 1)
        XCTAssertEqual(store2.sortedNames, ["Alice"])
    }

    func testSavePreservesEmbeddings() throws {
        let store = storeWithSpeakers()
        try store.save()

        let store2 = SpeakerStore(dbPath: dbPath)
        try store2.load()
        XCTAssertEqual(store2.speakers.first(where: { $0.name == "Alice" })?.embeddings.count, 2)
    }
}
