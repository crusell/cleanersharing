import CoreGraphics

/// Where CleanerSnap's halves and thirds meet, from 0 to 1. Its users can set the sizes.
public struct SnapSizes: Sendable {
    var half: CGFloat = 1 / 2
    var thirds: [CGFloat] = [1 / 3, 2 / 3]

    /// From the percentages CleanerSnap saves, as in its `Split.swift`. Missing or unusable ones mean even parts.
    public init(halves: [Int]? = nil, thirds: [Int]? = nil) {
        func isUsable(_ parts: [Int], _ count: Int) -> Bool {
            parts.count == count && parts.allSatisfy { (10...100).contains($0) } && parts.reduce(0, +) == 100
        }
        if let halves, isUsable(halves, 2) { half = CGFloat(halves[0]) / 100 }
        // 33, 34, 33 stands for exact thirds.
        if let thirds, isUsable(thirds, 3), thirds != [33, 34, 33] {
            self.thirds = [CGFloat(thirds[0]) / 100, CGFloat(thirds[0] + thirds[1]) / 100]
        }
    }
}

/// The places CleanerSnap puts windows: a copy of its `Targets.swift`.
public enum SnapZone: CaseIterable, Sendable {
    case leftHalf, rightHalf, topHalf, bottomHalf
    case leftThird, centreThird, rightThird
    case leftTwoThirds, rightTwoThirds
    case topLeft, topRight, bottomLeft, bottomRight

    /// In menu order, one group per section.
    public static let groups: [[SnapZone]] = [
        [.leftHalf, .rightHalf, .topHalf, .bottomHalf],
        [.leftThird, .centreThird, .rightThird],
        [.leftTwoThirds, .rightTwoThirds],
        [.topLeft, .topRight, .bottomLeft, .bottomRight],
    ]

    /// On a standing display (taller than wide) the thirds go from top to bottom.
    public func title(standing: Bool) -> String {
        switch self {
        case .leftHalf: "Left Half"
        case .rightHalf: "Right Half"
        case .topHalf: "Top Half"
        case .bottomHalf: "Bottom Half"
        case .leftThird: standing ? "Top Third" : "Left Third"
        case .centreThird: standing ? "Middle Third" : "Center Third"
        case .rightThird: standing ? "Bottom Third" : "Right Third"
        case .leftTwoThirds: "Left Two Thirds"
        case .rightTwoThirds: "Right Two Thirds"
        case .topLeft: "Top Left Quarter"
        case .topRight: "Top Right Quarter"
        case .bottomLeft: "Bottom Left Quarter"
        case .bottomRight: "Bottom Right Quarter"
        }
    }

    /// `visible` is the display without the menu bar and the Dock. It and the result are in top-left global
    /// coordinates, as in CleanerSnap, so that both round the same way.
    public func rect(in visible: CGRect, standing: Bool, sizes: SnapSizes) -> CGRect {
        func cut(x x0: CGFloat, _ x1: CGFloat, y y0: CGFloat = 0, _ y1: CGFloat = 1) -> CGRect {
            // Rounds the edges, not the sizes, so neighbours meet.
            let left = (visible.minX + visible.width * x0).rounded(), right = (visible.minX + visible.width * x1).rounded()
            let top = (visible.minY + visible.height * y0).rounded(), bottom = (visible.minY + visible.height * y1).rounded()
            return CGRect(x: left, y: top, width: right - left, height: bottom - top)
        }
        func third(_ start: CGFloat, _ end: CGFloat) -> CGRect {
            standing ? cut(x: 0, 1, y: start, end) : cut(x: start, end)
        }
        let half = sizes.half, first = sizes.thirds[0], second = sizes.thirds[1]
        return switch self {
        case .leftHalf: cut(x: 0, half)
        case .rightHalf: cut(x: half, 1)
        case .topHalf: cut(x: 0, 1, y: 0, half)
        case .bottomHalf: cut(x: 0, 1, y: half, 1)
        case .leftThird: third(0, first)
        case .centreThird: third(first, second)
        case .rightThird: third(second, 1)
        case .leftTwoThirds: cut(x: 0, 2 / 3)
        case .rightTwoThirds: cut(x: 1 / 3, 1)
        case .topLeft: cut(x: 0, 1 / 2, y: 0, 1 / 2)
        case .topRight: cut(x: 1 / 2, 1, y: 0, 1 / 2)
        case .bottomLeft: cut(x: 0, 1 / 2, y: 1 / 2, 1)
        case .bottomRight: cut(x: 1 / 2, 1, y: 1 / 2, 1)
        }
    }
}
