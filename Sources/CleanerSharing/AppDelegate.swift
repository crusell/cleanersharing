import AppKit
import CleanerSharingCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let toggleItem = NSMenuItem(title: "Start", action: #selector(toggle), keyEquivalent: "")
    private let mirror = MirrorWindow()
    private let overlay = RegionOverlay()
    private let engine = CaptureEngine()
    private var region: CGRect?
    private var isRunning = false
    private var activity: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem.button?.image = NSImage(systemSymbolName: "rectangle.dashed", accessibilityDescription: "CleanerSharing")
        let menu = NSMenu()
        toggleItem.target = self
        menu.addItem(toggleItem)
        menu.addItem(withTitle: "Quit CleanerSharing", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        statusItem.menu = menu

        overlay.onChange = { [weak self] region, screen in self?.show(region, on: screen) }
        engine.onFrame = { [weak self] surface in self?.mirror.display(surface) }
        engine.onStop = { [weak self] error in
            self?.stop()
            self?.showAlert("Capture stopped", error.localizedDescription)
        }
        start()
    }

    @objc private func toggle() {
        isRunning ? stop() : start()
    }

    private func start() {
        guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else {
            showAlert("Screen Recording access needed",
                      "Allow CleanerSharing in System Settings › Privacy & Security › Screen & System Audio Recording, then reopen the app.")
            return
        }
        guard let screen = region.flatMap(NSScreen.containingCenter) ?? NSScreen.main else { return }
        isRunning = true
        toggleItem.title = "Stop"
        // Without this, App Nap can throttle the mirror while it is covered.
        activity = ProcessInfo.processInfo.beginActivity(options: .userInitiated, reason: "Mirroring a screen region")
        show(RegionGeometry.clamp(region ?? Self.defaultRegion(on: screen), to: screen.frame), on: screen)
        // Behind other windows: Teams can still capture it there, and it stays out of the way.
        mirror.orderBack(nil)
        overlay.orderFrontRegardless()
    }

    private func stop() {
        isRunning = false
        toggleItem.title = "Start"
        engine.stop()
        mirror.orderOut(nil)
        overlay.orderOut(nil)
        activity.map(ProcessInfo.processInfo.endActivity)
        activity = nil
    }

    private func show(_ region: CGRect, on screen: NSScreen) {
        self.region = region
        overlay.show(region)
        mirror.resize(to: region.size, on: screen)
        engine.capture(region, on: screen)
    }

    private static func defaultRegion(on screen: NSScreen) -> CGRect {
        let frame = screen.frame
        let size = frame.width > 1920 && frame.height > 1080
            ? CGSize(width: 1920, height: 1080)
            : CGSize(width: (frame.width * 2 / 3).rounded(), height: (frame.height * 2 / 3).rounded())
        return CGRect(origin: CGPoint(x: (frame.midX - size.width / 2).rounded(), y: (frame.midY - size.height / 2).rounded()),
                      size: size)
    }

    private func showAlert(_ title: String, _ text: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        NSApp.activate()
        alert.runModal()
    }
}

extension NSScreen {
    static func containingCenter(of region: CGRect) -> NSScreen? {
        screens.first { $0.frame.contains(CGPoint(x: region.midX, y: region.midY)) }
    }
}
