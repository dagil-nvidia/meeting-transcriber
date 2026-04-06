import Foundation

/// Identifies the local speaker ("me") by comparing app and mic track diarization
struct MicSpeakerIdentifier {
    /// The user's name from settings (micName)
    let userName: String

    // MARK: - Public Methods

    /// Identify which app-track speaker is "me" by finding the speaker
    /// whose segments overlap most with mic-track speech.
    ///
    /// - Parameters:
    ///   - appDiarization: Diarization result from app audio (all participants)
    ///   - micDiarization: Diarization result from mic audio (local user only)
    /// - Returns: The speaker label (e.g., "SPEAKER_0") or nil if no overlap found
    func identifyLocalSpeaker(
        appDiarization: DiarizationResult,
        micDiarization: DiarizationResult
    ) -> String? {
        let micSegments = micDiarization.segments

        guard !micSegments.isEmpty else { return nil }

        let appSpeakers = Set(appDiarization.segments.map(\.speaker))

        var speakerOverlaps: [String: TimeInterval] = [:]

        for speaker in appSpeakers {
            let speakerSegments = appDiarization.segments.filter { $0.speaker == speaker }
            let overlap = Self.overlapDuration(
                speakerSegments: speakerSegments,
                micSegments: micSegments
            )
            speakerOverlaps[speaker] = overlap
        }

        guard let (bestSpeaker, bestOverlap) = speakerOverlaps.max(by: { $0.value < $1.value }),
              bestOverlap > 0 else {
            return nil
        }

        return bestSpeaker
    }

    /// Apply the identification: rename the local speaker to userName
    ///
    /// - Parameters:
    ///   - result: The original diarization result
    ///   - localSpeakerLabel: The speaker label to rename
    /// - Returns: Updated diarization result with the local speaker renamed
    func applyIdentification(
        to result: DiarizationResult,
        localSpeakerLabel: String
    ) -> DiarizationResult {
        var names = result.autoNames
        names[localSpeakerLabel] = userName

        return DiarizationResult(
            segments: result.segments,
            speakingTimes: result.speakingTimes,
            autoNames: names,
            embeddings: result.embeddings
        )
    }

    // MARK: - Static Utilities

    /// Calculate overlap in seconds between two sets of segments
    ///
    /// - Parameters:
    ///   - speakerSegments: Segments from one speaker in the app track
    ///   - micSegments: Segments from the mic track
    /// - Returns: Total overlapping duration in seconds
    static func overlapDuration(
        speakerSegments: [DiarizationResult.Segment],
        micSegments: [DiarizationResult.Segment]
    ) -> TimeInterval {
        var totalOverlap: TimeInterval = 0

        for speakerSeg in speakerSegments {
            for micSeg in micSegments {
                let overlapStart = max(speakerSeg.start, micSeg.start)
                let overlapEnd = min(speakerSeg.end, micSeg.end)

                if overlapEnd > overlapStart {
                    totalOverlap += overlapEnd - overlapStart
                }
            }
        }

        return totalOverlap
    }
}
