// MIT License
// Copyright (c) 2026 MacUtils

import Foundation

public struct WindowBinding: Codable, Equatable, Sendable {
    public var enabled: Bool
    /// Nil: no shortcut, the layout is only in the menu.
    public var combo: KeyCombo?

    public init(enabled: Bool, combo: KeyCombo?) {
        self.enabled = enabled
        self.combo = combo
    }
}

public struct WindowPreferences: Equatable, Sendable {
    public enum Key {
        /// Name kept from MacUtils 0.1.
        public static let enabled = "macUtils.windowShortcutsEnabled"
        public static let repeatRestores = "macUtils.window.repeatRestores"
        public static let bindings = "macUtils.window.bindings"
    }

    public var enabled = true
    /// Repeating a layout on a window already in place puts it back where it was.
    public var repeatRestores = true
    /// Only actions changed by the user; the rest use `WindowAction.defaultBinding`.
    public var mapBindings: [WindowAction: WindowBinding] = [:]

    public init() {}

    public init(defaults: UserDefaults) {
        enabled = defaults.object(forKey: Key.enabled) as? Bool ?? enabled
        repeatRestores = defaults.object(forKey: Key.repeatRestores) as? Bool ?? repeatRestores
        if let json = defaults.string(forKey: Key.bindings),
           let mapStored = try? JSONDecoder().decode([String: WindowBinding].self, from: Data(json.utf8)) {
            for (raw, binding) in mapStored {
                if let action = WindowAction(rawValue: raw) {
                    mapBindings[action] = binding
                }
            }
        }
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(enabled, forKey: Key.enabled)
        defaults.set(repeatRestores, forKey: Key.repeatRestores)
        let mapStored = Dictionary(uniqueKeysWithValues: mapBindings.map { ($0.key.rawValue, $0.value) })
        if let data = try? JSONEncoder().encode(mapStored) {
            defaults.set(String(data: data, encoding: .utf8), forKey: Key.bindings)
        }
    }

    public func binding(for action: WindowAction) -> WindowBinding {
        mapBindings[action] ?? action.defaultBinding
    }

    public mutating func setBinding(_ binding: WindowBinding, for action: WindowAction) {
        mapBindings[action] = binding == action.defaultBinding ? nil : binding
    }

    /// Shortcuts that would be registered, in `WindowAction.allCases` order.
    public var activeBindings: [(action: WindowAction, combo: KeyCombo)] {
        guard enabled else {
            return []
        }
        return WindowAction.allCases.compactMap { action in
            let binding = binding(for: action)
            guard binding.enabled, let combo = binding.combo else {
                return nil
            }
            return (action, combo)
        }
    }

    /// Enabled actions sharing a shortcut with another enabled action.
    public var conflictingActions: Set<WindowAction> {
        var mapUsers: [KeyCombo: [WindowAction]] = [:]
        for (action, combo) in activeBindings {
            mapUsers[combo, default: []].append(action)
        }
        return Set(mapUsers.values.filter { $0.count > 1 }.flatMap(\.self))
    }
}

extension WindowAction {
    public var defaultBinding: WindowBinding {
        WindowBinding(enabled: enabledByDefault, combo: defaultCombo)
    }
}
