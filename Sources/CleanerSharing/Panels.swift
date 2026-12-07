import AppKit
import SwiftUI

extension NSWindow {
    /// Titled, chrome-less guide window hosting `view` and following its size.
    static func guide(_ view: some View, delegate: NSWindowDelegate) -> NSWindow {
        let host = NSHostingController(rootView: view)
        host.sizingOptions = [.preferredContentSize]
        let w = NSWindow(contentViewController: host)
        w.styleMask = [.titled, .closable, .fullSizeContentView]
        w.title = "Welcome to CleanerSharing"   // hidden, but listed in window pickers
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isMovableByWindowBackground = true
        w.isReleasedWhenClosed = false
        w.delegate = delegate
        w.setContentSize(host.view.fittingSize)   // before centring, which needs the final size
        w.center()
        return w
    }

    /// Brings it forward even when the app isn't active yet (e.g. at login).
    func present() {
        makeKeyAndOrderFront(nil)
        orderFrontRegardless()
    }

    /// Tallest a guide window may be on the main screen, so short (low-res) displays scroll instead of clipping.
    static var guideMaxHeight: CGFloat { (NSScreen.main?.visibleFrame.height ?? 800) - 60 }
}
