import AppKit
import CleanerSharingCore

/// The small "Fit to Zone" button shown on a dragged window. It never takes focus, so the first click works.
final class FitButton: NSPanel {
    var onClick: (() -> Void)?

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isOpaque = false
        backgroundColor = .clear
        hidesOnDeactivate = false
        animationBehavior = .none
        let image = NSImage(systemSymbolName: "arrow.up.left.and.arrow.down.right", accessibilityDescription: nil)
        let button = FirstClickButton(title: "Fit to Zone", image: image ?? NSImage(), target: self, action: #selector(clicked))
        button.imagePosition = .imageLeading
        button.bezelStyle = .rounded
        button.sizeToFit()
        setContentSize(button.frame.size)
        contentView = button
    }

    override var canBecomeKey: Bool { false }

    /// Centred on the window's top edge (AppKit coordinates), kept clear of the screen edges, menu bar and Dock.
    func show(onTopEdgeOf window: CGRect, on screen: NSScreen) {
        let size = frame.size
        let frame = CGRect(x: (window.midX - size.width / 2).rounded(), y: (window.maxY - size.height / 2).rounded(),
                           width: size.width, height: size.height)
        setFrame(RegionGeometry.clamp(frame, to: screen.visibleFrame), display: true)
        orderFrontRegardless()
    }

    @objc private func clicked() { onClick?() }
}

private final class FirstClickButton: NSButton {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
