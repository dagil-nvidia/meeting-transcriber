import Foundation

/// Environment variables passed to post-processing shell commands.
struct PostProcessingEnvironment {
    let protocolPath: String
    let transcriptPath: String?
    let jsonPath: String?
    let meetingTitle: String
    let meetingDate: String
    let speakers: String
}

/// Execute shell commands after meeting processing for integration with external tools.
enum PostProcessingHook {
    /// Execute a shell command with meeting environment variables.
    /// - Returns: A tuple containing exit code, stdout, and stderr.
    @discardableResult
    static func execute(
        command: String,
        environment: PostProcessingEnvironment
    ) throws -> (exitCode: Int32, stdout: String, stderr: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = ["-c", command]

        var env = ProcessInfo.processInfo.environment
        env["MT_PROTOCOL_PATH"] = environment.protocolPath
        env["MT_TRANSCRIPT_PATH"] = environment.transcriptPath ?? ""
        env["MT_JSON_PATH"] = environment.jsonPath ?? ""
        env["MT_MEETING_TITLE"] = environment.meetingTitle
        env["MT_MEETING_DATE"] = environment.meetingDate
        env["MT_SPEAKERS"] = environment.speakers
        process.environment = env

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        try process.run()
        process.waitUntilExit()

        let stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
        let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()

        return (
            exitCode: process.terminationStatus,
            stdout: String(data: stdoutData, encoding: .utf8) ?? "",
            stderr: String(data: stderrData, encoding: .utf8) ?? ""
        )
    }
}
