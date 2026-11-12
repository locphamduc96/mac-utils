// MIT License
// Copyright (c) 2026 MacUtils
// Layout behaviour modelled on Rectangle (https://github.com/rxhanson/Rectangle), MIT License; the math is our own.

import CoreGraphics

public enum WindowActionGroup: String, CaseIterable, Sendable {
    case halves
    case corners
    case thirds
    case size
    case displays
}

public enum WindowAction: String, CaseIterable, Codable, Sendable {
    case leftHalf
    case rightHalf
    case topHalf
    case bottomHalf
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight
    case firstThird
    case centerThird
    case lastThird
    case firstTwoThirds
    case lastTwoThirds
    case maximize
    case almostMaximize
    case maximizeHeight
    case center
    case centerHalf
    case centerTwoThirds
    case larger
    case smaller
    case restore
    case nextDisplay
    case previousDisplay

    public var group: WindowActionGroup {
        switch self {
        case .leftHalf, .rightHalf, .topHalf, .bottomHalf:
            return .halves
        case .topLeft, .topRight, .bottomLeft, .bottomRight:
            return .corners
        case .firstThird, .centerThird, .lastThird, .firstTwoThirds, .lastTwoThirds:
            return .thirds
        case .maximize, .almostMaximize, .maximizeHeight, .center, .centerHalf, .centerTwoThirds, .larger, .smaller,
             .restore:
            return .size
        case .nextDisplay, .previousDisplay:
            return .displays
        }
    }

    /// Repeating these on a window already in place puts it back where it was.
    public var restoresOnRepeat: Bool {
        switch self {
        case .larger, .smaller, .restore, .nextDisplay, .previousDisplay:
            return false
        default:
            return true
        }
    }
}

public enum WindowLayout {
    public static let almostMaximizeRatio: CGFloat = 0.9
    /// Step of larger / smaller on each side.
    public static let resizeStep: CGFloat = 30
    public static let minimumSize = CGSize(width: 200, height: 150)

    /// Target frame in AppKit coordinates (origin bottom-left) inside `screen` (a visible frame); nil for actions that
    /// need more than one screen or the window's history (restore, next / previous display).
    public static func frame(for action: WindowAction, window: CGRect, screen: CGRect) -> CGRect? {
        let landscape = screen.width >= screen.height
        switch action {
        case .leftHalf:
            return CGRect(x: screen.minX, y: screen.minY, width: floor(screen.width / 2), height: screen.height)
        case .rightHalf:
            let left = floor(screen.width / 2)
            return CGRect(x: screen.minX + left, y: screen.minY, width: screen.width - left, height: screen.height)
        case .topHalf:
            let bottom = floor(screen.height / 2)
            return CGRect(x: screen.minX, y: screen.minY + bottom, width: screen.width, height: screen.height - bottom)
        case .bottomHalf:
            return CGRect(x: screen.minX, y: screen.minY, width: screen.width, height: floor(screen.height / 2))
        case .topLeft, .topRight, .bottomLeft, .bottomRight:
            return corner(action, in: screen)
        case .firstThird:
            return thirds(screen, landscape: landscape, start: 0, count: 1)
        case .centerThird:
            return thirds(screen, landscape: landscape, start: 1, count: 1)
        case .lastThird:
            return thirds(screen, landscape: landscape, start: 2, count: 1)
        case .firstTwoThirds:
            return thirds(screen, landscape: landscape, start: 0, count: 2)
        case .lastTwoThirds:
            return thirds(screen, landscape: landscape, start: 1, count: 2)
        case .maximize:
            return screen
        case .almostMaximize:
            return centered(
                CGSize(width: round(screen.width * almostMaximizeRatio), height: round(screen.height * almostMaximizeRatio)),
                in: screen
            )
        case .maximizeHeight:
            return CGRect(x: window.minX, y: screen.minY, width: window.width, height: screen.height)
        case .center:
            return centered(
                CGSize(width: min(window.width, screen.width), height: min(window.height, screen.height)),
                in: screen
            )
        case .centerHalf:
            return landscape
                ? CGRect(x: screen.minX + floor(screen.width / 4), y: screen.minY, width: screen.width / 2, height: screen.height)
                : CGRect(x: screen.minX, y: screen.minY + floor(screen.height / 4), width: screen.width, height: screen.height / 2)
        case .centerTwoThirds:
            // Portrait screens split the height, as Rectangle does.
            return landscape
                ? CGRect(x: screen.minX + floor(screen.width / 3) / 2, y: screen.minY, width: screen.width / 3 * 2, height: screen.height)
                : CGRect(x: screen.minX, y: screen.minY + floor(screen.height / 3) / 2, width: screen.width, height: screen.height / 3 * 2)
        case .larger:
            return window.insetBy(dx: -resizeStep, dy: -resizeStep).intersection(screen)
        case .smaller:
            let width = max(window.width - 2 * resizeStep, min(minimumSize.width, window.width))
            let height = max(window.height - 2 * resizeStep, min(minimumSize.height, window.height))
            return CGRect(x: window.midX - width / 2, y: window.midY - height / 2, width: width, height: height)
        case .restore, .nextDisplay, .previousDisplay:
            return nil
        }
    }

    /// The window moved to another screen, keeping its position and size relative to the visible frame.
    public static func moved(_ window: CGRect, from source: CGRect, to target: CGRect) -> CGRect {
        let scaleX = target.width / source.width
        let scaleY = target.height / source.height
        var frame = CGRect(
            x: target.minX + (window.minX - source.minX) * scaleX,
            y: target.minY + (window.minY - source.minY) * scaleY,
            width: window.width * scaleX,
            height: window.height * scaleY
        ).integral
        frame.size.width = min(frame.width, target.width)
        frame.size.height = min(frame.height, target.height)
        frame.origin.x = min(max(frame.minX, target.minX), target.maxX - frame.width)
        frame.origin.y = min(max(frame.minY, target.minY), target.maxY - frame.height)
        return frame
    }

    /// Frames within a couple of points count as equal: apps round sizes to their own steps (terminal cells).
    public static func isClose(_ lhs: CGRect, _ rhs: CGRect, tolerance: CGFloat = 2) -> Bool {
        abs(lhs.minX - rhs.minX) <= tolerance && abs(lhs.minY - rhs.minY) <= tolerance
            && abs(lhs.width - rhs.width) <= tolerance && abs(lhs.height - rhs.height) <= tolerance
    }

    /// Index of the screen sharing the largest area with `windowFrame`; nil when it overlaps none.
    public static func screenIndex(for windowFrame: CGRect, screenFrames: [CGRect]) -> Int? {
        var best: (index: Int, area: CGFloat)?
        for (index, screenFrame) in screenFrames.enumerated() {
            let overlap = screenFrame.intersection(windowFrame)
            guard !overlap.isNull else {
                continue
            }
            let area = overlap.width * overlap.height
            if area > (best?.area ?? 0) {
                best = (index, area)
            }
        }
        return best?.index
    }

    /// Converts between AppKit (bottom-left origin) and Accessibility (top-left origin) coordinates.
    /// The conversion is its own inverse.
    public static func flipped(_ rect: CGRect, primaryScreenMaxY: CGFloat) -> CGRect {
        CGRect(x: rect.minX, y: primaryScreenMaxY - rect.maxY, width: rect.width, height: rect.height)
    }

    private static func corner(_ action: WindowAction, in screen: CGRect) -> CGRect {
        let leftWidth = floor(screen.width / 2)
        let bottomHeight = floor(screen.height / 2)
        let left = action == .topLeft || action == .bottomLeft
        let top = action == .topLeft || action == .topRight
        return CGRect(
            x: left ? screen.minX : screen.minX + leftWidth,
            y: top ? screen.minY + bottomHeight : screen.minY,
            width: left ? leftWidth : screen.width - leftWidth,
            height: top ? screen.height - bottomHeight : bottomHeight
        )
    }

    /// `count` thirds starting at third `start`: left to right on landscape screens, top to bottom on portrait ones.
    private static func thirds(_ screen: CGRect, landscape: Bool, start: Int, count: Int) -> CGRect {
        if landscape {
            let third = screen.width / 3
            return CGRect(
                x: screen.minX + round(third * CGFloat(start)),
                y: screen.minY,
                width: round(third * CGFloat(start + count)) - round(third * CGFloat(start)),
                height: screen.height
            )
        }
        let third = screen.height / 3
        let top = round(third * CGFloat(start))
        let bottom = round(third * CGFloat(start + count))
        return CGRect(x: screen.minX, y: screen.maxY - bottom, width: screen.width, height: bottom - top)
    }

    private static func centered(_ size: CGSize, in screen: CGRect) -> CGRect {
        CGRect(
            x: screen.minX + round((screen.width - size.width) / 2),
            y: screen.minY + round((screen.height - size.height) / 2),
            width: size.width,
            height: size.height
        )
    }
}
