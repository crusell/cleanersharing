import AppKit
import CleanerSharingCore

/// Dims every screen so the user can drag out a new zone. Nothing is committed until mouse-up.
final class ZoneDrawer {
    /// Called when drawing ends: with the drawn zone and its screen, or nil if it was cancelled.
    var onEnd: (((CGRect, NSScreen)?) -> Void)?

    private var windows: [DrawWindow] = []
    private var previousApp: NSRunningApplication?
    private var screenObserver: NSObjectProtocol?

    func begin() {
        guard windows.isEmpty else {
            focus()
            return
        }
        let front = NSWorkspace.shared.frontmostApplication
        previousApp = front?.processIdentifier == getpid() ? nil : front
        windows = NSScreen.screens.map { screen in
            let window = DrawWindow(screen: screen)
            window.drawView.onFinish = { [weak self] rect in self?.finish(rect.map { ($0, screen) }) }
            return window
        }
        // A changed screen layout would leave the windows and the drag geometry out of step.
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.finish(nil) } }
        for window in windows { window.orderFrontRegardless() }
        NSApp.activate()
        focus()
    }

    func cancel() { finish(nil) }

    func redraw() { for window in windows { window.drawView.needsDisplay = true } }

    /// The window under the pointer takes key, so Esc arrives.
    private func focus() {
        let mouse = NSEvent.mouseLocation
        (windows.first { $0.frame.contains(mouse) } ?? windows.first)?.makeKeyAndOrderFront(nil)
    }

    private func finish(_ zone: (CGRect, NSScreen)?) {
        guard !windows.isEmpty else { return }
        screenObserver.map(NotificationCenter.default.removeObserver)
        screenObserver = nil
        for window in windows { window.orderOut(nil) }
        windows = []
        onEnd?(zone)
        previousApp?.activate()
        previousApp = nil
    }
}

private final class DrawWindow: NSWindow {
    let drawView: DrawView

    init(screen: NSScreen) {
        drawView = DrawView(screen: screen)
        super.init(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        setFrame(screen.frame, display: false)
        // Above the zone outline (.floating).
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isOpaque = false
        backgroundColor = NSColor.black.withAlphaComponent(0.25)
        hasShadow = false
        hidesOnDeactivate = false
        animationBehavior = .none
        contentView = drawView
    }

    override var canBecomeKey: Bool { true }
}

private final class DrawView: NSView {
    var onFinish: ((CGRect?) -> Void)?
    private let screen: NSScreen
    private var start: CGPoint?
    private var band: CGRect?

    init(screen: NSScreen) {
        self.screen = screen
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { fatalError() }

    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func viewDidMoveToWindow() { window?.makeFirstResponder(self) }

    override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }

    // Cursor rects only work in the key window; this covers the other screens.
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.cursorUpdate, .activeAlways, .inVisibleRect], owner: self))
    }

    override func cursorUpdate(with event: NSEvent) { NSCursor.crosshair.set() }

    override func draw(_ dirtyRect: NSRect) {
        guard let window, let band else { return }
        let local = band.offsetBy(dx: -window.frame.minX, dy: -window.frame.minY)
        NSColor.white.withAlphaComponent(0.15).setFill()
        local.fill()
        Settings.shared.zoneNSColor.setStroke()
        let outline = NSBezierPath(rect: local)
        outline.lineWidth = 2
        outline.stroke()
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { onFinish?(nil) } else { super.keyDown(with: event) }
    }

    override func mouseDown(with event: NSEvent) {
        start = screenLocation(of: event)
        band = nil
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start else { return }
        band = RegionGeometry.dragBand(from: start, to: screenLocation(of: event), in: screen.frame)
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        guard let start else { return }
        onFinish?(RegionGeometry.dragRect(from: start, to: screenLocation(of: event), in: screen.frame))
    }

    /// Where the event happened; the pointer may have moved on by the time it is handled.
    private func screenLocation(of event: NSEvent) -> CGPoint {
        window?.convertPoint(toScreen: event.locationInWindow) ?? NSEvent.mouseLocation
    }
}
