import CoreGraphics

/// The places CleanerSnap puts windows. A copy of its `Targets.swift`: they are fixed, so there is nothing to ask it for.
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
    public func rect(in visible: CGRect, standing: Bool) -> CGRect {
        func cut(x x0: CGFloat, _ x1: CGFloat, y y0: CGFloat = 0, _ y1: CGFloat = 1) -> CGRect {
            // Rounds the edges, not the sizes, so neighbours meet. y counts down from the top, as in CleanerSnap.
            let left = (visible.minX + visible.width * x0).rounded(), right = (visible.minX + visible.width * x1).rounded()
            let top = visible.maxY - (visible.height * y0).rounded(), bottom = visible.maxY - (visible.height * y1).rounded()
            return CGRect(x: left, y: bottom, width: right - left, height: top - bottom)
        }
        return switch self {
        case .leftHalf: cut(x: 0, 1 / 2)
        case .rightHalf: cut(x: 1 / 2, 1)
        case .topHalf: cut(x: 0, 1, y: 0, 1 / 2)
        case .bottomHalf: cut(x: 0, 1, y: 1 / 2, 1)
        case .leftThird: standing ? cut(x: 0, 1, y: 0, 1 / 3) : cut(x: 0, 1 / 3)
        case .centreThird: standing ? cut(x: 0, 1, y: 1 / 3, 2 / 3) : cut(x: 1 / 3, 2 / 3)
        case .rightThird: standing ? cut(x: 0, 1, y: 2 / 3, 1) : cut(x: 2 / 3, 1)
        case .leftTwoThirds: cut(x: 0, 2 / 3)
        case .rightTwoThirds: cut(x: 1 / 3, 1)
        case .topLeft: cut(x: 0, 1 / 2, y: 0, 1 / 2)
        case .topRight: cut(x: 1 / 2, 1, y: 0, 1 / 2)
        case .bottomLeft: cut(x: 0, 1 / 2, y: 1 / 2, 1)
        case .bottomRight: cut(x: 1 / 2, 1, y: 1 / 2, 1)
        }
    }
}
