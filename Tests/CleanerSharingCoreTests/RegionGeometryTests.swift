import CoreGraphics
import Testing
@testable import CleanerSharingCore

private let primary = CGRect(x: 0, y: 0, width: 5120, height: 1440)

@Test func localRectFlipsToTopLeftOrigin() {
    let region = CGRect(x: 100, y: 200, width: 1920, height: 1080)
    #expect(RegionGeometry.displayLocalRect(region, in: primary)
        == CGRect(x: 100, y: 160, width: 1920, height: 1080))
}

@Test func localRectOnDisplaysLeftOfAndAbovePrimary() {
    let left = CGRect(x: -1512, y: 300, width: 1512, height: 982)
    #expect(RegionGeometry.displayLocalRect(CGRect(x: -1500, y: 400, width: 800, height: 600), in: left)
        == CGRect(x: 12, y: 282, width: 800, height: 600))
    let above = CGRect(x: 0, y: 1440, width: 1920, height: 1080)
    #expect(RegionGeometry.displayLocalRect(CGRect(x: 10, y: 1920, width: 800, height: 600), in: above)
        == CGRect(x: 10, y: 0, width: 800, height: 600))
}

@Test func clampMovesInsideAndShrinksOversized() {
    #expect(RegionGeometry.clamp(CGRect(x: 5000, y: -50, width: 1920, height: 1080), to: primary)
        == CGRect(x: 3200, y: 0, width: 1920, height: 1080))
    #expect(RegionGeometry.clamp(CGRect(x: 0, y: 0, width: 9000, height: 2000), to: primary) == primary)
}

@Test func resizeKeepsOppositeCornerFixed() {
    let region = CGRect(x: 1000, y: 200, width: 1000, height: 800)
    #expect(RegionGeometry.resize(region, corner: .topRight, by: CGVector(dx: 50, dy: 20), in: primary)
        == CGRect(x: 1000, y: 200, width: 1050, height: 820))
    #expect(RegionGeometry.resize(region, corner: .bottomLeft, by: CGVector(dx: 50, dy: 20), in: primary)
        == CGRect(x: 1050, y: 220, width: 950, height: 780))
}

@Test func resizeHonoursMinimumAndDisplayEdge() {
    let region = CGRect(x: 1000, y: 200, width: 1000, height: 800)
    #expect(RegionGeometry.resize(region, corner: .bottomLeft, by: CGVector(dx: 5000, dy: 5000), in: primary)
        == CGRect(x: 1680, y: 820, width: 320, height: 180))
    #expect(RegionGeometry.resize(region, corner: .topRight, by: CGVector(dx: 9000, dy: 9000), in: primary)
        == CGRect(x: 1000, y: 200, width: 4120, height: 1240))
}

@Test func hitZones() {
    let bounds = CGRect(x: 0, y: 0, width: 400, height: 300)
    func zone(_ x: CGFloat, _ y: CGFloat) -> HitZone? {
        RegionGeometry.hitZone(at: CGPoint(x: x, y: y), in: bounds, border: 6, cornerLength: 24)
    }
    #expect(zone(2, 2) == .corner(.bottomLeft))
    #expect(zone(398, 280) == .corner(.topRight))
    #expect(zone(10, 298) == .corner(.topLeft))
    #expect(zone(390, 3) == .corner(.bottomRight))
    #expect(zone(200, 3) == .edge)
    #expect(zone(3, 150) == .edge)
    #expect(zone(200, 150) == nil)
    #expect(zone(15, 15) == nil)
}

// MARK: Aspect ratio

private let ratios: [(AspectRatio, CGFloat)] = [(.sixteenNine, 16.0 / 9), (.sixteenTen, 1.6), (.fourThree, 4.0 / 3)]

private func expectRatio(_ rect: CGRect, _ ratio: CGFloat, sourceLocation: SourceLocation = #_sourceLocation) {
    #expect(abs(rect.width / rect.height - ratio) < 1 / rect.height + 0.001, sourceLocation: sourceLocation)
}

@Test func applyFreeLeavesRegion() {
    let region = CGRect(x: 10, y: 20, width: 500, height: 400)
    #expect(RegionGeometry.apply(.free, to: region, in: primary) == region)
}

@Test func applyKeepsHeightAndCentre() {
    let region = CGRect(x: 1000, y: 200, width: 1000, height: 800)
    #expect(RegionGeometry.apply(.sixteenNine, to: region, in: primary)
        == CGRect(x: 1000 + 500 - 711, y: 200, width: 1422, height: 800))
    #expect(RegionGeometry.apply(.fourThree, to: region, in: primary)
        == CGRect(x: 1500 - 533, y: 200, width: 1067, height: 800))
    for (ratio, value) in ratios {
        let result = RegionGeometry.apply(ratio, to: region, in: primary)
        #expect(result.height == 800 && abs(result.midX - 1500) <= 1 && result.midY == 600)
        expectRatio(result, value)
    }
}

@Test func applyLeavesConformingRegion() {
    // 1002 x 564 is what a locked resize to width 1002 gives; 564 x 16/9 rounds to 1003.
    let region = CGRect(x: 1000, y: 200, width: 1002, height: 564)
    #expect(RegionGeometry.apply(.sixteenNine, to: region, in: primary) == region)
}

@Test func applyShrinksWhenTooWide() {
    let display = CGRect(x: 0, y: 0, width: 1000, height: 1000)
    let region = CGRect(x: 100, y: 100, width: 600, height: 800)
    #expect(RegionGeometry.apply(.fourThree, to: region, in: display) == CGRect(x: 0, y: 125, width: 1000, height: 750))
    let wide = RegionGeometry.apply(.sixteenNine, to: region, in: display)
    #expect(wide.size == CGSize(width: 1000, height: 563) && display.contains(wide))
}

@Test func applyClampsAtEdges() {
    let region = CGRect(x: 4800, y: 1200, width: 300, height: 400)
    let result = RegionGeometry.apply(.sixteenNine, to: region, in: primary)
    #expect(result == CGRect(x: 5120 - 711, y: 1440 - 400, width: 711, height: 400))
    #expect(primary.contains(result))
}

@Test func applyNeverBelowMinimum() {
    let region = CGRect(x: 1000, y: 500, width: 100, height: 50)
    for (ratio, value) in ratios {
        let result = RegionGeometry.apply(ratio, to: region, in: primary)
        #expect(result.width >= 320 && result.height >= 180)
        expectRatio(result, value)
    }
    #expect(RegionGeometry.apply(.sixteenNine, to: region, in: primary).size == CGSize(width: 320, height: 180))
    #expect(RegionGeometry.apply(.fourThree, to: region, in: primary).size == CGSize(width: 320, height: 240))
}

@Test func clampKeepingRatioRestoresRatioOnSmallerDisplay() {
    let small = CGRect(x: 0, y: 0, width: 1000, height: 600)
    let moved = CGRect(x: 900, y: 100, width: 1920, height: 1080)
    let result = RegionGeometry.clamp(moved, to: small, keeping: .sixteenNine)
    #expect(small.contains(result))
    expectRatio(result, 16.0 / 9)
    let fits = CGRect(x: 900, y: 100, width: 800, height: 450)
    #expect(RegionGeometry.clamp(fits, to: small, keeping: .sixteenNine) == CGRect(x: 200, y: 100, width: 800, height: 450))
}

@Test func lockedResizeFromEachCorner() {
    let region = CGRect(x: 1000, y: 200, width: 1600, height: 900)
    let ratio = AspectRatio.sixteenNine
    func resized(_ corner: Corner, _ dx: CGFloat) -> CGRect {
        RegionGeometry.resize(region, corner: corner, by: CGVector(dx: dx, dy: 77), in: primary, keeping: ratio)
    }
    #expect(resized(.topRight, 160) == CGRect(x: 1000, y: 200, width: 1760, height: 990))
    #expect(resized(.bottomRight, 160) == CGRect(x: 1000, y: 1100 - 990, width: 1760, height: 990))
    #expect(resized(.topLeft, -160) == CGRect(x: 2600 - 1760, y: 200, width: 1760, height: 990))
    #expect(resized(.bottomLeft, -160) == CGRect(x: 2600 - 1760, y: 1100 - 990, width: 1760, height: 990))
    #expect(resized(.topRight, -160) == CGRect(x: 1000, y: 200, width: 1440, height: 810))
}

@Test func lockedResizeStopsAtDisplayEdges() {
    let region = CGRect(x: 1000, y: 200, width: 1600, height: 900)
    let ratio = AspectRatio.sixteenNine
    // Top edge is the limit: room above is 1240, so width <= 2204.
    let top = RegionGeometry.resize(region, corner: .topRight, by: CGVector(dx: 9000, dy: 0), in: primary, keeping: ratio)
    #expect(top == CGRect(x: 1000, y: 200, width: 2204, height: 1240))
    // Left edge is the limit.
    let leftRegion = CGRect(x: 300, y: 200, width: 1600, height: 900)
    let left = RegionGeometry.resize(leftRegion, corner: .topLeft, by: CGVector(dx: -9000, dy: 0), in: primary, keeping: ratio)
    #expect(left == CGRect(x: 0, y: 200, width: 1900, height: 1069))
    // Bottom corner drags toward the bottom edge.
    let bottom = RegionGeometry.resize(region, corner: .bottomRight, by: CGVector(dx: 9000, dy: 0), in: primary, keeping: ratio)
    #expect(bottom == CGRect(x: 1000, y: 0, width: 1955, height: 1100))
    // Right edge is the limit.
    let right = RegionGeometry.resize(CGRect(x: 4000, y: 200, width: 800, height: 450), corner: .topRight,
                                      by: CGVector(dx: 9000, dy: 0), in: primary, keeping: ratio)
    #expect(right == CGRect(x: 4000, y: 200, width: 1120, height: 630))
}

@Test func lockedResizeStopsAtMinimumSize() {
    let region = CGRect(x: 1000, y: 200, width: 1600, height: 900)
    for (ratio, value) in ratios {
        for corner in [Corner.topLeft, .topRight, .bottomLeft, .bottomRight] {
            let result = RegionGeometry.resize(region, corner: corner, by: CGVector(dx: corner.isLeft ? 9000 : -9000, dy: 0),
                                               in: primary, keeping: ratio)
            #expect(result.width == 320 && result.height >= 180)
            expectRatio(result, value)
            #expect(primary.contains(result))
        }
    }
    let corner = RegionGeometry.resize(region, corner: .topRight, by: CGVector(dx: -9000, dy: 0), in: primary, keeping: .sixteenNine)
    #expect(corner == CGRect(x: 1000, y: 200, width: 320, height: 180))
}

@Test func dragRectIsTheSameForEveryDragDirection() {
    let a = CGPoint(x: 1000, y: 300), b = CGPoint(x: 1800, y: 800)
    let expected = CGRect(x: 1000, y: 300, width: 800, height: 500)
    for (from, to) in [(a, b), (b, a), (CGPoint(x: a.x, y: b.y), CGPoint(x: b.x, y: a.y)), (CGPoint(x: b.x, y: a.y), CGPoint(x: a.x, y: b.y))] {
        #expect(RegionGeometry.dragRect(from: from, to: to, in: primary) == expected)
    }
}

@Test func dragRectClampsToTheDisplay() {
    #expect(RegionGeometry.dragRect(from: CGPoint(x: 4000, y: 1000), to: CGPoint(x: 9000, y: 5000), in: primary)
        == CGRect(x: 4000, y: 1000, width: 1120, height: 440))
    #expect(RegionGeometry.dragRect(from: CGPoint(x: 400, y: 500), to: CGPoint(x: -300, y: -300), in: primary)
        == CGRect(x: 0, y: 0, width: 400, height: 500))
    let left = CGRect(x: -1512, y: 300, width: 1512, height: 982)
    #expect(RegionGeometry.dragRect(from: CGPoint(x: -1400, y: 400), to: CGPoint(x: 200, y: 900), in: left)
        == CGRect(x: -1400, y: 400, width: 1400, height: 500))
}

@Test func dragRectUsesWholePoints() {
    #expect(RegionGeometry.dragRect(from: CGPoint(x: 100.4, y: 200.6), to: CGPoint(x: 900.5, y: 700.2), in: primary)
        == CGRect(x: 100, y: 201, width: 801, height: 499))
}

@Test func dragRectIsNilBelowTheMinimum() {
    let from = CGPoint(x: 500, y: 500)
    #expect(RegionGeometry.dragRect(from: from, to: from, in: primary) == nil)
    #expect(RegionGeometry.dragRect(from: from, to: CGPoint(x: 819, y: 900), in: primary) == nil)
    #expect(RegionGeometry.dragRect(from: from, to: CGPoint(x: 1200, y: 679), in: primary) == nil)
    #expect(RegionGeometry.dragRect(from: from, to: CGPoint(x: 820, y: 680), in: primary)
        == CGRect(x: 500, y: 500, width: 320, height: 180))
}

@Test func dragBandIgnoresTheMinimum() {
    let from = CGPoint(x: 500, y: 500)
    #expect(RegionGeometry.dragBand(from: from, to: CGPoint(x: 510, y: 480), in: primary)
        == CGRect(x: 500, y: 480, width: 10, height: 20))
}

// MARK: - Fit to zone

@Test func flipUsesPrimaryHeightWithDisplaysAboveAndLeft() {
    let height: CGFloat = 1440
    let onPrimary = CGRect(x: 100, y: 200, width: 800, height: 600)
    #expect(FitToZone.flip(onPrimary, primaryHeight: height) == CGRect(x: 100, y: 640, width: 800, height: 600))
    // A display above the primary has negative top-left y; one to the left has negative x.
    let above = CGRect(x: 10, y: 2000, width: 400, height: 300)
    #expect(FitToZone.flip(above, primaryHeight: height) == CGRect(x: 10, y: -860, width: 400, height: 300))
    let left = CGRect(x: -1500, y: 400, width: 800, height: 600)
    #expect(FitToZone.flip(left, primaryHeight: height) == CGRect(x: -1500, y: 440, width: 800, height: 600))
    for rect in [onPrimary, above, left] {
        #expect(FitToZone.flip(FitToZone.flip(rect, primaryHeight: height), primaryHeight: height) == rect)
    }
}

@Test func targetAvoidsMenuBarAndDock() {
    let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
    let bottomDock = CGRect(x: 0, y: 70, width: 1920, height: 985)
    #expect(FitToZone.target(zone: screen, visibleFrame: bottomDock) == bottomDock)
    let leftDock = CGRect(x: 60, y: 0, width: 1860, height: 1055)
    #expect(FitToZone.target(zone: screen, visibleFrame: leftDock) == leftDock)
    let inside = CGRect(x: 200, y: 200, width: 800, height: 600)
    #expect(FitToZone.target(zone: inside, visibleFrame: bottomDock) == inside)
}

@Test func offerRequiresMoveCentreInZoneAndNotFitted() {
    let zone = CGRect(x: 100, y: 100, width: 1000, height: 600)
    let target = zone
    let before = CGRect(x: 300, y: 200, width: 400, height: 300)
    let moved = before.offsetBy(dx: 50, dy: 0)
    #expect(FitToZone.shouldOffer(before: before, after: moved, zone: zone, target: target))
    // Resized in place also counts as changed.
    #expect(FitToZone.shouldOffer(before: before, after: before.insetBy(dx: -10, dy: -10), zone: zone, target: target))
    // A plain click leaves the bounds alone.
    #expect(!FitToZone.shouldOffer(before: before, after: before, zone: zone, target: target))
    // Centre outside the zone, even though the window overlaps it.
    let out = CGRect(x: -200, y: 200, width: 400, height: 300)
    #expect(!FitToZone.shouldOffer(before: before, after: out, zone: zone, target: target))
    // Already within 1 pt of the target.
    #expect(!FitToZone.shouldOffer(before: before, after: target.offsetBy(dx: 1, dy: -1), zone: zone, target: target))
    #expect(FitToZone.shouldOffer(before: before, after: target.offsetBy(dx: 2, dy: 0), zone: zone, target: target))
}

@Test func placementCentresSmallerAndAlignsLargerTopLeft() {
    let target = CGRect(x: 100, y: 100, width: 1000, height: 600)
    #expect(FitToZone.placement(of: CGSize(width: 800, height: 400), in: target)
        == CGRect(x: 200, y: 200, width: 800, height: 400))
    #expect(FitToZone.placement(of: CGSize(width: 1000, height: 600), in: target) == target)
    // Larger: the top edge (maxY in AppKit) and left edge line up.
    #expect(FitToZone.placement(of: CGSize(width: 1200, height: 700), in: target)
        == CGRect(x: 100, y: 0, width: 1200, height: 700))
    #expect(FitToZone.placement(of: CGSize(width: 1200, height: 400), in: target)
        == CGRect(x: 100, y: 300, width: 1200, height: 400))
    #expect(FitToZone.centred(CGSize(width: 1200, height: 700), in: target)
        == CGRect(x: 0, y: 50, width: 1200, height: 700))
}

@Test func resizeFromBelowTheMinimumDoesNotJump() {
    let small = CGRect(x: 0, y: 75, width: 171, height: 98)
    #expect(RegionGeometry.resize(small, corner: .topRight, by: CGVector(dx: 1, dy: 2), in: primary)
        == CGRect(x: 0, y: 75, width: 172, height: 100))
    #expect(RegionGeometry.resize(small, corner: .topRight, by: CGVector(dx: -50, dy: -50), in: primary) == small)
}

@Test func outlineIsPulledInOnlyWhereItWouldBeHidden() {
    func outline(_ region: CGRect, dock: CGFloat = 75) -> CGRect {
        RegionGeometry.visibleOutline(of: region, border: 6, display: primary,
                                      visible: CGRect(x: 0, y: dock, width: 5120, height: 1410 - dock))
    }
    #expect(outline(CGRect(x: 100, y: 100, width: 800, height: 600)) == CGRect(x: 94, y: 94, width: 812, height: 612))
    // A centre third, with and without the Dock.
    #expect(outline(CGRect(x: 1707, y: 75, width: 1706, height: 1335)) == CGRect(x: 1701, y: 75, width: 1718, height: 1335))
    #expect(outline(CGRect(x: 1707, y: 0, width: 1706, height: 1410), dock: 0) == CGRect(x: 1701, y: 0, width: 1718, height: 1410))
    // Includes the Dock, so the outline goes around it.
    #expect(outline(primary) == CGRect(x: 0, y: 0, width: 5120, height: 1410))
}
