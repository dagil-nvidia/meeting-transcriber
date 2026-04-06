import XCTest
@testable import MeetingTranscriber

final class AttendeeLinkerTests: XCTestCase {
    // MARK: - Basic Wikilink Formatting

    func testWikilinkFormatsName() {
        let linker = AttendeeLinker(roster: [:])
        XCTAssertEqual(linker.wikilink("Alice"), "[[Alice]]")
    }

    func testWikilinkFormatsNameWithSpaces() {
        let linker = AttendeeLinker(roster: [:])
        XCTAssertEqual(linker.wikilink("Alice Smith"), "[[Alice Smith]]")
    }

    // MARK: - Roster Lookup

    func testWikilinkUsesRosterLookup() {
        let roster = ["Alice": "Alice Smith"]
        let linker = AttendeeLinker(roster: roster)
        XCTAssertEqual(linker.wikilink("Alice"), "[[Alice Smith]]")
    }

    func testWikilinkFallsBackForUnknownName() {
        let roster = ["Alice": "Alice Smith"]
        let linker = AttendeeLinker(roster: roster)
        XCTAssertEqual(linker.wikilink("Bob"), "[[Bob]]")
    }

    func testWikilinkWithEmptyRoster() {
        let linker = AttendeeLinker(roster: [:])
        XCTAssertEqual(linker.wikilink("Charlie"), "[[Charlie]]")
    }

    // MARK: - Link All

    func testLinkAllEmptyArray() {
        let linker = AttendeeLinker(roster: [:])
        XCTAssertEqual(linker.linkAll([]), [])
    }

    func testLinkAllSingleName() {
        let linker = AttendeeLinker(roster: [:])
        XCTAssertEqual(linker.linkAll(["Alice"]), ["[[Alice]]"])
    }

    func testLinkAllMultipleNames() {
        let linker = AttendeeLinker(roster: [:])
        let result = linker.linkAll(["Alice", "Bob", "Charlie"])
        XCTAssertEqual(result, ["[[Alice]]", "[[Bob]]", "[[Charlie]]"])
    }

    func testLinkAllWithRosterLookup() {
        let roster = [
            "Alice": "Alice Johnson",
            "Bob": "Robert Smith",
        ]
        let linker = AttendeeLinker(roster: roster)
        let result = linker.linkAll(["Alice", "Bob", "Charlie"])
        XCTAssertEqual(result, ["[[Alice Johnson]]", "[[Robert Smith]]", "[[Charlie]]"])
    }

    // MARK: - Edge Cases

    func testWikilinkWithSpecialCharacters() {
        let linker = AttendeeLinker(roster: [:])
        XCTAssertEqual(linker.wikilink("O'Brien"), "[[O'Brien]]")
    }

    func testWikilinkWithEmptyString() {
        let linker = AttendeeLinker(roster: [:])
        XCTAssertEqual(linker.wikilink(""), "[[]]")
    }

    func testRosterWithMultipleEntries() {
        let roster = [
            "Dan": "Daniel Gil",
            "Chris": "Christina Young",
            "Fred": "Frederic Maurel",
        ]
        let linker = AttendeeLinker(roster: roster)

        XCTAssertEqual(linker.wikilink("Dan"), "[[Daniel Gil]]")
        XCTAssertEqual(linker.wikilink("Chris"), "[[Christina Young]]")
        XCTAssertEqual(linker.wikilink("Fred"), "[[Frederic Maurel]]")
        XCTAssertEqual(linker.wikilink("Unknown"), "[[Unknown]]")
    }

    // MARK: - Formatted String Generation

    func testFormattedAttendeesString() {
        let linker = AttendeeLinker(roster: [:])
        let names = ["Alice", "Bob"]
        let result = linker.linkAll(names).joined(separator: ", ")
        XCTAssertEqual(result, "[[Alice]], [[Bob]]")
    }
}
