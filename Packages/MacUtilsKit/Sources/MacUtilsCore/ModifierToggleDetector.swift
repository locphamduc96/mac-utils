// MIT License
// Copyright (c) 2026 MacUtils

import CoreGraphics

/// ⌃⇧ pressed and released with no other key in between, like Unikey.
public struct ModifierToggleDetector: Sendable {
    private static let relevant: CGEventFlags = [.maskControl, .maskShift, .maskAlternate, .maskCommand]

    private var armed = false
    /// Set once the current modifier gesture is used for anything else; cleared only when every modifier is up.
    private var rejected = false

    public init() {}

    /// Returns true when the shortcut completes (all modifiers released).
    public mutating func flagsChanged(_ flags: CGEventFlags) -> Bool {
        let modifiers = flags.intersection(Self.relevant)
        if modifiers.isEmpty {
            let fire = armed && !rejected
            reset()
            return fire
        }
        if !modifiers.isSubset(of: [.maskControl, .maskShift]) {
            rejected = true
        } else if modifiers == [.maskControl, .maskShift] {
            armed = true
        }
        return false
    }

    /// A key or click happened; `flags` are the modifiers held at that moment.
    public mutating func cancel(flags: CGEventFlags) {
        if !flags.isDisjoint(with: Self.relevant) {
            rejected = true
        }
        armed = false
    }

    public mutating func reset() {
        armed = false
        rejected = false
    }
}
