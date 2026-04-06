@testable import MeetingTranscriber
import XCTest

@MainActor
final class PipelineQueueDiarizationRecoveryTests: XCTestCase {
    // swiftlint:disable implicitly_unwrapped_optional
    private var tmpDir: URL!
    // swiftlint:enable implicitly_unwrapped_optional

    override func setUp() async throws {
        try await super.setUp()
        tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("diarization_recovery_\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: tmpDir)
        try await super.tearDown()
    }

    // MARK: - Helpers

    private func createPipelineQueue(
        engine: MockEngine,
        diarization: MockDiarization,
        protocolGen: MockProtocolGen,
        diarizeEnabled: Bool = true
    ) -> PipelineQueue {
        PipelineQueue(
            engine: engine,
            diarizationFactory: { diarization },
            protocolGeneratorFactory: { protocolGen },
            outputDir: tmpDir,
            logDir: tmpDir,
            diarizeEnabled: diarizeEnabled,
            numSpeakers: 0,
            micLabel: "Me",
            completedJobLifetime: 300
        )
    }

    private func createTestJob(audioPath: URL, title: String = "Test Meeting") -> PipelineJob {
        PipelineJob(
            meetingTitle: title,
            appName: "Teams",
            mixPath: audioPath,
            appPath: nil,
            micPath: nil,
            micDelay: 0
        )
    }

    private func waitForJobCompletion(_ queue: PipelineQueue, timeout: TimeInterval = 10.0) async throws {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if let job = queue.jobs.first, job.state == .done || job.state == .error {
                return
            }
            try await Task.sleep(for: .milliseconds(100))
        }
        XCTFail("Job did not complete within \(timeout) seconds")
    }

    // MARK: - Diarization Failure Recovery Tests

    func testDiarizationFailure_jobCompletes() async throws {
        let engine = MockEngine()
        engine.segmentsToReturn = [
            TimestampedSegment(start: 0.0, end: 5.0, text: "Hello, this is a test."),
            TimestampedSegment(start: 5.0, end: 10.0, text: "Testing diarization recovery."),
        ]

        let diarization = MockDiarization()
        diarization.shouldThrow = true

        let protocolGen = MockProtocolGen()

        let queue = createPipelineQueue(
            engine: engine,
            diarization: diarization,
            protocolGen: protocolGen
        )

        let audioPath = try createTestAudioFile(in: tmpDir)
        let job = createTestJob(audioPath: audioPath)
        queue.enqueue(job)

        try await waitForJobCompletion(queue)

        let finalJob = queue.jobs.first
        XCTAssertEqual(finalJob?.state, .done, "Job should complete despite diarization failure")
    }

    func testDiarizationFailure_addsWarning() async throws {
        let engine = MockEngine()
        engine.segmentsToReturn = [
            TimestampedSegment(start: 0.0, end: 5.0, text: "Test transcript"),
        ]

        let diarization = MockDiarization()
        diarization.shouldThrow = true

        let protocolGen = MockProtocolGen()

        let queue = createPipelineQueue(
            engine: engine,
            diarization: diarization,
            protocolGen: protocolGen
        )

        let audioPath = try createTestAudioFile(in: tmpDir)
        queue.enqueue(createTestJob(audioPath: audioPath))

        try await waitForJobCompletion(queue)

        let finalJob = queue.jobs.first
        XCTAssertFalse(finalJob?.warnings.isEmpty ?? true, "Should have a warning")
        let hasDiarizationWarning = finalJob?.warnings.contains { warning in
            warning.lowercased().contains("diarization")
        } ?? false
        XCTAssertTrue(hasDiarizationWarning, "Warning should mention diarization")
    }

    func testDiarizationFailure_protocolStillGenerated() async throws {
        let engine = MockEngine()
        engine.segmentsToReturn = [
            TimestampedSegment(start: 0.0, end: 3.0, text: "First segment"),
            TimestampedSegment(start: 3.0, end: 6.0, text: "Second segment"),
        ]

        let diarization = MockDiarization()
        diarization.shouldThrow = true

        let protocolGen = MockProtocolGen()

        let queue = createPipelineQueue(
            engine: engine,
            diarization: diarization,
            protocolGen: protocolGen
        )

        let audioPath = try createTestAudioFile(in: tmpDir)
        queue.enqueue(createTestJob(audioPath: audioPath))

        try await waitForJobCompletion(queue)

        XCTAssertTrue(protocolGen.generateCalled, "Protocol should still be generated")
        XCTAssertNotNil(protocolGen.capturedTranscript, "Should have captured transcript")
    }

    func testDiarizationSuccess_noWarning() async throws {
        let engine = MockEngine()
        engine.segmentsToReturn = [
            TimestampedSegment(start: 0.0, end: 5.0, text: "Test"),
        ]

        let diarization = MockDiarization()
        diarization.shouldThrow = false

        let protocolGen = MockProtocolGen()

        let queue = createPipelineQueue(
            engine: engine,
            diarization: diarization,
            protocolGen: protocolGen
        )
        // Auto-skip speaker naming
        queue.speakerNamingHandler = { _ in .skipped }

        let audioPath = try createTestAudioFile(in: tmpDir)
        queue.enqueue(createTestJob(audioPath: audioPath))

        try await waitForJobCompletion(queue)

        let finalJob = queue.jobs.first
        XCTAssertEqual(finalJob?.state, .done)
        let hasDiarizationWarning = finalJob?.warnings.contains { warning in
            warning.lowercased().contains("diarization")
        } ?? false
        XCTAssertFalse(hasDiarizationWarning, "Successful diarization should not add warning")
    }

    func testDiarizationDisabled_skipsWithoutWarning() async throws {
        let engine = MockEngine()
        engine.segmentsToReturn = [
            TimestampedSegment(start: 0.0, end: 5.0, text: "Test"),
        ]

        let diarization = MockDiarization()
        let protocolGen = MockProtocolGen()

        let queue = createPipelineQueue(
            engine: engine,
            diarization: diarization,
            protocolGen: protocolGen,
            diarizeEnabled: false
        )

        let audioPath = try createTestAudioFile(in: tmpDir)
        queue.enqueue(createTestJob(audioPath: audioPath))

        try await waitForJobCompletion(queue)

        let finalJob = queue.jobs.first
        XCTAssertEqual(finalJob?.state, .done)
        XCTAssertEqual(diarization.runCount, 0, "Diarization should not be called when disabled")
        let hasDiarizationWarning = finalJob?.warnings.contains { warning in
            warning.lowercased().contains("diarization")
        } ?? false
        XCTAssertFalse(hasDiarizationWarning, "No warning when diarization is intentionally disabled")
    }
}
