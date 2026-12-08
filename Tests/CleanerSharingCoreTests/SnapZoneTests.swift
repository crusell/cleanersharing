import CoreGraphics
import Testing
@testable import CleanerSharingCore

// 5120x1440 with a 30 pt menu bar and a 75 pt Dock, in top-left coordinates.
private let visible = CGRect(x: 0, y: 30, width: 5120, height: 1335)

@Test func snapZonesOnAWideDisplay() {
    func rect(_ zone: SnapZone) -> CGRect { zone.rect(in: visible, standing: false, sizes: SnapSizes()) }
    #expect(rect(.leftHalf) == CGRect(x: 0, y: 30, width: 2560, height: 1335))
    #expect(rect(.topHalf) == CGRect(x: 0, y: 30, width: 5120, height: 668))
    #expect(rect(.bottomHalf) == CGRect(x: 0, y: 698, width: 5120, height: 667))
    #expect(rect(.rightTwoThirds) == CGRect(x: 1707, y: 30, width: 3413, height: 1335))
    #expect(rect(.topLeft) == CGRect(x: 0, y: 30, width: 2560, height: 668))
    #expect(rect(.bottomRight) == CGRect(x: 2560, y: 698, width: 2560, height: 667))
    #expect(rect(.leftThird).maxX == rect(.centreThird).minX)
    #expect(rect(.centreThird).maxX == rect(.rightThird).minX)
    #expect(rect(.rightThird).maxX == 5120)
}

@Test func snapThirdsGoTopToBottomOnAStandingDisplay() {
    let display = CGRect(x: -1440, y: 0, width: 1440, height: 2520)
    #expect(SnapZone.leftThird.rect(in: display, standing: true, sizes: SnapSizes()) == CGRect(x: -1440, y: 0, width: 1440, height: 840))
    #expect(SnapZone.rightThird.rect(in: display, standing: true, sizes: SnapSizes()) == CGRect(x: -1440, y: 1680, width: 1440, height: 840))
}

@Test func everySnapZoneIsInTheMenu() {
    #expect(SnapZone.groups.joined().count == SnapZone.allCases.count)
    #expect(Set(SnapZone.groups.joined()) == Set(SnapZone.allCases))
}

@Test func snapZonesUseTheSizesSetInCleanerSnap() {
    let sizes = SnapSizes(halves: [60, 40], thirds: [25, 50, 25])
    func rect(_ zone: SnapZone) -> CGRect { zone.rect(in: visible, standing: false, sizes: sizes) }
    #expect(rect(.leftHalf) == CGRect(x: 0, y: 30, width: 3072, height: 1335))
    #expect(rect(.bottomHalf) == CGRect(x: 0, y: 831, width: 5120, height: 534))
    #expect(rect(.centreThird) == CGRect(x: 1280, y: 30, width: 2560, height: 1335))
    #expect(rect(.leftTwoThirds).width == 3413)
    #expect(rect(.topLeft).width == 2560)
}

@Test(arguments: [[33, 34, 33], [50, 50], [5, 90, 5], [30, 30, 30], [Int.max, 1, 1]])
func evenThirdsForTheDefaultAndUnusableSizes(parts: [Int]) {
    #expect(SnapSizes(thirds: parts).thirds == [1 / 3, 2 / 3])
}

/// CleanerSnap rounds global coordinates, so half a point goes up, not down, on a display above the primary one.
@Test func snapZonesRoundLikeCleanerSnapAboveThePrimaryDisplay() {
    let above = CGRect(x: 0, y: -1410, width: 2560, height: 1335)
    #expect(SnapZone.topHalf.rect(in: above, standing: false, sizes: SnapSizes()) == CGRect(x: 0, y: -1410, width: 2560, height: 667))
}
