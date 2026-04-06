import Foundation

/// Store for custom vocabulary terms used in transcription
public class VocabularyStore {

    /// Path to the vocabulary file
    public let filePath: URL

    /// Current list of vocabulary terms
    public private(set) var terms: [String] = []

    /// Create a vocabulary store
    /// - Parameter filePath: Path to the vocabulary file (one term per line)
    public init(filePath: URL) {
        self.filePath = filePath
    }

    /// Load vocabulary from file
    public func load() throws {
        let content = try String(contentsOf: filePath, encoding: .utf8)
        terms = content
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// Save vocabulary to file
    public func save() throws {
        let content = terms.joined(separator: "\n")
        try content.write(to: filePath, atomically: true, encoding: .utf8)
    }

    /// Add a term to the vocabulary
    public func add(_ term: String) {
        let trimmed = term.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !terms.contains(trimmed) else { return }
        terms.append(trimmed)
    }

    /// Remove a term from the vocabulary
    public func remove(_ term: String) {
        terms.removeAll { $0 == term }
    }

    /// Import terms from another file
    public func importFromFile(_ path: URL) throws {
        let content = try String(contentsOf: path, encoding: .utf8)
        let newTerms = content
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        for term in newTerms {
            add(term)
        }
    }
}
