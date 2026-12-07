import AppKit
import ApplicationServices
import CleanerSharingCore

/// Offers to resize a window the user dragged into the zone, via the Accessibility API.
/// The mouse monitors only act while Accessibility is granted, which is re-checked on every event.
final class WindowFitter {
    private struct WindowInfo {
        let id: CGWindowID
        let pid: pid_t
        let bounds: CGRect  // top-left global coordinates
    }

    private static let timeout: Float = 0.25
    private static let settle: Duration = .milliseconds(100)

    private let button = FitButton()
    private var zone: CGRect?
    private var monitor: Any?
    private var observers: [NSObjectProtocol] = []
    private var pressed: WindowInfo?
    private var pending: Task<Void, Never>?
    private var offered: AXUIElement?

    static var isTrusted: Bool { AXIsProcessTrusted() }

    /// Adds CleanerSharing to the Accessibility list and opens it. macOS doesn't always show its own prompt,
    /// so that alone could leave the button doing nothing.
    static func requestAccess() {
        // The literal is kAXTrustedCheckOptionPrompt; the global is not usable under Swift 6.
        if !AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary) {
            SystemSettings.open(.accessibility)
        }
    }

    init() {
        button.onClick = { [weak self] in self?.fitOffered() }
    }

    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp]) { [weak self] event in
            let isDown = event.type == .leftMouseDown
            MainActor.assumeIsolated { if isDown { self?.mouseDown() } else { self?.mouseUp() } }
        }
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.activeSpaceDidChangeNotification] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.hide() }
            })
        }
    }

    func stop() {
        monitor.map(NSEvent.removeMonitor)
        monitor = nil
        observers.forEach(NSWorkspace.shared.notificationCenter.removeObserver)
        observers = []
        zone = nil
        pressed = nil
        hide()
    }

    /// The zone moved or was resized; any offer is stale.
    func setZone(_ zone: CGRect) {
        self.zone = zone
        hide()
    }

    /// Activating the dragged window's app lands between mouse-down and mouse-up, so this keeps `pressed`.
    func hide() {
        pending?.cancel()
        pending = nil
        offered = nil
        button.orderOut(nil)
    }

    // MARK: Detection

    private var primaryHeight: CGFloat { NSScreen.screens[0].frame.height }

    private func mouseDown() {
        hide()
        pressed = nil
        guard Self.isTrusted else { return }
        let mouse = NSEvent.mouseLocation
        let point = CGPoint(x: mouse.x, y: primaryHeight - mouse.y)
        pressed = Self.windows().first { $0.bounds.contains(point) }
    }

    private func mouseUp() {
        guard let pressed, Self.isTrusted else { return }
        self.pressed = nil
        pending = Task {
            try? await Task.sleep(for: Self.settle)
            guard !Task.isCancelled else { return }
            offer(for: pressed)
        }
    }

    private func offer(for pressed: WindowInfo) {
        guard let zone, let screen = NSScreen.containingCenter(of: zone),
              let now = Self.windows().first(where: { $0.id == pressed.id }) else { return }
        let height = primaryHeight
        let after = FitToZone.flip(now.bounds, primaryHeight: height)
        let target = FitToZone.target(zone: zone, visibleFrame: screen.visibleFrame)
        guard FitToZone.shouldOffer(before: FitToZone.flip(pressed.bounds, primaryHeight: height), after: after,
                                    zone: zone, target: target),
              let window = Self.axWindow(pid: now.pid, matching: now.bounds) else { return }
        offered = window
        // The window's centre is in the zone, so it is on the zone's screen.
        button.show(onTopEdgeOf: after, on: screen)
    }

    /// Other apps' on-screen normal-layer windows, front to back.
    private static func windows() -> [WindowInfo] {
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
        return (list ?? []).compactMap { entry in
            guard entry[kCGWindowLayer as String] as? Int == 0,
                  let id = entry[kCGWindowNumber as String] as? CGWindowID,
                  let pid = entry[kCGWindowOwnerPID as String] as? pid_t, pid != getpid(),
                  let boundsDictionary = entry[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: boundsDictionary)
            else { return nil }
            return WindowInfo(id: id, pid: pid, bounds: bounds)
        }
    }

    // MARK: Accessibility

    private static func element(_ element: AXUIElement) -> AXUIElement {
        AXUIElementSetMessagingTimeout(element, timeout)
        return element
    }

    private static func value<T>(_ element: AXUIElement, _ attribute: String) -> T? {
        var result: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &result) == .success else { return nil }
        return result as? T
    }

    private static func frame(of window: AXUIElement) -> CGRect? {
        var origin = CGPoint.zero
        var size = CGSize.zero
        guard let position: AXValue = value(window, kAXPositionAttribute),
              let extent: AXValue = value(window, kAXSizeAttribute),
              AXValueGetValue(position, .cgPoint, &origin), AXValueGetValue(extent, .cgSize, &size)
        else { return nil }
        return CGRect(origin: origin, size: size)
    }

    /// The standard, non-full-screen window of the app with exactly these bounds; the focused one is checked first.
    private static func axWindow(pid: pid_t, matching bounds: CGRect) -> AXUIElement? {
        let app = element(AXUIElementCreateApplication(pid))
        var candidates: [AXUIElement] = []
        if let focused: AXUIElement = value(app, kAXFocusedWindowAttribute) { candidates.append(focused) }
        candidates += (value(app, kAXWindowsAttribute) as [AXUIElement]?) ?? []
        return candidates.lazy.map(element).first { window in
            frame(of: window).map { FitToZone.matches($0, bounds) } == true
                && (value(window, kAXSubroleAttribute) as String?) == kAXStandardWindowSubrole
                && (value(window, "AXFullScreen") as Bool?) != true
        }
    }

    private static func set(_ attribute: String, on window: AXUIElement, to value: AXValue?) {
        guard let value else { return }
        AXUIElementSetAttributeValue(window, attribute as CFString, value)
    }

    private static func setPosition(_ window: AXUIElement, topLeft: CGPoint) {
        var point = topLeft
        set(kAXPositionAttribute, on: window, to: AXValueCreate(.cgPoint, &point))
    }

    // MARK: Fitting

    private func fitOffered() {
        guard let window = offered, let zone, let screen = NSScreen.containingCenter(of: zone) else { return }
        hide()
        let height = primaryHeight
        let target = FitToZone.target(zone: zone, visibleFrame: screen.visibleFrame)
        let topLeft = FitToZone.flip(target, primaryHeight: height)
        var settable: DarwinBoolean = false
        AXUIElementIsAttributeSettable(window, kAXSizeAttribute as CFString, &settable)
        guard settable.boolValue else {
            if let frame = Self.frame(of: window) {
                Self.setPosition(window, topLeft: FitToZone.flip(FitToZone.centred(frame.size, in: target), primaryHeight: height).origin)
            }
            return
        }
        var size = topLeft.size
        Self.setPosition(window, topLeft: topLeft.origin)
        Self.set(kAXSizeAttribute, on: window, to: AXValueCreate(.cgSize, &size))
        Self.setPosition(window, topLeft: topLeft.origin)
        // Electron and Chrome resize asynchronously, so look at the result before placing the window.
        Task {
            try? await Task.sleep(for: Self.settle)
            guard let frame = Self.frame(of: window) else { return }
            let placed = FitToZone.placement(of: frame.size, in: target)
            Self.setPosition(window, topLeft: FitToZone.flip(placed, primaryHeight: height).origin)
        }
    }
}
