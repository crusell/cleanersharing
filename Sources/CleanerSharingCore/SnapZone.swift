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

    /// `visible` is the display without the menu bar and the Dock, in AppKit global coordinates.
    public func rect(in visible: CGRect, standing: Bool, sizes: SnapSizes = SnapSizes()) -> CGRect {
        func cut(x x0: CGFloat, _ x1: CGFloat, y y0: CGFloat = 0, _ y1: CGFloat = 1) -> CGRect {
            // Rounds the edges, not the sizes, so neighbours meet. y counts down from the top, as in CleanerSnap.
            let left = (visible.minX + visible.width * x0).rounded(), right = (visible.minX + visible.width * x1).rounded()
            let top = visible.maxY - (visible.height * y0).rounded(), bottom = visible.maxY - (visible.height * y1).rounded()
            return CGRect(x: left, y: bottom, width: right - left, height: top - bottom)
        }
        let half = sizes.half, first = sizes.thirds[0], second = sizes.thirds[1]
        return switch self {
        case .leftHalf: cut(x: 0, half)
        case .rightHalf: cut(x: half, 1)
        case .topHalf: cut(x: 0, 1, y: 0, half)
        case .bottomHalf: cut(x: 0, 1, y: half, 1)
        case .leftThird: standing ? cut(x: 0, 1, y: 0, first) : cut(x: 0, first)
        case .centreThird: standing ? cut(x: 0, 1, y: first, second) : cut(x: first, second)
        case .rightThird: standing ? cut(x: 0, 1, y: second, 1) : cut(x: second, 1)
        case .leftTwoThirds: cut(x: 0, 2 / 3)
        case .rightTwoThirds: cut(x: 1 / 3, 1)
        case .topLeft: cut(x: 0, 1 / 2, y: 0, 1 / 2)
        case .topRight: cut(x: 1 / 2, 1, y: 0, 1 / 2)
        case .bottomLeft: cut(x: 0, 1 / 2, y: 1 / 2, 1)
        case .bottomRight: cut(x: 1 / 2, 1, y: 1 / 2, 1)
        }
    }
}
