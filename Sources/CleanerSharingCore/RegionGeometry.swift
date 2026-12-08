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

public enum AspectRatio: CaseIterable, Sendable {
    case free, sixteenNine, sixteenTen, fourThree

    public var title: String {
        switch self {
        case .free: "Free"
        case .sixteenNine: "16:9"
        case .sixteenTen: "16:10"
        case .fourThree: "4:3"
        }
    }

    /// Width divided by height; nil for free.
    var value: CGFloat? {
        switch self {
        case .free: nil
        case .sixteenNine: 16.0 / 9
        case .sixteenTen: 16.0 / 10
        case .fourThree: 4.0 / 3
        }
    }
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

    /// Keeps the region's height and centre, sets width = height x ratio, shrinks to fit the display
    /// and respects the minimum size. Free returns the region unchanged.
    public static func apply(_ ratio: AspectRatio, to region: CGRect, in display: CGRect) -> CGRect {
        guard let r = ratio.value else { return region }
        // Already at this ratio, as a locked resize leaves it: deriving the width from the height again can move it a point.
        if region.height == (region.width / r).rounded(), region.width >= minimumWidth(for: r), display.contains(region) {
            return region
        }
        let maxWidth = min(display.width, display.height * r).rounded(.down)
        let width = max(min((region.height * r).rounded(), maxWidth), minimumWidth(for: r))
        let height = (width / r).rounded()
        let origin = CGPoint(x: (region.midX - width / 2).rounded(), y: (region.midY - height / 2).rounded())
        return clamp(CGRect(origin: origin, size: CGSize(width: width, height: height)), to: display)
    }

    /// `clamp` for a moved region; if that had to shrink it, restores the ratio.
    public static func clamp(_ region: CGRect, to display: CGRect, keeping ratio: AspectRatio) -> CGRect {
        let clamped = clamp(region, to: display)
        return clamped.size == region.size ? clamped : apply(ratio, to: clamped, in: display)
    }

    private static func minimumWidth(for ratio: CGFloat) -> CGFloat {
        max(minimumSize.width, (minimumSize.height * ratio).rounded(.up))
    }

    public static func resize(_ region: CGRect, corner: Corner, by delta: CGVector, in display: CGRect,
                              keeping ratio: AspectRatio = .free) -> CGRect {
        guard let r = ratio.value else { return resize(region, corner: corner, by: delta, in: display) }
        let anchorX = corner.isLeft ? region.maxX : region.minX
        let anchorY = corner.isBottom ? region.maxY : region.minY
        let roomX = corner.isLeft ? anchorX - display.minX : display.maxX - anchorX
        let roomY = corner.isBottom ? anchorY - display.minY : display.maxY - anchorY
        let wanted = (region.width + (corner.isLeft ? -delta.dx : delta.dx)).rounded()
        let width = min(max(wanted, minimumWidth(for: r)), min(roomX, roomY * r).rounded(.down))
        let height = (width / r).rounded()
        return CGRect(x: corner.isLeft ? anchorX - width : anchorX,
                      y: corner.isBottom ? anchorY - height : anchorY,
                      width: width, height: height)
    }

    private static func resize(_ region: CGRect, corner: Corner, by delta: CGVector, in display: CGRect) -> CGRect {
        // CleanerSnap's zones can be smaller than the minimum; they must not jump to it.
        let minimum = CGSize(width: min(minimumSize.width, region.width), height: min(minimumSize.height, region.height))
        var (minX, maxX, minY, maxY) = (region.minX, region.maxX, region.minY, region.maxY)
        if corner.isLeft {
            minX = max(display.minX, min(minX + delta.dx, maxX - minimum.width))
        } else {
            maxX = min(display.maxX, max(maxX + delta.dx, minX + minimum.width))
        }
        if corner.isBottom {
            minY = max(display.minY, min(minY + delta.dy, maxY - minimum.height))
        } else {
            maxY = min(display.maxY, max(maxY + delta.dy, minY + minimum.height))
        }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// The rectangle between two drag points, clamped to the display and rounded to whole points.
    public static func dragBand(from start: CGPoint, to end: CGPoint, in display: CGRect) -> CGRect {
        func clamped(_ point: CGPoint) -> CGPoint {
            CGPoint(x: min(max(point.x, display.minX), display.maxX).rounded(),
                    y: min(max(point.y, display.minY), display.maxY).rounded())
        }
        let (a, b) = (clamped(start), clamped(end))
        return CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y))
    }

    /// `dragBand`, or nil if it is smaller than the minimum size.
    public static func dragRect(from start: CGPoint, to end: CGPoint, in display: CGRect) -> CGRect? {
        let band = dragBand(from: start, to: end, in: display)
        return band.width >= minimumSize.width && band.height >= minimumSize.height ? band : nil
    }

    /// The frame of an outline around the region, pulled in where it would be off the display, under the menu bar or
    /// under the Dock. `visible` is the display without those two. A side that is level with the Dock stays there.
    public static func visibleOutline(of region: CGRect, border: CGFloat, display: CGRect, visible: CGRect) -> CGRect {
        let minX = max(region.minX - border, region.minX < visible.minX ? display.minX : visible.minX)
        let maxX = min(region.maxX + border, region.maxX > visible.maxX ? display.maxX : visible.maxX)
        let minY = max(region.minY - border, region.minY < visible.minY ? display.minY : visible.minY)
        let maxY = min(region.maxY + border, visible.maxY)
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
