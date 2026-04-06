@testable import MeetingTranscriber
import XCTest

final class DesignSystemTests: XCTestCase {

    // MARK: - Spacing Tests

    func testSpacingValuesArePositive() {
        XCTAssertGreaterThan(DesignSystem.Spacing.xxs, 0)
        XCTAssertGreaterThan(DesignSystem.Spacing.xs, 0)
        XCTAssertGreaterThan(DesignSystem.Spacing.sm, 0)
        XCTAssertGreaterThan(DesignSystem.Spacing.md, 0)
        XCTAssertGreaterThan(DesignSystem.Spacing.lg, 0)
        XCTAssertGreaterThan(DesignSystem.Spacing.xl, 0)
        XCTAssertGreaterThan(DesignSystem.Spacing.xxl, 0)
    }

    func testSpacingValuesAreOrdered() {
        XCTAssertLessThan(DesignSystem.Spacing.xxs, DesignSystem.Spacing.xs)
        XCTAssertLessThan(DesignSystem.Spacing.xs, DesignSystem.Spacing.sm)
        XCTAssertLessThan(DesignSystem.Spacing.sm, DesignSystem.Spacing.md)
        XCTAssertLessThan(DesignSystem.Spacing.md, DesignSystem.Spacing.lg)
        XCTAssertLessThan(DesignSystem.Spacing.lg, DesignSystem.Spacing.xl)
        XCTAssertLessThan(DesignSystem.Spacing.xl, DesignSystem.Spacing.xxl)
    }

    // MARK: - Corner Radius Tests

    func testCornerRadiusValuesArePositive() {
        XCTAssertGreaterThan(DesignSystem.CornerRadius.sm, 0)
        XCTAssertGreaterThan(DesignSystem.CornerRadius.md, 0)
        XCTAssertGreaterThan(DesignSystem.CornerRadius.lg, 0)
        XCTAssertGreaterThan(DesignSystem.CornerRadius.pill, 0)
    }

    func testCornerRadiusValuesAreOrdered() {
        XCTAssertLessThan(DesignSystem.CornerRadius.sm, DesignSystem.CornerRadius.md)
        XCTAssertLessThan(DesignSystem.CornerRadius.md, DesignSystem.CornerRadius.lg)
        XCTAssertLessThan(DesignSystem.CornerRadius.lg, DesignSystem.CornerRadius.pill)
    }

    func testPillRadiusIsLargeEnoughForPillShape() {
        XCTAssertGreaterThanOrEqual(DesignSystem.CornerRadius.pill, 100)
    }

    // MARK: - Layout Tests

    func testLayoutConstants() {
        XCTAssertGreaterThan(DesignSystem.Layout.sidebarWidth, 0)
        XCTAssertGreaterThan(DesignSystem.Layout.minDetailWidth, 0)
        XCTAssertGreaterThan(DesignSystem.Layout.menuBarPanelWidth, 0)
        XCTAssertGreaterThan(DesignSystem.Layout.menuBarPanelMaxHeight, 0)
    }

    func testSidebarWidthIsReasonable() {
        XCTAssertGreaterThanOrEqual(DesignSystem.Layout.sidebarWidth, 150)
        XCTAssertLessThanOrEqual(DesignSystem.Layout.sidebarWidth, 300)
    }

    func testMenuBarPanelDimensions() {
        XCTAssertGreaterThanOrEqual(DesignSystem.Layout.menuBarPanelWidth, 280)
        XCTAssertLessThanOrEqual(DesignSystem.Layout.menuBarPanelWidth, 400)
        XCTAssertGreaterThanOrEqual(DesignSystem.Layout.menuBarPanelMaxHeight, 400)
    }

    // MARK: - Shadow Tests

    func testShadowStyleProperties() {
        let subtle = DesignSystem.Shadow.subtle
        XCTAssertGreaterThan(subtle.radius, 0)

        let elevated = DesignSystem.Shadow.elevated
        XCTAssertGreaterThan(elevated.radius, 0)
        XCTAssertGreaterThan(
            elevated.radius, subtle.radius,
            "Elevated shadow should have larger radius than subtle")
    }

    func testShadowStyleInitialization() {
        let custom = DesignSystem.ShadowStyle(
            color: .black.opacity(0.5),
            radius: 8,
            x: 2,
            y: 4
        )
        XCTAssertEqual(custom.radius, 8)
        XCTAssertEqual(custom.x, 2)
        XCTAssertEqual(custom.y, 4)
    }
}
