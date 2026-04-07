import AppKit
import SwiftUI

/// A floating panel that appears below the menu bar status item.
/// Uses NSPanel for glass effect and proper click-away dismissal.
class MenuBarPanel: NSPanel {
    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: true
        )
        isFloatingPanel = true
        level = .statusBar
        isOpaque = false
        backgroundColor = .clear
        hidesOnDeactivate = true
        isMovableByWindowBackground = false
        hasShadow = true

        if let contentView {
            contentView.wantsLayer = true
            contentView.layer?.cornerRadius = DesignSystem.CornerRadius.lg
            contentView.layer?.masksToBounds = true
        }
    }

    /// Position the panel below the given status item button.
    func showBelow(statusItemButton: NSStatusBarButton) {
        guard let buttonWindow = statusItemButton.window else { return }
        let buttonFrame = statusItemButton.convert(statusItemButton.bounds, to: nil)
        let screenFrame = buttonWindow.convertToScreen(buttonFrame)

        let panelWidth = DesignSystem.Layout.menuBarPanelWidth
        let panelX = screenFrame.midX - panelWidth / 2
        let panelY = screenFrame.minY - frame.height - 4

        setFrameOrigin(NSPoint(x: panelX, y: panelY))
        makeKeyAndOrderFront(nil)
    }

    /// Dismiss when user clicks outside the panel.
    override func resignKey() {
        super.resignKey()
        orderOut(nil)
    }

    override var canBecomeKey: Bool { true }
}

/// Manages the NSStatusItem and the popup panel.
@MainActor
class MenuBarController: NSObject {
    private var statusItem: NSStatusItem?
    private var panel: MenuBarPanel?
    private var hostingView: NSHostingView<AnyView>?

    func setUp(icon: NSImage, content: AnyView) {
        let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = icon
        statusItem.button?.target = self
        statusItem.button?.action = #selector(togglePanel)
        self.statusItem = statusItem

        let panelRect = NSRect(
            x: 0, y: 0,
            width: DesignSystem.Layout.menuBarPanelWidth,
            height: DesignSystem.Layout.menuBarPanelMaxHeight
        )
        let panel = MenuBarPanel(contentRect: panelRect)
        let hosting = NSHostingView(rootView: content)
        panel.contentView = hosting
        self.panel = panel
        self.hostingView = hosting
    }

    func updateIcon(_ image: NSImage) {
        statusItem?.button?.image = image
    }

    @objc private func togglePanel() {
        guard let panel, let button = statusItem?.button else { return }
        if panel.isVisible {
            panel.orderOut(nil)
        } else {
            panel.showBelow(statusItemButton: button)
        }
    }

    var isPanelVisible: Bool {
        panel?.isVisible ?? false
    }
}
