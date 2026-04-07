@testable import MeetingTranscriber
import SwiftUI
import XCTest

@MainActor
final class MenuBarPanelTests: XCTestCase {
    // MARK: - MenuBarPanel

    func testPanelInitialization() {
        let rect = NSRect(x: 0, y: 0, width: 320, height: 500)
        let panel = MenuBarPanel(contentRect: rect)
        XCTAssertTrue(panel.isFloatingPanel)
        XCTAssertEqual(panel.level, .statusBar)
        XCTAssertFalse(panel.isOpaque)
        XCTAssertTrue(panel.hasShadow)
        XCTAssertTrue(panel.hidesOnDeactivate)
    }

    func testPanelCanBecomeKey() {
        let rect = NSRect(x: 0, y: 0, width: 320, height: 500)
        let panel = MenuBarPanel(contentRect: rect)
        XCTAssertTrue(panel.canBecomeKey)
    }

    func testPanelContentViewHasRoundedCorners() {
        let rect = NSRect(x: 0, y: 0, width: 320, height: 500)
        let panel = MenuBarPanel(contentRect: rect)
        XCTAssertEqual(
            panel.contentView?.layer?.cornerRadius,
            DesignSystem.CornerRadius.lg
        )
    }

    func testPanelIsNotMovableByBackground() {
        let rect = NSRect(x: 0, y: 0, width: 320, height: 500)
        let panel = MenuBarPanel(contentRect: rect)
        XCTAssertFalse(panel.isMovableByWindowBackground)
    }

    func testPanelBackgroundIsClear() {
        let rect = NSRect(x: 0, y: 0, width: 320, height: 500)
        let panel = MenuBarPanel(contentRect: rect)
        XCTAssertEqual(panel.backgroundColor, .clear)
    }

    // MARK: - MenuBarController

    func testMenuBarControllerSetup() {
        let controller = MenuBarController()
        let icon = NSImage(systemSymbolName: "waveform", accessibilityDescription: nil)!
        let content = AnyView(Text("Test"))
        controller.setUp(icon: icon, content: content)
        XCTAssertFalse(controller.isPanelVisible)
    }

    func testMenuBarControllerUpdateIcon() {
        let controller = MenuBarController()
        let icon = NSImage(systemSymbolName: "waveform", accessibilityDescription: nil)!
        let content = AnyView(Text("Test"))
        controller.setUp(icon: icon, content: content)

        let newIcon = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: nil)!
        controller.updateIcon(newIcon)
        // No crash = pass (we can't inspect the status item button in tests)
    }
}
