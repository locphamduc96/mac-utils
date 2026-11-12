// MIT License
// Copyright (c) 2026 MacUtils

import Carbon.HIToolbox
import CoreGraphics
import VietTyping

public enum VietKeyMapping {
    private static let caretKeyCodes: Set<Int> = [
        kVK_LeftArrow, kVK_RightArrow, kVK_UpArrow, kVK_DownArrow, kVK_Home, kVK_End, kVK_PageUp, kVK_PageDown,
        kVK_ForwardDelete
    ]

    /// Engine key for a key press: `characters` is what the key types with the current layout.
    public static func key(keyCode: Int, characters: String?, flags: CGEventFlags) -> VietKey {
        if !flags.isDisjoint(with: [.maskCommand, .maskControl, .maskAlternate]) {
            return .reset
        }
        switch keyCode {
        case kVK_Delete:
            return .backspace
        case kVK_Escape:
            return .escape
        case kVK_Return, kVK_ANSI_KeypadEnter, kVK_Tab:
            return .commit
        case _ where caretKeyCodes.contains(keyCode):
            return .reset
        default:
            break
        }
        guard let characters, characters.count == 1, let character = characters.first else {
            return .reset
        }
        return .character(character)
    }

    public static func key(for event: CGEvent) -> VietKey {
        key(
            keyCode: Int(event.getIntegerValueField(.keyboardEventKeycode)),
            characters: characters(of: event),
            flags: event.flags
        )
    }

    private static func characters(of event: CGEvent) -> String? {
        var length = 0
        var buffer = [UniChar](repeating: 0, count: 4)
        event.keyboardGetUnicodeString(
            maxStringLength: buffer.count,
            actualStringLength: &length,
            unicodeString: &buffer
        )
        guard length > 0 else {
            return nil
        }
        return String(utf16CodeUnits: buffer, count: length)
    }
}
