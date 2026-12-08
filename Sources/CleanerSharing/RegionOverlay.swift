import AppKit
import CleanerSharingCore

/// A border just inside the window's frame.
/// The interior is fully transparent, so the window server passes clicks through to the apps below.
class OutlinePanel: NSPanel {
    static let border: CGFloat = 6

    init(contentView view: NSView) {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        animationBehavior = .none
        contentView = view
    }

    /// AppKit would push the outline down from under the menu bar, away from the region it marks.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

}

/// Outline around the shared region. Drag an edge to move it, a corner to resize it.
final class RegionOverlay: OutlinePanel {
    static let cornerLength: CGFloat = 24

    var lockedRatio = AspectRatio.free
    var onChange: ((CGRect, NSScreen) -> Void)?
    var region: CGRect { frame.insetBy(dx: Self.border, dy: Self.border) }

    /// Shows the sides that would be hidden (screen edge, menu bar, Dock) just inside the region. Clicks pass
    /// through, so scroll bars and tabs there keep working.
    private let visibleOutline = OutlinePanel(contentView: BorderView())

    init() {
        super.init(contentView: DragView())
        visibleOutline.ignoresMouseEvents = true
    }

    func show(_ region: CGRect, on screen: NSScreen) {
        setFrame(region.insetBy(dx: -Self.border, dy: -Self.border), display: true)
        visibleOutline.setFrame(RegionGeometry.visibleOutline(of: region, border: Self.border, display: screen.frame,
                                                              visible: screen.visibleFrame), display: true)
    }

    func redraw() {
        contentView?.needsDisplay = true
        visibleOutline.contentView?.needsDisplay = true
    }

    override func orderFrontRegardless() {
        super.orderFrontRegardless()
        visibleOutline.orderFrontRegardless()
    }

    override func orderOut(_ sender: Any?) {
        super.orderOut(sender)
        visibleOutline.orderOut(sender)
    }
}

private class BorderView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        let ring = NSBezierPath(rect: bounds)
        ring.append(NSBezierPath(rect: bounds.insetBy(dx: RegionOverlay.border, dy: RegionOverlay.border)))
        ring.windingRule = .evenOdd
        Settings.shared.zoneNSColor.setFill()
        ring.fill()
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        needsDisplay = true
    }
}

private final class DragView: BorderView {
    private var drag: (zone: HitZone, mouse: CGPoint, region: CGRect, screen: NSScreen)?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        guard let overlay = window as? RegionOverlay,
              let screen = NSScreen.containingCenter(of: overlay.region),
              let zone = RegionGeometry.hitZone(at: convert(event.locationInWindow, from: nil), in: bounds,
                                                border: RegionOverlay.border, cornerLength: RegionOverlay.cornerLength)
        else { return }
        drag = (zone, NSEvent.mouseLocation, overlay.region, screen)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let drag, let overlay = window as? RegionOverlay else { return }
        let mouse = NSEvent.mouseLocation
        let delta = CGVector(dx: (mouse.x - drag.mouse.x).rounded(), dy: (mouse.y - drag.mouse.y).rounded())
        switch drag.zone {
        case .corner(let corner):
            overlay.onChange?(RegionGeometry.resize(drag.region, corner: corner, by: delta, in: drag.screen.frame,
                                                    keeping: overlay.lockedRatio), drag.screen)
        case .edge:
            let moved = drag.region.offsetBy(dx: delta.dx, dy: delta.dy)
            let screen = NSScreen.containingCenter(of: moved) ?? NSScreen.containingCenter(of: overlay.region) ?? drag.screen
            overlay.onChange?(RegionGeometry.clamp(moved, to: screen.frame, keeping: overlay.lockedRatio), screen)
        }
    }

    override func mouseUp(with event: NSEvent) { drag = nil }
}
