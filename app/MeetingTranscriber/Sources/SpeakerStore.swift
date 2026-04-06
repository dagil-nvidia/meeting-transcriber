import Foundation

/// Errors that can occur during speaker store operations
enum SpeakerStoreError: Error, LocalizedError {
    case speakerNotFound(String)
    case encodingFailed
    case decodingFailed(Error)

    var errorDescription: String? {
        switch self {
        case .speakerNotFound(let name):
            "Speaker not found: \(name)"
        case .encodingFailed:
            "Failed to encode speakers"
        case .decodingFailed(let error):
            "Failed to decode speakers: \(error.localizedDescription)"
        }
    }
}

/// High-level manager for speaker CRUD operations
class SpeakerStore {
    // MARK: - Properties

    let dbPath: URL
    private(set) var speakers: [StoredSpeaker]

    // MARK: - Computed Properties

    /// All speaker names sorted alphabetically
    var sortedNames: [String] {
        speakers.map(\.name).sorted()
    }

    // MARK: - Initialization

    init(dbPath: URL? = nil) {
        self.dbPath = dbPath ?? AppPaths.speakersDB
        self.speakers = []
    }

    // MARK: - Load/Save

    /// Load speakers from the JSON file
    func load() throws {
        guard FileManager.default.fileExists(atPath: dbPath.path) else {
            speakers = []
            return
        }

        let data = try Data(contentsOf: dbPath)
        guard !data.isEmpty else {
            speakers = []
            return
        }

        do {
            speakers = try JSONDecoder().decode([StoredSpeaker].self, from: data)
        } catch {
            throw SpeakerStoreError.decodingFailed(error)
        }
    }

    /// Save speakers to the JSON file
    func save() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        guard let data = try? encoder.encode(speakers) else {
            throw SpeakerStoreError.encodingFailed
        }

        try data.write(to: dbPath, options: .atomic)
    }

    // MARK: - CRUD Operations

    /// Delete a speaker by name
    func deleteSpeaker(named name: String) {
        speakers.removeAll { $0.name == name }
    }

    /// Merge two speakers: combine embeddings, keep the first name
    func mergeSpeakers(name1: String, name2: String) throws {
        guard let idx1 = speakers.firstIndex(where: { $0.name == name1 }) else {
            throw SpeakerStoreError.speakerNotFound(name1)
        }
        guard let idx2 = speakers.firstIndex(where: { $0.name == name2 }) else {
            throw SpeakerStoreError.speakerNotFound(name2)
        }

        let speaker1 = speakers[idx1]
        let speaker2 = speakers[idx2]

        let mergedEmbeddings = speaker1.embeddings + speaker2.embeddings
        let merged = StoredSpeaker(name: name1, embeddings: mergedEmbeddings)

        speakers.remove(at: max(idx1, idx2))
        speakers.remove(at: min(idx1, idx2))
        speakers.append(merged)
    }

    // MARK: - Embedding Operations

    /// Get the count of embeddings for a speaker
    func embeddingCount(for name: String) -> Int {
        speakers.first(where: { $0.name == name })?.embeddings.count ?? 0
    }

    /// Calculate the average embedding for a speaker
    func averageEmbedding(for name: String) -> [Float]? {
        guard let speaker = speakers.first(where: { $0.name == name }),
              !speaker.embeddings.isEmpty else {
            return nil
        }

        let count = Float(speaker.embeddings.count)
        let dimensions = speaker.embeddings[0].count

        var avg = [Float](repeating: 0, count: dimensions)
        for embedding in speaker.embeddings {
            for (i, value) in embedding.enumerated() {
                avg[i] += value
            }
        }

        return avg.map { $0 / count }
    }

    /// Preview merge: return cosine distance between two speakers' average embeddings
    func mergePreview(name1: String, name2: String) -> Float? {
        guard let avg1 = averageEmbedding(for: name1),
              let avg2 = averageEmbedding(for: name2) else {
            return nil
        }
        return Self.cosineDistance(avg1, avg2)
    }

    // MARK: - Static Utilities

    /// Cosine distance between two vectors (0 = identical, 2 = opposite)
    static func cosineDistance(_ a: [Float], _ b: [Float]) -> Float {
        guard a.count == b.count, !a.isEmpty else { return 2.0 }

        var dotProduct: Float = 0
        var normA: Float = 0
        var normB: Float = 0

        for i in 0..<a.count {
            dotProduct += a[i] * b[i]
            normA += a[i] * a[i]
            normB += b[i] * b[i]
        }

        let denominator = sqrt(normA) * sqrt(normB)
        guard denominator > 0 else { return 2.0 }

        let cosineSimilarity = dotProduct / denominator
        return 1.0 - cosineSimilarity
    }
}
