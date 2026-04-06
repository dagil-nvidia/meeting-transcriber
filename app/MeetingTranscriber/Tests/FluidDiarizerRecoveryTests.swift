import XCTest
@testable import MeetingTranscriber

final class FluidDiarizerRecoveryTests: XCTestCase {
    // MARK: - normalizeSpeakerId Tests

    func testNormalizeSpeakerId_convertsFluidFormat() {
        XCTAssertEqual(FluidDiarizer.normalizeSpeakerId("Speaker 0"), "SPEAKER_0")
        XCTAssertEqual(FluidDiarizer.normalizeSpeakerId("Speaker 12"), "SPEAKER_12")
    }

    func testNormalizeSpeakerId_preservesNormalizedFormat() {
        XCTAssertEqual(FluidDiarizer.normalizeSpeakerId("SPEAKER_0"), "SPEAKER_0")
        XCTAssertEqual(FluidDiarizer.normalizeSpeakerId("SPEAKER_5"), "SPEAKER_5")
    }

    func testNormalizeSpeakerId_handlesEdgeCases() {
        XCTAssertEqual(FluidDiarizer.normalizeSpeakerId("speaker 0"), "speaker 0")
        XCTAssertEqual(FluidDiarizer.normalizeSpeakerId("Unknown"), "Unknown")
    }

    // MARK: - buildResult Tests

    func testBuildResult_sortsSegmentsByStart() {
        let diarizer = FluidDiarizer(mode: .offline)
        let segments: [DiarizationResult.Segment] = [
            .init(start: 10.0, end: 15.0, speaker: "SPEAKER_1"),
            .init(start: 0.0, end: 5.0, speaker: "SPEAKER_0"),
            .init(start: 5.0, end: 10.0, speaker: "SPEAKER_1"),
        ]
        let result = diarizer.buildResult(segments: segments, speakerDatabase: nil)

        XCTAssertEqual(result.segments.count, 3)
        XCTAssertEqual(result.segments.map(\.start), [0.0, 5.0, 10.0])
    }

    func testBuildResult_calculatesSpeakingTimes() {
        let diarizer = FluidDiarizer(mode: .offline)
        let segments: [DiarizationResult.Segment] = [
            .init(start: 0.0, end: 5.0, speaker: "SPEAKER_0"),
            .init(start: 5.0, end: 15.0, speaker: "SPEAKER_1"),
            .init(start: 15.0, end: 20.0, speaker: "SPEAKER_0"),
        ]
        let result = diarizer.buildResult(segments: segments, speakerDatabase: nil)

        XCTAssertEqual(result.speakingTimes["SPEAKER_0"], 10.0, accuracy: 0.01)
        XCTAssertEqual(result.speakingTimes["SPEAKER_1"], 10.0, accuracy: 0.01)
    }

    func testBuildResult_handlesEmptySegments() {
        let diarizer = FluidDiarizer(mode: .offline)
        let result = diarizer.buildResult(segments: [], speakerDatabase: nil)

        XCTAssertTrue(result.segments.isEmpty)
        XCTAssertTrue(result.speakingTimes.isEmpty)
    }

    func testBuildResult_normalizesEmbeddingKeys() {
        let diarizer = FluidDiarizer(mode: .offline)
        let db: [String: [Float]] = [
            "Speaker 0": [1.0, 0.0, 0.0],
            "Speaker 1": [0.0, 1.0, 0.0],
        ]
        let result = diarizer.buildResult(segments: [], speakerDatabase: db)

        XCTAssertNotNil(result.embeddings)
        XCTAssertNotNil(result.embeddings?["SPEAKER_0"])
        XCTAssertNotNil(result.embeddings?["SPEAKER_1"])
        XCTAssertNil(result.embeddings?["Speaker 0"])
    }

    // MARK: - clampSpeakerCount Tests

    func testClampSpeakerCount_clampsToSegmentCount() {
        XCTAssertEqual(FluidDiarizer.clampSpeakerCount(requested: 10, segmentCount: 3), 3)
    }

    func testClampSpeakerCount_preservesValidRequest() {
        XCTAssertEqual(FluidDiarizer.clampSpeakerCount(requested: 2, segmentCount: 5), 2)
    }

    func testClampSpeakerCount_returnsNilForZero() {
        XCTAssertNil(FluidDiarizer.clampSpeakerCount(requested: 0, segmentCount: 5))
    }

    func testClampSpeakerCount_preservesNilRequest() {
        XCTAssertNil(FluidDiarizer.clampSpeakerCount(requested: nil, segmentCount: 5))
    }

    func testClampSpeakerCount_handlesNegativeRequest() {
        XCTAssertNil(FluidDiarizer.clampSpeakerCount(requested: -1, segmentCount: 5))
    }

    func testClampSpeakerCount_handlesZeroSegments() {
        XCTAssertNil(FluidDiarizer.clampSpeakerCount(requested: 5, segmentCount: 0))
    }

    func testClampSpeakerCount_clampsToMinimumOne() {
        XCTAssertEqual(FluidDiarizer.clampSpeakerCount(requested: 1, segmentCount: 1), 1)
    }
}
