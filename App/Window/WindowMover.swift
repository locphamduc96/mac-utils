// MIT License
// Copyright (c) 2026 MacUtils

import AppKit
import ApplicationServices
import MacUtilsCore
import os.log

/// Moves the focused window of the frontmost app through the Accessibility API.
final class WindowMover {
    private static let log = Logger(subsystem: "com.rhodo.MacUtils", category: "WindowMover")

    private struct History {
        /// Frame before MacUtils first moved the window (AppKit coordinates), for Restore.
        var original: CGRect
        /// Last frame MacUtils set and by which action, to detect a repeated press.
        var last: CGRect
        var action: WindowAction
    }

    /// Keyed by window element; AXUIElement is hashable through CFEqual / CFHash.
    private var mapHistory: [AXUIElementKey: History] = [:]

    func perform(_ action: WindowAction, repeatRestores: Bool) {
        guard let app = NSWorkspace.shared.frontmostApplication else {
            return
        }
        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        guard let window = Self.copyElement(appElement, kAXFocusedWindowAttribute),
              let axFrame = Self.frame(of: window),
              let primaryScreen = NSScreen.screens.first
        else {
            Self.log.info("No focused window for \(app.bundleIdentifier ?? "?", privacy: .public)")
            return
        }

        let primaryMaxY = primaryScreen.frame.maxY
        let current = WindowLayout.flipped(axFrame, primaryScreenMaxY: primaryMaxY)
        let listScreens = NSScreen.screens
        let screenIndex = WindowLayout.screenIndex(for: current, screenFrames: listScreens.map(\.frame)) ?? 0
        let screen = listScreens[screenIndex]
        let key = AXUIElementKey(window)
        let history = mapHistory[key]

        let target: CGRect?
        switch action {
        case .restore:
            target = history?.original
        case .nextDisplay, .previousDisplay:
            guard listScreens.count > 1 else {
                return
            }
            let step = action == .nextDisplay ? 1 : listScreens.count - 1
            let destination = listScreens[(screenIndex + step) % listScreens.count]
            target = WindowLayout.moved(current, from: screen.visibleFrame, to: destination.visibleFrame)
        default:
            if repeatRestores, action.restoresOnRepeat, let history, history.action == action,
               WindowLayout.isClose(history.last, current) {
                target = history.original
            } else {
                target = WindowLayout.frame(for: action, window: current, screen: screen.visibleFrame)
            }
        }
        guard let target else {
            return
        }

        Self.setFrame(WindowLayout.flipped(target, primaryScreenMaxY: primaryMaxY), of: window, app: appElement)
        if action == .restore || target == history?.original {
            mapHistory[key] = nil
        } else {
            // A window the user moved by hand since our last change starts a new history.
            let original = history.map { WindowLayout.isClose($0.last, current) ? $0.original : current } ?? current
            mapHistory[key] = History(original: original, last: target, action: action)
        }
    }

    private static func copyElement(_ element: AXUIElement, _ attribute: String) -> AXUIElement? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXUIElementGetTypeID()
        else {
            return nil
        }
        return (value as! AXUIElement)
    }

    private static func frame(of window: AXUIElement) -> CGRect? {
        var positionValue: CFTypeRef?
        var sizeValue: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionValue) == .success,
              AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeValue) == .success
        else {
            return nil
        }
        var position = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(positionValue as! AXValue, .cgPoint, &position),
              AXValueGetValue(sizeValue as! AXValue, .cgSize, &size)
        else {
            return nil
        }
        return CGRect(origin: position, size: size)
    }

    /// Size, then position, then size again: a window moving to another screen may first be clamped
    /// by the old screen's bounds.
    private static func setFrame(_ frame: CGRect, of window: AXUIElement, app: AXUIElement) {
        // AXEnhancedUserInterface (set by some assistive apps) animates and drops AX frame changes.
        let enhancedUI = "AXEnhancedUserInterface" as CFString
        var enhancedValue: CFTypeRef?
        let wasEnhanced = AXUIElementCopyAttributeValue(app, enhancedUI, &enhancedValue) == .success
            && (enhancedValue as? Bool) == true
        if wasEnhanced {
            AXUIElementSetAttributeValue(app, enhancedUI, kCFBooleanFalse)
        }
        defer {
            if wasEnhanced {
                AXUIElementSetAttributeValue(app, enhancedUI, kCFBooleanTrue)
            }
        }

        var size = frame.size
        var origin = frame.origin
        guard let sizeValue = AXValueCreate(.cgSize, &size),
              let originValue = AXValueCreate(.cgPoint, &origin)
        else {
            return
        }
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, originValue)
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
    }
}

private struct AXUIElementKey: Hashable {
    let element: AXUIElement

    init(_ element: AXUIElement) {
        self.element = element
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        CFEqual(lhs.element, rhs.element)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(CFHash(element))
    }
}
