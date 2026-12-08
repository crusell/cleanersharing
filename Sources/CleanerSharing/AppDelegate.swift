import AppKit
import CleanerSharingCore

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let toggleItem = NSMenuItem(title: "Start", action: #selector(toggle), keyEquivalent: "")
    private let mirror = MirrorWindow()
    private let overlay = RegionOverlay()
    private let engine = CaptureEngine()
    private let drawer = ZoneDrawer()
    private let fitter = WindowFitter()
    private let updater = Updater()
    private let fitAccessItem = NSMenuItem(title: "Enable Fit to Zone…", action: #selector(enableFitToZone), keyEquivalent: "")
    private var region: CGRect?
    private var isRunning = false
    private let ratioMenu = NSMenu()
    private let snapItem = NSMenuItem(title: "CleanerSnap Zones", action: nil, keyEquivalent: "")
    private var activity: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem.button?.image = NSImage(systemSymbolName: "rectangle.dashed", accessibilityDescription: "CleanerSharing")
        let menu = NSMenu()
        toggleItem.target = self
        menu.addItem(toggleItem)
        let drawItem = NSMenuItem(title: "Draw Zone…", action: #selector(drawZone), keyEquivalent: "")
        drawItem.target = self
        menu.addItem(drawItem)
        menu.addItem(snapItem)
        for (index, ratio) in AspectRatio.allCases.enumerated() {
            let item = NSMenuItem(title: ratio.title, action: #selector(selectRatio), keyEquivalent: "")
            item.target = self
            item.tag = index
            item.state = ratio == overlay.lockedRatio ? .on : .off
            ratioMenu.addItem(item)
        }
        let ratioItem = NSMenuItem(title: "Aspect Ratio", action: nil, keyEquivalent: "")
        ratioItem.submenu = ratioMenu
        menu.addItem(ratioItem)
        fitAccessItem.target = self
        menu.addItem(fitAccessItem)
        let guideItem = NSMenuItem(title: "Welcome Guide…", action: #selector(showGuide), keyEquivalent: "")
        guideItem.target = self
        menu.addItem(guideItem)
        let updateItem = NSMenuItem(title: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
        updateItem.target = self
        menu.addItem(updateItem)
        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(showSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)
        menu.addItem(withTitle: "Quit CleanerSharing", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        menu.delegate = self
        statusItem.menu = menu

        overlay.onChange = { [weak self] region, screen in self?.show(region, on: screen) }
        engine.onFrame = { [weak self] surface in self?.mirror.display(surface) }
        engine.onStop = { [weak self] error in
            // The draw windows sit above the alert and would swallow its clicks.
            self?.drawer.cancel()
            self?.stop()
            self?.showAlert("Capture stopped", error.localizedDescription)
        }
        drawer.onEnd = { [weak self] zone in self?.endDrawing(zone) }
        // Activating the app for the guide raises the mirror, which belongs behind other windows.
        OnboardingWindow.shared.onVisibilityChange = { [weak self] in self?.sendMirrorBack() }
        OnboardingWindow.shared.onStart = { [weak self] in self?.start() }
        SettingsWindow.shared.onVisibilityChange = { [weak self] in self?.sendMirrorBack() }
        Settings.shared.onZoneColorChange = { [weak self] in
            self?.overlay.contentView?.needsDisplay = true
            self?.drawer.redraw()
        }
        // No system prompt at launch; the guide raises them from its buttons.
        if OnboardingWindow.shared.shouldShowAtLaunch { showGuide() } else { start() }
    }

    @objc private func showGuide() {
        OnboardingWindow.shared.show()
    }

    @objc private func showSettings() {
        SettingsWindow.shared.show(updater: updater)
    }

    /// Activation (for the guide, Settings, drawing or Sparkle's window) completes after the call that asked for it,
    /// and raises the mirror then.
    func applicationDidBecomeActive(_ notification: Notification) {
        sendMirrorBack()
    }

    private func sendMirrorBack() {
        if isRunning { mirror.orderBack(nil) }
    }

    func menuWillOpen(_ menu: NSMenu) {
        fitAccessItem.isHidden = WindowFitter.isTrusted
        updateSnapItem()
    }

    private static let snapID = "org.cleanersnap.CleanerSnap"

    /// The sizes set in CleanerSnap's Settings, read afresh.
    private var snapSizes: SnapSizes {
        let defaults = UserDefaults(suiteName: Self.snapID)
        return SnapSizes(halves: defaults?.array(forKey: "HalfSizes") as? [Int],
                         thirds: defaults?.array(forKey: "ThirdSizes") as? [Int])
    }

    private func rect(of zone: SnapZone, on screen: NSScreen, sizes: SnapSizes) -> CGRect {
        let height = NSScreen.screens[0].frame.height
        let visible = FitToZone.flip(screen.visibleFrame, primaryHeight: height)
        return FitToZone.flip(zone.rect(in: visible, standing: screen.isStanding, sizes: sizes), primaryHeight: height)
    }

    /// Offers CleanerSnap's zones while it runs, for the display the zone is on.
    private func updateSnapItem() {
        let isSnapRunning = !NSRunningApplication.runningApplications(withBundleIdentifier: Self.snapID).isEmpty
        snapItem.isHidden = !isSnapRunning
        guard isSnapRunning, let screen = zoneScreen else { return }
        let sizes = snapSizes
        let menu = NSMenu()
        for group in SnapZone.groups {
            if !menu.items.isEmpty { menu.addItem(.separator()) }
            for zone in group {
                let item = NSMenuItem(title: zone.title(standing: screen.isStanding), action: #selector(selectSnapZone), keyEquivalent: "")
                item.target = self
                item.representedObject = zone
                item.state = isRunning && region == rect(of: zone, on: screen, sizes: sizes) ? .on : .off
                menu.addItem(item)
            }
        }
        snapItem.submenu = menu
    }

    @objc private func selectSnapZone(_ sender: NSMenuItem) {
        guard let zone = sender.representedObject as? SnapZone, let screen = zoneScreen else { return }
        drawer.cancel()
        use(rect(of: zone, on: screen, sizes: snapSizes), on: screen)
    }

    @objc private func checkForUpdates() {
        updater.check()
    }

    @objc private func enableFitToZone() {
        WindowFitter.requestAccess()
    }

    @objc private func drawZone() {
        guard hasCaptureAccess() else { return }
        fitter.hide()
        drawer.begin()
    }

    private func endDrawing(_ zone: (rect: CGRect, screen: NSScreen)?) {
        if let zone { use(zone.rect, on: zone.screen) }
        // Activating the app for drawing raised the mirror, which belongs behind other windows.
        sendMirrorBack()
    }

    /// A drawn zone or one of CleanerSnap's replaces the ratio with Free and is applied in one step.
    private func use(_ zone: CGRect, on screen: NSScreen) {
        select(.free)
        if isRunning {
            show(zone, on: screen)
        } else {
            region = zone
            start()
        }
    }

    private func select(_ ratio: AspectRatio) {
        overlay.lockedRatio = ratio
        for (index, item) in ratioMenu.items.enumerated() { item.state = AspectRatio.allCases[index] == ratio ? .on : .off }
    }

    @objc private func toggle() {
        isRunning ? stop() : start()
    }

    @objc private func selectRatio(_ sender: NSMenuItem) {
        select(AspectRatio.allCases[sender.tag])
        // When stopped, start() applies it.
        guard isRunning, let region, let screen = NSScreen.containingCenter(of: region) else { return }
        show(RegionGeometry.apply(overlay.lockedRatio, to: region, in: screen.frame), on: screen)
    }

    /// Without Screen Recording the guide opens instead of a system prompt.
    private func hasCaptureAccess() -> Bool {
        guard CGPreflightScreenCaptureAccess() else {
            showGuide()
            return false
        }
        return true
    }

    /// The display the zone is on, or would start on.
    private var zoneScreen: NSScreen? { region.flatMap(NSScreen.containingCenter) ?? NSScreen.main }

    private func start() {
        guard hasCaptureAccess() else { return }
        guard let screen = zoneScreen else { return }
        isRunning = true
        OnboardingWindow.shared.zoneRunning = true
        toggleItem.title = "Stop"
        fitter.start()
        // Without this, App Nap can throttle the mirror while it is covered.
        activity = ProcessInfo.processInfo.beginActivity(options: .userInitiated, reason: "Mirroring a screen region")
        let clamped = RegionGeometry.clamp(region ?? Self.defaultRegion(on: screen), to: screen.frame)
        show(RegionGeometry.apply(overlay.lockedRatio, to: clamped, in: screen.frame), on: screen)
        // Behind other windows: Teams can still capture it there, and it stays out of the way.
        mirror.orderBack(nil)
        overlay.orderFrontRegardless()
    }

    private func stop() {
        isRunning = false
        OnboardingWindow.shared.zoneRunning = false
        toggleItem.title = "Start"
        fitter.stop()
        engine.stop()
        mirror.orderOut(nil)
        // So the next start doesn't flash the previous session's last frame to viewers.
        mirror.display(nil)
        overlay.orderOut(nil)
        activity.map(ProcessInfo.processInfo.endActivity)
        activity = nil
    }

    private func show(_ region: CGRect, on screen: NSScreen) {
        self.region = region
        fitter.setZone(region)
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
    /// Taller than it is wide.
    var isStanding: Bool { frame.height > frame.width }

    static func containingCenter(of region: CGRect) -> NSScreen? {
        screens.first { $0.frame.contains(CGPoint(x: region.midX, y: region.midY)) }
    }
}
