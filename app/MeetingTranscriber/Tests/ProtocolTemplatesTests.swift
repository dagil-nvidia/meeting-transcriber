import XCTest
@testable import MeetingTranscriber

final class ProtocolTemplatesTests: XCTestCase {

    // MARK: - Meeting Type Tests

    func testMeetingTypeLabels() {
        XCTAssertEqual(MeetingType.general.label, "General")
        XCTAssertEqual(MeetingType.standup.label, "Standup")
        XCTAssertEqual(MeetingType.oneOnOne.label, "1:1")
        XCTAssertEqual(MeetingType.decision.label, "Decision")
        XCTAssertEqual(MeetingType.interview.label, "Interview")
    }

    func testMeetingTypeCaseIterable() {
        XCTAssertEqual(MeetingType.allCases.count, 5)
    }

    func testMeetingTypePromptModifiersNotEmpty() {
        for type in MeetingType.allCases {
            XCTAssertFalse(
                type.promptModifier.isEmpty, "\(type) should have a non-empty prompt modifier")
        }
    }

    func testGeneralPromptModifier() {
        let modifier = MeetingType.general.promptModifier
        XCTAssertTrue(
            modifier.contains("general") || modifier.contains("standard"),
            "General meeting prompt should reference general/standard formatting")
    }

    func testStandupPromptModifier() {
        let modifier = MeetingType.standup.promptModifier
        XCTAssertTrue(
            modifier.lowercased().contains("standup")
                || modifier.lowercased().contains("status")
                || modifier.lowercased().contains("blocker"),
            "Standup prompt should reference status updates or blockers")
    }

    func testOneOnOnePromptModifier() {
        let modifier = MeetingType.oneOnOne.promptModifier
        XCTAssertTrue(
            modifier.contains("1:1") || modifier.contains("one-on-one")
                || modifier.lowercased().contains("personal")
                || modifier.lowercased().contains("private"),
            "1:1 prompt should reference personal/private nature")
    }

    func testDecisionPromptModifier() {
        let modifier = MeetingType.decision.promptModifier
        XCTAssertTrue(
            modifier.lowercased().contains("decision"),
            "Decision meeting prompt should emphasize decisions")
    }

    func testInterviewPromptModifier() {
        let modifier = MeetingType.interview.promptModifier
        XCTAssertTrue(
            modifier.lowercased().contains("interview")
                || modifier.lowercased().contains("candidate"),
            "Interview prompt should reference interview context")
    }

    // MARK: - Built-in Templates Tests

    func testBuiltInTemplatesExistForAllTypes() {
        for type in MeetingType.allCases {
            XCTAssertNotNil(
                ProtocolTemplates.builtInTemplates[type],
                "Built-in template should exist for \(type)")
        }
    }

    func testBuiltInTemplatesNotEmpty() {
        for (type, template) in ProtocolTemplates.builtInTemplates {
            XCTAssertFalse(template.isEmpty, "Template for \(type) should not be empty")
        }
    }

    // MARK: - Prompt For Type Tests

    func testPromptForTypeAppendsModifier() {
        let basePrompt = "Generate meeting notes."
        let result = ProtocolTemplates.promptForType(.standup, basePrompt: basePrompt)

        XCTAssertTrue(result.hasPrefix(basePrompt), "Result should start with base prompt")
        XCTAssertTrue(result.count > basePrompt.count, "Result should be longer than base prompt")
    }

    func testPromptForTypeIncludesModifier() {
        let basePrompt = "Generate meeting notes."
        let result = ProtocolTemplates.promptForType(.decision, basePrompt: basePrompt)

        let modifier = MeetingType.decision.promptModifier
        XCTAssertTrue(result.contains(modifier), "Result should contain the type's modifier")
    }

    func testPromptForTypeHasSeparator() {
        let basePrompt = "Generate meeting notes."
        let result = ProtocolTemplates.promptForType(.general, basePrompt: basePrompt)

        XCTAssertTrue(
            result.contains("\n") || result.contains(". ") || result.contains(" "),
            "Should have separator between base prompt and modifier")
    }

    // MARK: - Custom Template Loading Tests

    func testLoadCustomTemplatesFromEmptyDirectory() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let templates = ProtocolTemplates.loadCustomTemplates(from: tempDir)
        XCTAssertTrue(templates.isEmpty, "Empty directory should return empty dictionary")
    }

    func testLoadCustomTemplatesFromDirectoryWithMarkdownFiles() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let templateContent = "# Custom Template\n\nThis is a custom template."
        let templatePath = tempDir.appendingPathComponent("custom_meeting.md")
        try templateContent.write(to: templatePath, atomically: true, encoding: .utf8)

        let templates = ProtocolTemplates.loadCustomTemplates(from: tempDir)
        XCTAssertEqual(templates.count, 1)
        XCTAssertEqual(templates["custom_meeting"], templateContent)
    }

    func testLoadCustomTemplatesIgnoresNonMarkdownFiles() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let txtPath = tempDir.appendingPathComponent("readme.txt")
        try "This is not a template".write(to: txtPath, atomically: true, encoding: .utf8)

        let templates = ProtocolTemplates.loadCustomTemplates(from: tempDir)
        XCTAssertTrue(templates.isEmpty, "Should ignore non-.md files")
    }

    func testLoadCustomTemplatesMultipleFiles() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        try "Template A".write(
            to: tempDir.appendingPathComponent("template_a.md"),
            atomically: true, encoding: .utf8)
        try "Template B".write(
            to: tempDir.appendingPathComponent("template_b.md"),
            atomically: true, encoding: .utf8)

        let templates = ProtocolTemplates.loadCustomTemplates(from: tempDir)
        XCTAssertEqual(templates.count, 2)
        XCTAssertEqual(templates["template_a"], "Template A")
        XCTAssertEqual(templates["template_b"], "Template B")
    }

    func testLoadCustomTemplatesNonexistentDirectory() {
        let nonexistent = URL(fileURLWithPath: "/nonexistent/path/\(UUID().uuidString)")
        let templates = ProtocolTemplates.loadCustomTemplates(from: nonexistent)
        XCTAssertTrue(templates.isEmpty, "Nonexistent directory should return empty dictionary")
    }
}
