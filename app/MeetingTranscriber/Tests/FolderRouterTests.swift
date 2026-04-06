import XCTest
@testable import MeetingTranscriber

final class FolderRouterTests: XCTestCase {
    private let testConfig = FolderRoutingConfig(
        routes: [
            FolderRoute(keywords: ["Execution Meeting", "Execution Call"], folder: "Meetings/Execution"),
            FolderRoute(keywords: ["QA testing", "QA sync"], folder: "Meetings/QA"),
            FolderRoute(keywords: ["TPM Weekly"], folder: "Meetings/TPM"),
        ],
        defaultFolder: "Meetings"
    )

    func testRouteMatchesKeyword() {
        let router = FolderRouter(config: testConfig)
        XCTAssertEqual(router.route(title: "Dynamo Execution Meeting"), "Meetings/Execution")
    }

    func testRouteIsCaseInsensitive() {
        let router = FolderRouter(config: testConfig)
        XCTAssertEqual(router.route(title: "dynamo execution meeting"), "Meetings/Execution")
    }

    func testRouteReturnsDefaultForNoMatch() {
        let router = FolderRouter(config: testConfig)
        XCTAssertEqual(router.route(title: "Random 1:1"), "Meetings")
    }

    func testRouteMatchesFirstKeyword() {
        let router = FolderRouter(config: testConfig)
        XCTAssertEqual(router.route(title: "Execution Call about QA testing"), "Meetings/Execution")
    }

    func testRouteMatchesPartialKeyword() {
        let router = FolderRouter(config: testConfig)
        XCTAssertEqual(router.route(title: "Weekly QA sync standup"), "Meetings/QA")
    }

    func testResolveCreatesDirectory() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("router_\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let router = FolderRouter(config: testConfig)
        let path = router.resolve(
            baseDir: tmpDir,
            title: "QA sync meeting",
            filename: "2026-04-06 QA Sync.md"
        )
        XCTAssertTrue(path.path.contains("Meetings/QA"))
        XCTAssertTrue(FileManager.default.fileExists(atPath: path.deletingLastPathComponent().path))
    }

    func testResolveReturnsCorrectFilename() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("router_\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let router = FolderRouter(config: testConfig)
        let path = router.resolve(
            baseDir: tmpDir,
            title: "TPM Weekly",
            filename: "2026-04-06 TPM Weekly.md"
        )
        XCTAssertEqual(path.lastPathComponent, "2026-04-06 TPM Weekly.md")
        XCTAssertTrue(path.path.contains("Meetings/TPM"))
    }

    func testLoadConfigFromFile() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("router_config_\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let configPath = tmpDir.appendingPathComponent("routing.json")
        let json = """
        {"routes":[{"keywords":["Test"],"folder":"TestFolder"}],"default_folder":"Default"}
        """
        try json.write(to: configPath, atomically: true, encoding: .utf8)

        let router = try FolderRouter(configPath: configPath)
        XCTAssertEqual(router.route(title: "Test Meeting"), "TestFolder")
        XCTAssertEqual(router.route(title: "Other Meeting"), "Default")
    }

    func testLoadConfigFromFileWithMultipleRoutes() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("router_config_\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let configPath = tmpDir.appendingPathComponent("routing.json")
        let json = """
        {
            "routes": [
                {"keywords": ["standup", "daily"], "folder": "Meetings/Standup"},
                {"keywords": ["retro", "retrospective"], "folder": "Meetings/Retro"}
            ],
            "default_folder": "Meetings/Other"
        }
        """
        try json.write(to: configPath, atomically: true, encoding: .utf8)

        let router = try FolderRouter(configPath: configPath)
        XCTAssertEqual(router.route(title: "Daily Standup"), "Meetings/Standup")
        XCTAssertEqual(router.route(title: "Sprint Retrospective"), "Meetings/Retro")
        XCTAssertEqual(router.route(title: "Planning Session"), "Meetings/Other")
    }

    func testEmptyRoutesUsesDefault() {
        let emptyConfig = FolderRoutingConfig(routes: [], defaultFolder: "Archive")
        let router = FolderRouter(config: emptyConfig)
        XCTAssertEqual(router.route(title: "Any Meeting"), "Archive")
    }
}
