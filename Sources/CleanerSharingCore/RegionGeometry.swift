import CoreGraphics

public enum Corner: Sendable {
    case topLeft, topRight, bottomLeft, bottomRight

    var isLeft: Bool { self == .topLeft || self == .bottomLeft }
    var isBottom: Bool { self == .bottomLeft || self == .bottomRight }
}

public enum HitZone: Equatable, Sendable {
    case corner(Corner)
    case edge
}

/// Regions and displays are in AppKit global coordinates (points, bottom-left origin).
public enum RegionGeometry {
    public static let minimumSize = CGSize(width: 320, height: 180)

    /// Converts to the display-local, top-left-origin points ScreenCaptureKit's `sourceRect` uses.
    public static func displayLocalRect(_ region: CGRect, in display: CGRect) -> CGRect {
        CGRect(x: region.minX - display.minX, y: display.maxY - region.maxY,
               width: region.width, height: region.height)
    }

    public static func clamp(_ region: CGRect, to display: CGRect) -> CGRect {
        let width = min(region.width, display.width)
        let height = min(region.height, display.height)
        return CGRect(x: min(max(region.minX, display.minX), display.maxX - width),
                      y: min(max(region.minY, display.minY), display.maxY - height),
                      width: width, height: height)
    }

    public static func resize(_ region: CGRect, corner: Corner, by delta: CGVector, in display: CGRect) -> CGRect {
        var (minX, maxX, minY, maxY) = (region.minX, region.maxX, region.minY, region.maxY)
        if corner.isLeft {
            minX = max(display.minX, min(minX + delta.dx, maxX - minimumSize.width))
        } else {
            maxX = min(display.maxX, max(maxX + delta.dx, minX + minimumSize.width))
        }
        if corner.isBottom {
            minY = max(display.minY, min(minY + delta.dy, maxY - minimumSize.height))
        } else {
            maxY = min(display.maxY, max(maxY + delta.dy, minY + minimumSize.height))
        }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// Which part of the border ring `point` is on; nil for the interior.
    public static func hitZone(at point: CGPoint, in bounds: CGRect, border: CGFloat, cornerLength: CGFloat) -> HitZone? {
        guard !bounds.insetBy(dx: border, dy: border).contains(point) else { return nil }
        let left = point.x < bounds.minX + cornerLength
        let right = point.x > bounds.maxX - cornerLength
        let bottom = point.y < bounds.minY + cornerLength
        let top = point.y > bounds.maxY - cornerLength
        switch (left, right, bottom, top) {
        case (true, _, true, _): return .corner(.bottomLeft)
        case (true, _, _, true): return .corner(.topLeft)
        case (_, true, true, _): return .corner(.bottomRight)
        case (_, true, _, true): return .corner(.topRight)
        default: return .edge
        }
    }
}
