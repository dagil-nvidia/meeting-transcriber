import Foundation

/// Formats attendee names as Obsidian-style wikilinks with optional roster lookup.
struct AttendeeLinker {
    /// Mapping from display names to canonical names.
    let roster: [String: String]

    /// Format a single name as a wikilink, using roster lookup if available.
    func wikilink(_ name: String) -> String {
        let canonical = roster[name] ?? name
        return "[[\(canonical)]]"
    }

    /// Format multiple names as wikilinks.
    func linkAll(_ names: [String]) -> [String] {
        names.map { wikilink($0) }
    }
}
