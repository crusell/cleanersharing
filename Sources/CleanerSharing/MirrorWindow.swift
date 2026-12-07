import AppKit

/// The window the user picks in Teams. It is the same size in points as the region, so it is shared 1:1.
final class MirrorWindow: NSWindow {
    private let frameLayer = CALayer()

    init() {
        super.init(contentRect: CGRect(x: 0, y: 0, width: 640, height: 360),
                   styleMask: [.titled, .fullSizeContentView], backing: .buffered, defer: false)
        title = "CleanerSharing"
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isReleasedWhenClosed = false
        animationBehavior = .none
        backgroundColor = .black
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            standardWindowButton(button)?.isHidden = true
        }
        let view = NSView()
        frameLayer.contentsGravity = .resize
        view.layer = frameLayer
        view.wantsLayer = true
        contentView = view
    }

    /// AppKit would otherwise push a full-height mirror below the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    func resize(to size: CGSize, on screen: NSScreen) {
        guard frame.size != size || self.screen != screen else { return }
        let origin = CGPoint(x: (screen.frame.midX - size.width / 2).rounded(), y: (screen.frame.midY - size.height / 2).rounded())
        setFrame(CGRect(origin: origin, size: size), display: true)
    }

    func display(_ surface: IOSurface?) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        frameLayer.contents = surface
        CATransaction.commit()
    }
}
