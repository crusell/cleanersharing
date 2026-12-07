import AppKit
import SwiftUI

extension NSWindow {
    /// Titled, chrome-less guide window hosting `view`.
    static func guide(_ view: some View, size: CGSize, delegate: NSWindowDelegate) -> NSWindow {
        let w = NSWindow(contentRect: CGRect(origin: .zero, size: size),
                         styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isMovableByWindowBackground = true
        w.isReleasedWhenClosed = false
        w.delegate = delegate
        w.contentView = NSHostingView(rootView: view)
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
