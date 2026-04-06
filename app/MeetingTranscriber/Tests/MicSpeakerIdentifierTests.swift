@testable import MeetingTranscriber
import XCTest

final class MicSpeakerIdentifierTests: XCTestCase {

    // MARK: - Overlap Duration Tests

    func testOverlapDurationFullOverlap() {
        let speakerSegs: [DiarizationResult.Segment] = [
            .init(start: 0, end: 10, speaker: "S"),
        ]
        let micSegs: [DiarizationResult.Segment] = [
            .init(start: 0, end: 10, speaker: "M"),
        ]
        let overlap = MicSpeakerIdentifier.overlapDuration(
            speakerSegments: speakerSegs, micSegments: micSegs
        )
        XCTAssertEqual(overlap, 10.0, accuracy: 0.01)
    }

    func testOverlapDurationPartialOverlap() {
        let speakerSegs: [DiarizationResult.Segment] = [
            .init(start: 0, end: 10, speaker: "S"),
        ]
        let micSegs: [DiarizationResult.Segment] = [
            .init(start: 5, end: 15, speaker: "M"),
        ]
        let overlap = MicSpeakerIdentifier.overlapDuration(
            speakerSegments: speakerSegs, micSegments: micSegs
        )
        XCTAssertEqual(overlap, 5.0, accuracy: 0.01)
    }

    func testOverlapDurationNoOverlap() {
        let speakerSegs: [DiarizationResult.Segment] = [
            .init(start: 0, end: 10, speaker: "S"),
        ]
        let micSegs: [DiarizationResult.Segment] = [
            .init(start: 20, end: 30, speaker: "M"),
        ]
        let overlap = MicSpeakerIdentifier.overlapDuration(
            speakerSegments: speakerSegs, micSegments: micSegs
        )
        XCTAssertEqual(overlap, 0.0, accuracy: 0.01)
    }

    func testOverlapDurationMultipleSegments() {
        let speakerSegs: [DiarizationResult.Segment] = [
            .init(start: 0, end: 10, speaker: "S"),
            .init(start: 20, end: 30, speaker: "S"),
        ]
        let micSegs: [DiarizationResult.Segment] = [
            .init(start: 5, end: 25, speaker: "M"),
        ]
        let overlap = MicSpeakerIdentifier.overlapDuration(
            speakerSegments: speakerSegs, micSegments: micSegs
        )
        XCTAssertEqual(overlap, 10.0, accuracy: 0.01)
    }

    func testOverlapDurationEmptySegments() {
        let overlap = MicSpeakerIdentifier.overlapDuration(
            speakerSegments: [], micSegments: []
        )
        XCTAssertEqual(overlap, 0.0, accuracy: 0.01)
    }

    // MARK: - Identify Local Speaker Tests

    func testIdentifyLocalSpeaker() {
        let identifier = MicSpeakerIdentifier(userName: "Dan Gil")

        let appDiarization = DiarizationResult(
            segments: [
                .init(start: 0, end: 10, speaker: "SPEAKER_0"),
                .init(start: 10, end: 20, speaker: "SPEAKER_1"),
                .init(start: 20, end: 30, speaker: "SPEAKER_0"),
            ],
            speakingTimes: ["SPEAKER_0": 20, "SPEAKER_1": 10],
            autoNames: [:],
            embeddings: nil
        )

        let micDiarization = DiarizationResult(
            segments: [
                .init(start: 0, end: 10, speaker: "MIC_0"),
                .init(start: 20, end: 30, speaker: "MIC_0"),
            ],
            speakingTimes: ["MIC_0": 20],
            autoNames: [:],
            embeddings: nil
        )

        let localSpeaker = identifier.identifyLocalSpeaker(
            appDiarization: appDiarization,
            micDiarization: micDiarization
        )
        XCTAssertEqual(localSpeaker, "SPEAKER_0")
    }

    func testIdentifyLocalSpeakerMultipleSpeakers() {
        let identifier = MicSpeakerIdentifier(userName: "Me")

        let appDiarization = DiarizationResult(
            segments: [
                .init(start: 0, end: 10, speaker: "SPEAKER_0"),
                .init(start: 10, end: 20, speaker: "SPEAKER_1"),
                .init(start: 20, end: 30, speaker: "SPEAKER_2"),
            ],
            speakingTimes: [:],
            autoNames: [:],
            embeddings: nil
        )

        let micDiarization = DiarizationResult(
            segments: [
                .init(start: 10, end: 20, speaker: "MIC_0"),
            ],
            speakingTimes: [:],
            autoNames: [:],
            embeddings: nil
        )

        let localSpeaker = identifier.identifyLocalSpeaker(
            appDiarization: appDiarization,
            micDiarization: micDiarization
        )
        XCTAssertEqual(localSpeaker, "SPEAKER_1")
    }

    func testNoOverlapReturnsNil() {
        let identifier = MicSpeakerIdentifier(userName: "Me")

        let appDiarization = DiarizationResult(
            segments: [.init(start: 0, end: 10, speaker: "SPEAKER_0")],
            speakingTimes: [:],
            autoNames: [:],
            embeddings: nil
        )

        let micDiarization = DiarizationResult(
            segments: [],
            speakingTimes: [:],
            autoNames: [:],
            embeddings: nil
        )

        let result = identifier.identifyLocalSpeaker(
            appDiarization: appDiarization,
            micDiarization: micDiarization
        )
        XCTAssertNil(result)
    }

    func testNoOverlapWithNonOverlappingSegments() {
        let identifier = MicSpeakerIdentifier(userName: "Me")

        let appDiarization = DiarizationResult(
            segments: [.init(start: 0, end: 10, speaker: "SPEAKER_0")],
            speakingTimes: [:],
            autoNames: [:],
            embeddings: nil
        )

        let micDiarization = DiarizationResult(
            segments: [.init(start: 100, end: 110, speaker: "MIC_0")],
            speakingTimes: [:],
            autoNames: [:],
            embeddings: nil
        )

        let result = identifier.identifyLocalSpeaker(
            appDiarization: appDiarization,
            micDiarization: micDiarization
        )
        XCTAssertNil(result)
    }

    // MARK: - Apply Identification Tests

    func testApplyIdentification() {
        let identifier = MicSpeakerIdentifier(userName: "Dan Gil")

        let diarization = DiarizationResult(
            segments: [.init(start: 0, end: 10, speaker: "SPEAKER_0")],
            speakingTimes: ["SPEAKER_0": 10],
            autoNames: [:],
            embeddings: nil
        )

        let updated = identifier.applyIdentification(
            to: diarization,
            localSpeakerLabel: "SPEAKER_0"
        )

        XCTAssertEqual(updated.autoNames["SPEAKER_0"], "Dan Gil")
    }

    func testApplyIdentificationPreservesOtherNames() {
        let identifier = MicSpeakerIdentifier(userName: "Dan Gil")

        let diarization = DiarizationResult(
            segments: [
                .init(start: 0, end: 10, speaker: "SPEAKER_0"),
                .init(start: 10, end: 20, speaker: "SPEAKER_1"),
            ],
            speakingTimes: [:],
            autoNames: ["SPEAKER_1": "Alice"],
            embeddings: nil
        )

        let updated = identifier.applyIdentification(
            to: diarization,
            localSpeakerLabel: "SPEAKER_0"
        )

        XCTAssertEqual(updated.autoNames["SPEAKER_0"], "Dan Gil")
        XCTAssertEqual(updated.autoNames["SPEAKER_1"], "Alice")
    }

    func testApplyIdentificationPreservesSegments() {
        let identifier = MicSpeakerIdentifier(userName: "Me")

        let segments: [DiarizationResult.Segment] = [
            .init(start: 0, end: 10, speaker: "SPEAKER_0"),
            .init(start: 10, end: 20, speaker: "SPEAKER_1"),
        ]

        let diarization = DiarizationResult(
            segments: segments,
            speakingTimes: ["SPEAKER_0": 10, "SPEAKER_1": 10],
            autoNames: [:],
            embeddings: nil
        )

        let updated = identifier.applyIdentification(
            to: diarization,
            localSpeakerLabel: "SPEAKER_0"
        )

        XCTAssertEqual(updated.segments.count, 2)
        XCTAssertEqual(updated.speakingTimes["SPEAKER_0"], 10)
    }
}
