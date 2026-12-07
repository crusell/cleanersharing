import CoreGraphics

/// Rectangles are in AppKit global coordinates (bottom-left origin) unless a name says top-left.
public enum FitToZone {
    /// Converts between AppKit and the top-left-origin global space of Accessibility and CGWindowList.
    /// That space is anchored to the primary display's height, so it is the same formula both ways.
    public static func flip(_ rect: CGRect, primaryHeight: CGFloat) -> CGRect {
        CGRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    /// The zone, minus the menu bar and Dock of its screen.
    public static func target(zone: CGRect, visibleFrame: CGRect) -> CGRect {
        zone.intersection(visibleFrame)
    }

    /// Whether a window the user just dragged deserves the button: it changed during the drag,
    /// its centre is in the zone, and it is not already where the button would put it.
    public static func shouldOffer(before: CGRect, after: CGRect, zone: CGRect, target: CGRect) -> Bool {
        before != after
            && zone.contains(CGPoint(x: after.midX, y: after.midY))
            && !matches(after, target)
    }

    public static func matches(_ a: CGRect, _ b: CGRect, tolerance: CGFloat = 1) -> Bool {
        abs(a.minX - b.minX) <= tolerance && abs(a.minY - b.minY) <= tolerance
            && abs(a.width - b.width) <= tolerance && abs(a.height - b.height) <= tolerance
    }

    /// A window of `size` centred in the target.
    public static func centred(_ size: CGSize, in target: CGRect) -> CGRect {
        CGRect(x: (target.midX - size.width / 2).rounded(), y: (target.midY - size.height / 2).rounded(),
               width: size.width, height: size.height)
    }

    /// Where to put a window that ended up at `size` after being asked to fill the target:
    /// centred if it is smaller, top-left if it would overflow.
    public static func placement(of size: CGSize, in target: CGRect) -> CGRect {
        guard size.width > target.width || size.height > target.height else { return centred(size, in: target) }
        return CGRect(x: target.minX, y: target.maxY - size.height, width: size.width, height: size.height)
    }
}
