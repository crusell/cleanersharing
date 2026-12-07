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
