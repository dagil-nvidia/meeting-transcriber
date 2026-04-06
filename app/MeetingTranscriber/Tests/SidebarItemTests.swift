@testable import MeetingTranscriber
import XCTest

final class SidebarItemTests: XCTestCase {

    // MARK: - Enum Cases

    func testAllCasesCount() {
        XCTAssertEqual(SidebarItem.allCases.count, 5)
    }

    func testAllCasesContainsExpectedItems() {
        let cases = Set(SidebarItem.allCases)
        XCTAssertTrue(cases.contains(.live))
        XCTAssertTrue(cases.contains(.history))
        XCTAssertTrue(cases.contains(.analytics))
        XCTAssertTrue(cases.contains(.calendar))
        XCTAssertTrue(cases.contains(.settings))
    }

    // MARK: - Labels

    func testLabelNotEmpty() {
        for item in SidebarItem.allCases {
            XCTAssertFalse(item.label.isEmpty, "\(item) has empty label")
        }
    }

    func testLabelValues() {
        XCTAssertEqual(SidebarItem.live.label, "Live")
        XCTAssertEqual(SidebarItem.history.label, "History")
        XCTAssertEqual(SidebarItem.analytics.label, "Analytics")
        XCTAssertEqual(SidebarItem.calendar.label, "Calendar")
        XCTAssertEqual(SidebarItem.settings.label, "Settings")
    }

    // MARK: - Icons

    func testIconNotEmpty() {
        for item in SidebarItem.allCases {
            XCTAssertFalse(item.icon.isEmpty, "\(item) has empty icon")
        }
    }

    func testIconValues() {
        XCTAssertEqual(SidebarItem.live.icon, "waveform")
        XCTAssertEqual(SidebarItem.history.icon, "clock")
        XCTAssertEqual(SidebarItem.analytics.icon, "chart.bar")
        XCTAssertEqual(SidebarItem.calendar.icon, "calendar")
        XCTAssertEqual(SidebarItem.settings.icon, "gear")
    }

    // MARK: - Identifiable

    func testIdMatchesRawValue() {
        for item in SidebarItem.allCases {
            XCTAssertEqual(item.id, item.rawValue)
        }
    }

    // MARK: - Uniqueness

    func testRawValuesAreUnique() {
        let rawValues = SidebarItem.allCases.map(\.rawValue)
        XCTAssertEqual(Set(rawValues).count, rawValues.count, "Raw values must be unique")
    }

    func testLabelsAreUnique() {
        let labels = SidebarItem.allCases.map(\.label)
        XCTAssertEqual(Set(labels).count, labels.count, "Labels must be unique")
    }

    func testIconsAreUnique() {
        let icons = SidebarItem.allCases.map(\.icon)
        XCTAssertEqual(Set(icons).count, icons.count, "Icons must be unique")
    }
}
