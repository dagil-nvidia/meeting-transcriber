@testable import MeetingTranscriber
import XCTest

final class CalendarBridgeTests: XCTestCase {
    private var tmpDir: URL!
    private var jsonPath: URL!
    private let iso = ISO8601DateFormatter()

    override func setUp() {
        tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("calendar_\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        jsonPath = tmpDir.appendingPathComponent("upcoming.json")
        iso.formatOptions = [.withInternetDateTime]
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tmpDir)
    }

    private func writeEvents(_ json: String) {
        try! json.write(to: jsonPath, atomically: true, encoding: .utf8)
    }

    // MARK: - Load Tests

    func testLoadUpcomingEvents() throws {
        writeEvents("""
        [{"id":"1","title":"Standup","start":"2026-04-06T10:00:00-07:00","end":"2026-04-06T10:15:00-07:00","attendees":["Alice","Bob"],"teams_link":null,"is_recurring":true,"series":"Standup"}]
        """)

        let bridge = CalendarBridge(filePath: jsonPath)
        let events = try bridge.loadUpcomingEvents()

        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].title, "Standup")
        XCTAssertEqual(events[0].attendees, ["Alice", "Bob"])
        XCTAssertTrue(events[0].isRecurring)
        XCTAssertEqual(events[0].series, "Standup")
    }

    func testLoadEventsWithTeamsLink() throws {
        writeEvents("""
        [{"id":"1","title":"Meeting","start":"2026-04-06T10:00:00Z","end":"2026-04-06T11:00:00Z","attendees":[],"teams_link":"https://teams.microsoft.com/l/meetup-join/xxx","is_recurring":false,"series":null}]
        """)

        let bridge = CalendarBridge(filePath: jsonPath)
        let events = try bridge.loadUpcomingEvents()

        XCTAssertEqual(events[0].teamsLink, "https://teams.microsoft.com/l/meetup-join/xxx")
    }

    func testEmptyFileReturnsEmptyArray() throws {
        let bridge = CalendarBridge(filePath: jsonPath)
        let events = try bridge.loadUpcomingEvents()
        XCTAssertEqual(events.count, 0)
    }

    func testMissingFileReturnsEmptyArray() throws {
        let bridge = CalendarBridge(filePath: tmpDir.appendingPathComponent("nonexistent.json"))
        let events = try bridge.loadUpcomingEvents()
        XCTAssertEqual(events.count, 0)
    }

    func testLoadMultipleEvents() throws {
        writeEvents("""
        [
            {"id":"1","title":"Meeting 1","start":"2026-04-06T10:00:00Z","end":"2026-04-06T11:00:00Z","attendees":["Alice"],"teams_link":null,"is_recurring":false,"series":null},
            {"id":"2","title":"Meeting 2","start":"2026-04-06T14:00:00Z","end":"2026-04-06T15:00:00Z","attendees":["Bob"],"teams_link":null,"is_recurring":false,"series":null}
        ]
        """)

        let bridge = CalendarBridge(filePath: jsonPath)
        let events = try bridge.loadUpcomingEvents()

        XCTAssertEqual(events.count, 2)
        XCTAssertEqual(events[0].title, "Meeting 1")
        XCTAssertEqual(events[1].title, "Meeting 2")
    }

    // MARK: - Next Event Tests

    func testNextEvent() throws {
        let now = Date()
        let future = now.addingTimeInterval(600)

        writeEvents("""
        [{"id":"1","title":"Meeting","start":"\(iso.string(from: future))","end":"\(iso.string(from: future.addingTimeInterval(3600)))","attendees":["Alice"],"teams_link":null,"is_recurring":false,"series":null}]
        """)

        let bridge = CalendarBridge(filePath: jsonPath)
        let next = bridge.nextEvent(after: now)

        XCTAssertEqual(next?.title, "Meeting")
    }

    func testNextEventSkipsPast() throws {
        let now = Date()
        let past = now.addingTimeInterval(-600)
        let future = now.addingTimeInterval(600)

        writeEvents("""
        [
            {"id":"1","title":"Past","start":"\(iso.string(from: past))","end":"\(iso.string(from: past.addingTimeInterval(300)))","attendees":[],"teams_link":null,"is_recurring":false,"series":null},
            {"id":"2","title":"Future","start":"\(iso.string(from: future))","end":"\(iso.string(from: future.addingTimeInterval(3600)))","attendees":[],"teams_link":null,"is_recurring":false,"series":null}
        ]
        """)

        let bridge = CalendarBridge(filePath: jsonPath)
        let next = bridge.nextEvent(after: now)

        XCTAssertEqual(next?.title, "Future")
    }

    func testNextEventReturnsEarliest() throws {
        let now = Date()
        let later = now.addingTimeInterval(7200)
        let sooner = now.addingTimeInterval(600)

        writeEvents("""
        [
            {"id":"1","title":"Later","start":"\(iso.string(from: later))","end":"\(iso.string(from: later.addingTimeInterval(3600)))","attendees":[],"teams_link":null,"is_recurring":false,"series":null},
            {"id":"2","title":"Sooner","start":"\(iso.string(from: sooner))","end":"\(iso.string(from: sooner.addingTimeInterval(3600)))","attendees":[],"teams_link":null,"is_recurring":false,"series":null}
        ]
        """)

        let bridge = CalendarBridge(filePath: jsonPath)
        let next = bridge.nextEvent(after: now)

        XCTAssertEqual(next?.title, "Sooner")
    }

    func testNextEventReturnsNilWhenEmpty() throws {
        let bridge = CalendarBridge(filePath: jsonPath)
        let next = bridge.nextEvent()
        XCTAssertNil(next)
    }

    // MARK: - Current Event Tests

    func testCurrentEvent() throws {
        let now = Date()
        let start = now.addingTimeInterval(-300)
        let end = now.addingTimeInterval(300)

        writeEvents("""
        [{"id":"1","title":"Current","start":"\(iso.string(from: start))","end":"\(iso.string(from: end))","attendees":[],"teams_link":null,"is_recurring":false,"series":null}]
        """)

        let bridge = CalendarBridge(filePath: jsonPath)
        let current = bridge.currentEvent(at: now)

        XCTAssertEqual(current?.title, "Current")
    }

    func testCurrentEventReturnsNilWhenNotInMeeting() throws {
        let now = Date()
        let future = now.addingTimeInterval(600)

        writeEvents("""
        [{"id":"1","title":"Future","start":"\(iso.string(from: future))","end":"\(iso.string(from: future.addingTimeInterval(3600)))","attendees":[],"teams_link":null,"is_recurring":false,"series":null}]
        """)

        let bridge = CalendarBridge(filePath: jsonPath)
        let current = bridge.currentEvent(at: now)

        XCTAssertNil(current)
    }

    // MARK: - Minutes Until Next Tests

    func testMinutesUntilNext() throws {
        let now = Date()
        let future = now.addingTimeInterval(300)

        writeEvents("""
        [{"id":"1","title":"Meeting","start":"\(iso.string(from: future))","end":"\(iso.string(from: future.addingTimeInterval(3600)))","attendees":[],"teams_link":null,"is_recurring":false,"series":null}]
        """)

        let bridge = CalendarBridge(filePath: jsonPath)
        let minutes = bridge.minutesUntilNext(from: now)

        XCTAssertEqual(minutes, 5)
    }

    func testMinutesUntilNextReturnsNilWhenEmpty() throws {
        let bridge = CalendarBridge(filePath: jsonPath)
        let minutes = bridge.minutesUntilNext()
        XCTAssertNil(minutes)
    }

    // MARK: - Attendees Tests

    func testAttendeesForUpcoming() throws {
        let now = Date()
        let soon = now.addingTimeInterval(600)
        let later = now.addingTimeInterval(7200)

        writeEvents("""
        [
            {"id":"1","title":"Soon","start":"\(iso.string(from: soon))","end":"\(iso.string(from: soon.addingTimeInterval(3600)))","attendees":["Alice","Bob"],"teams_link":null,"is_recurring":false,"series":null},
            {"id":"2","title":"Later","start":"\(iso.string(from: later))","end":"\(iso.string(from: later.addingTimeInterval(3600)))","attendees":["Charlie"],"teams_link":null,"is_recurring":false,"series":null}
        ]
        """)

        let bridge = CalendarBridge(filePath: jsonPath)
        let attendees = bridge.attendeesForUpcoming(within: 30, from: now)

        XCTAssertEqual(attendees, ["Alice", "Bob"])
    }

    func testAttendeesForUpcomingMultipleMeetings() throws {
        let now = Date()
        let soon1 = now.addingTimeInterval(300)
        let soon2 = now.addingTimeInterval(600)

        writeEvents("""
        [
            {"id":"1","title":"Meeting 1","start":"\(iso.string(from: soon1))","end":"\(iso.string(from: soon1.addingTimeInterval(3600)))","attendees":["Alice"],"teams_link":null,"is_recurring":false,"series":null},
            {"id":"2","title":"Meeting 2","start":"\(iso.string(from: soon2))","end":"\(iso.string(from: soon2.addingTimeInterval(3600)))","attendees":["Bob"],"teams_link":null,"is_recurring":false,"series":null}
        ]
        """)

        let bridge = CalendarBridge(filePath: jsonPath)
        let attendees = bridge.attendeesForUpcoming(within: 30, from: now)

        XCTAssertEqual(attendees, ["Alice", "Bob"])
    }

    func testAttendeesForUpcomingEmptyWhenNoMeetings() throws {
        let bridge = CalendarBridge(filePath: jsonPath)
        let attendees = bridge.attendeesForUpcoming()
        XCTAssertEqual(attendees, [])
    }
}
