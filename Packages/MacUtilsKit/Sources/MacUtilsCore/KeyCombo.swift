// MIT License
// Copyright (c) 2026 MacUtils

import Carbon.HIToolbox

/// A global shortcut: virtual key code plus Carbon modifier flags, as `RegisterEventHotKey` takes them.
public struct KeyCombo: Codable, Hashable, Sendable {
    public var keyCode: UInt32
    public var modifiers: UInt32

    public init(keyCode: Int, modifiers: Int) {
        self.keyCode = UInt32(keyCode)
        self.modifiers = UInt32(modifiers)
    }

    public static let controlOption = controlKey | optionKey

    /// A shortcut needs a modifier other than Shift, or it would swallow plain typing.
    public var isValid: Bool {
        modifiers & UInt32(controlKey | optionKey | cmdKey) != 0
    }

    /// "⌃⌥⇧⌘" order, as macOS menus show it.
    public var display: String {
        var text = ""
        if modifiers & UInt32(controlKey) != 0 {
            text += "⌃"
        }
        if modifiers & UInt32(optionKey) != 0 {
            text += "⌥"
        }
        if modifiers & UInt32(shiftKey) != 0 {
            text += "⇧"
        }
        if modifiers & UInt32(cmdKey) != 0 {
            text += "⌘"
        }
        return text + Self.keyName(Int(keyCode))
    }

    /// Key caps of the ANSI (U.S. / ABC) layout.
    public static func keyName(_ keyCode: Int) -> String {
        if let name = mapSpecialKeys[keyCode] {
            return name
        }
        return mapCharacterKeys[keyCode] ?? "#\(keyCode)"
    }

    private static let mapSpecialKeys: [Int: String] = [
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_Return: "↩", kVK_ANSI_KeypadEnter: "⌤", kVK_Tab: "⇥", kVK_Space: "Space", kVK_Delete: "⌫",
        kVK_ForwardDelete: "⌦", kVK_Escape: "⎋", kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7",
        kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12"
    ]

    private static let mapCharacterKeys: [Int: String] = [
        kVK_ANSI_A: "A", kVK_ANSI_B: "B", kVK_ANSI_C: "C", kVK_ANSI_D: "D", kVK_ANSI_E: "E", kVK_ANSI_F: "F",
        kVK_ANSI_G: "G", kVK_ANSI_H: "H", kVK_ANSI_I: "I", kVK_ANSI_J: "J", kVK_ANSI_K: "K", kVK_ANSI_L: "L",
        kVK_ANSI_M: "M", kVK_ANSI_N: "N", kVK_ANSI_O: "O", kVK_ANSI_P: "P", kVK_ANSI_Q: "Q", kVK_ANSI_R: "R",
        kVK_ANSI_S: "S", kVK_ANSI_T: "T", kVK_ANSI_U: "U", kVK_ANSI_V: "V", kVK_ANSI_W: "W", kVK_ANSI_X: "X",
        kVK_ANSI_Y: "Y", kVK_ANSI_Z: "Z", kVK_ANSI_0: "0", kVK_ANSI_1: "1", kVK_ANSI_2: "2", kVK_ANSI_3: "3",
        kVK_ANSI_4: "4", kVK_ANSI_5: "5", kVK_ANSI_6: "6", kVK_ANSI_7: "7", kVK_ANSI_8: "8", kVK_ANSI_9: "9",
        kVK_ANSI_Minus: "-", kVK_ANSI_Equal: "=", kVK_ANSI_LeftBracket: "[", kVK_ANSI_RightBracket: "]",
        kVK_ANSI_Semicolon: ";", kVK_ANSI_Quote: "'", kVK_ANSI_Comma: ",", kVK_ANSI_Period: ".",
        kVK_ANSI_Slash: "/", kVK_ANSI_Backslash: "\\", kVK_ANSI_Grave: "`"
    ]
}

extension WindowAction {
    /// Rectangle's defaults where they exist; Almost Maximize and Center Two Thirds use the owner's ⌃⌥C / ⌃⌥X, so
    /// Center (⌃⌥C in Rectangle) has none.
    public var defaultCombo: KeyCombo? {
        let hyper = KeyCombo.controlOption
        switch self {
        case .leftHalf:
            return KeyCombo(keyCode: kVK_LeftArrow, modifiers: hyper)
        case .rightHalf:
            return KeyCombo(keyCode: kVK_RightArrow, modifiers: hyper)
        case .topHalf:
            return KeyCombo(keyCode: kVK_UpArrow, modifiers: hyper)
        case .bottomHalf:
            return KeyCombo(keyCode: kVK_DownArrow, modifiers: hyper)
        case .topLeft:
            return KeyCombo(keyCode: kVK_ANSI_U, modifiers: hyper)
        case .topRight:
            return KeyCombo(keyCode: kVK_ANSI_I, modifiers: hyper)
        case .bottomLeft:
            return KeyCombo(keyCode: kVK_ANSI_J, modifiers: hyper)
        case .bottomRight:
            return KeyCombo(keyCode: kVK_ANSI_K, modifiers: hyper)
        case .firstThird:
            return KeyCombo(keyCode: kVK_ANSI_D, modifiers: hyper)
        case .centerThird:
            return KeyCombo(keyCode: kVK_ANSI_F, modifiers: hyper)
        case .lastThird:
            return KeyCombo(keyCode: kVK_ANSI_G, modifiers: hyper)
        case .firstTwoThirds:
            return KeyCombo(keyCode: kVK_ANSI_E, modifiers: hyper)
        case .lastTwoThirds:
            return KeyCombo(keyCode: kVK_ANSI_T, modifiers: hyper)
        case .maximize:
            return KeyCombo(keyCode: kVK_Return, modifiers: hyper)
        case .almostMaximize:
            return KeyCombo(keyCode: kVK_ANSI_C, modifiers: hyper)
        case .maximizeHeight:
            return KeyCombo(keyCode: kVK_UpArrow, modifiers: hyper | shiftKey)
        case .centerTwoThirds:
            return KeyCombo(keyCode: kVK_ANSI_X, modifiers: hyper)
        case .larger:
            return KeyCombo(keyCode: kVK_ANSI_Equal, modifiers: hyper)
        case .smaller:
            return KeyCombo(keyCode: kVK_ANSI_Minus, modifiers: hyper)
        case .restore:
            return KeyCombo(keyCode: kVK_Delete, modifiers: hyper)
        case .nextDisplay:
            return KeyCombo(keyCode: kVK_RightArrow, modifiers: hyper | cmdKey)
        case .previousDisplay:
            return KeyCombo(keyCode: kVK_LeftArrow, modifiers: hyper | cmdKey)
        case .center, .centerHalf:
            return nil
        }
    }

    /// Only the owner's two layouts are on out of the box; the rest are opt-in.
    public var enabledByDefault: Bool {
        self == .almostMaximize || self == .centerTwoThirds
    }
}
