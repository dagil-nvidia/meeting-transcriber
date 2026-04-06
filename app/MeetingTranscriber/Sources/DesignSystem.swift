import SwiftUI

/// Centralized design tokens for the MeetingTranscriber app.
/// All magic numbers should be replaced with references to these tokens.
enum DesignSystem {

    // MARK: - Spacing

    /// Spacing scale following 4px base unit
    enum Spacing {
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    // MARK: - Corner Radius

    enum CornerRadius {
        static let sm: CGFloat = 6
        static let md: CGFloat = 10
        static let lg: CGFloat = 16
        /// Use for pill-shaped buttons and badges
        static let pill: CGFloat = 999
    }

    // MARK: - Animation

    enum Animation {
        /// Quick micro-interactions (hover states, toggles)
        static let quick: SwiftUI.Animation = .easeInOut(duration: 0.15)
        /// Standard transitions (panel show/hide)
        static let standard: SwiftUI.Animation = .easeInOut(duration: 0.25)
        /// Smooth spring for natural feel
        static let smooth: SwiftUI.Animation = .spring(response: 0.35, dampingFraction: 0.8)
        /// Entrance animations (view appearance)
        static let entrance: SwiftUI.Animation = .spring(response: 0.5, dampingFraction: 0.7)
    }

    // MARK: - Glass

    enum Glass {
        @available(macOS 26, *)
        static func applyGlass<V: View>(_ view: V) -> some View {
            view.glassEffect(.regular.interactive())
        }

        static func fallbackMaterial<V: View>(_ view: V) -> some View {
            view.background(.ultraThinMaterial)
        }
    }

    // MARK: - Shadows

    enum Shadow {
        static let subtle = ShadowStyle(color: .black.opacity(0.08), radius: 4, x: 0, y: 2)
        static let elevated = ShadowStyle(color: .black.opacity(0.15), radius: 12, x: 0, y: 4)
    }

    struct ShadowStyle {
        let color: Color
        let radius: CGFloat
        let x: CGFloat
        let y: CGFloat
    }

    // MARK: - Layout

    enum Layout {
        static let sidebarWidth: CGFloat = 200
        static let minDetailWidth: CGFloat = 400
        static let menuBarPanelWidth: CGFloat = 320
        static let menuBarPanelMaxHeight: CGFloat = 500
    }
}

// MARK: - View Extensions

extension View {
    func shadow(_ style: DesignSystem.ShadowStyle) -> some View {
        self.shadow(color: style.color, radius: style.radius, x: style.x, y: style.y)
    }

    @ViewBuilder
    func glassBackground() -> some View {
        if #available(macOS 26, *) {
            DesignSystem.Glass.applyGlass(self)
        } else {
            DesignSystem.Glass.fallbackMaterial(self)
        }
    }
}
