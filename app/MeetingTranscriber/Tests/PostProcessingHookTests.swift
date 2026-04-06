import XCTest
@testable import MeetingTranscriber

final class PostProcessingHookTests: XCTestCase {
    private let testEnv = PostProcessingEnvironment(
        protocolPath: "/tmp/test_protocol.md",
        transcriptPath: "/tmp/test_transcript.txt",
        jsonPath: "/tmp/test_sidecar.json",
        meetingTitle: "Test Meeting",
        meetingDate: "2026-04-06",
        speakers: "Alice,Bob"
    )

    func testExecuteEchoCommand() throws {
        let result = try PostProcessingHook.execute(
            command: "echo hello",
            environment: testEnv
        )
        XCTAssertEqual(result.exitCode, 0)
        XCTAssertEqual(result.stdout.trimmingCharacters(in: .whitespacesAndNewlines), "hello")
    }

    func testEnvironmentVariablesAreSet() throws {
        let result = try PostProcessingHook.execute(
            command: "echo $MT_MEETING_TITLE",
            environment: testEnv
        )
        XCTAssertEqual(result.stdout.trimmingCharacters(in: .whitespacesAndNewlines), "Test Meeting")
    }

    func testProtocolPathVariable() throws {
        let result = try PostProcessingHook.execute(
            command: "echo $MT_PROTOCOL_PATH",
            environment: testEnv
        )
        XCTAssertEqual(result.stdout.trimmingCharacters(in: .whitespacesAndNewlines), "/tmp/test_protocol.md")
    }

    func testTranscriptPathVariable() throws {
        let result = try PostProcessingHook.execute(
            command: "echo $MT_TRANSCRIPT_PATH",
            environment: testEnv
        )
        XCTAssertEqual(result.stdout.trimmingCharacters(in: .whitespacesAndNewlines), "/tmp/test_transcript.txt")
    }

    func testJsonPathVariable() throws {
        let result = try PostProcessingHook.execute(
            command: "echo $MT_JSON_PATH",
            environment: testEnv
        )
        XCTAssertEqual(result.stdout.trimmingCharacters(in: .whitespacesAndNewlines), "/tmp/test_sidecar.json")
    }

    func testMeetingDateVariable() throws {
        let result = try PostProcessingHook.execute(
            command: "echo $MT_MEETING_DATE",
            environment: testEnv
        )
        XCTAssertEqual(result.stdout.trimmingCharacters(in: .whitespacesAndNewlines), "2026-04-06")
    }

    func testSpeakersVariable() throws {
        let result = try PostProcessingHook.execute(
            command: "echo $MT_SPEAKERS",
            environment: testEnv
        )
        XCTAssertEqual(result.stdout.trimmingCharacters(in: .whitespacesAndNewlines), "Alice,Bob")
    }

    func testFailingCommandReturnsNonZero() throws {
        let result = try PostProcessingHook.execute(
            command: "exit 1",
            environment: testEnv
        )
        XCTAssertEqual(result.exitCode, 1)
    }

    func testFailingCommandWithExitCode42() throws {
        let result = try PostProcessingHook.execute(
            command: "exit 42",
            environment: testEnv
        )
        XCTAssertEqual(result.exitCode, 42)
    }

    func testStderrCapture() throws {
        let result = try PostProcessingHook.execute(
            command: "echo error >&2",
            environment: testEnv
        )
        XCTAssertEqual(result.exitCode, 0)
        XCTAssertEqual(result.stderr.trimmingCharacters(in: .whitespacesAndNewlines), "error")
    }

    func testMultilineOutput() throws {
        let result = try PostProcessingHook.execute(
            command: "echo line1; echo line2",
            environment: testEnv
        )
        XCTAssertEqual(result.exitCode, 0)
        let lines = result.stdout.split(separator: "\n").map(String.init)
        XCTAssertEqual(lines, ["line1", "line2"])
    }

    func testEnvironmentWithNilPaths() throws {
        let envWithNils = PostProcessingEnvironment(
            protocolPath: "/tmp/protocol.md",
            transcriptPath: nil,
            jsonPath: nil,
            meetingTitle: "Meeting",
            meetingDate: "2026-04-06",
            speakers: "Dan"
        )

        let result = try PostProcessingHook.execute(
            command: "echo transcript=$MT_TRANSCRIPT_PATH json=$MT_JSON_PATH",
            environment: envWithNils
        )
        XCTAssertEqual(result.exitCode, 0)
        XCTAssertEqual(result.stdout.trimmingCharacters(in: .whitespacesAndNewlines), "transcript= json=")
    }

    func testCommandWithSpacesInValues() throws {
        let envWithSpaces = PostProcessingEnvironment(
            protocolPath: "/tmp/my protocol file.md",
            transcriptPath: nil,
            jsonPath: nil,
            meetingTitle: "My Important Meeting",
            meetingDate: "2026-04-06",
            speakers: "Alice Smith,Bob Jones"
        )

        let result = try PostProcessingHook.execute(
            command: "echo \"$MT_MEETING_TITLE\"",
            environment: envWithSpaces
        )
        XCTAssertEqual(result.stdout.trimmingCharacters(in: .whitespacesAndNewlines), "My Important Meeting")
    }
}
