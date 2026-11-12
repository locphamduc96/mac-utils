// MIT License
// Copyright (c) 2026 MacUtils

import Carbon.HIToolbox
import CoreGraphics
import Foundation
import VietTyping

// Values and storage of the Vietnamese typing settings, shared by the app (writes) and the input source (reads).
// Scripts/install-input-method compiles this file into the input source too, so it stays Foundation-level.
// Storage format (kept from MacUtils 0.1): enums as raw strings, struct arrays as arrays of JSON strings.

public enum VietnameseTypingMode: String, CaseIterable, Sendable {
    /// MacUtils catches keys and rewrites the word (backspaces + new text), like GoTiengViet.
    case eventTap
    /// The "MacUtils Tiếng Việt" input source composes the word in place (marked text), no rewriting.
    case inputMethod
}

public enum VietnameseToggleHotkey: String, CaseIterable, Sendable {
    /// Press and release ⌃⇧ with no other key, like Unikey / GoTiengViet.
    case controlShift
    case optionZ
    case controlSpace

    public var display: String {
        switch self {
        case .controlShift:
            return "⌃⇧"
        case .optionZ:
            return "⌥Z"
        case .controlSpace:
            return "⌃Space"
        }
    }

    /// Key-based shortcuts: key code and the exact modifiers.
    public var keyShortcut: (keyCode: Int64, flags: CGEventFlags)? {
        switch self {
        case .controlShift:
            return nil
        case .optionZ:
            return (Int64(kVK_ANSI_Z), .maskAlternate)
        case .controlSpace:
            return (Int64(kVK_Space), .maskControl)
        }
    }
}

public enum VietnameseInjectionMode: String, CaseIterable, Codable, Sendable {
    /// Paced for terminals, immediate elsewhere.
    case auto
    case immediate
    case paced
    case slower
    case slowest

    /// Multiplier for the paced (terminal) delays; nil means no pauses.
    public var pacing: UInt32? {
        switch self {
        case .auto, .paced:
            return 1
        case .immediate:
            return nil
        case .slower:
            return 2
        case .slowest:
            return 4
        }
    }
}

public struct VietnameseMacro: Codable, Hashable, Identifiable, Sendable {
    public var id = UUID()
    public var shortcut: String
    public var expansion: String

    public init(shortcut: String, expansion: String) {
        self.shortcut = shortcut
        self.expansion = expansion
    }
}

/// Per-app behaviour, keyed by bundle id.
public struct VietnameseAppRule: Codable, Hashable, Identifiable, Sendable {
    public var bundleID: String
    public var name: String
    /// Always English in this app.
    public var excluded = false
    public var injection = VietnameseInjectionMode.auto

    public init(bundleID: String, name: String, excluded: Bool = false, injection: VietnameseInjectionMode = .auto) {
        self.bundleID = bundleID
        self.name = name
        self.excluded = excluded
        self.injection = injection
    }

    public var id: String {
        bundleID
    }
}

/// Every Vietnamese setting with its default, read from and written to one UserDefaults domain.
public struct VietnamesePreferences: Equatable, Sendable {
    public static let suiteName = "com.rhodo.MacUtils"

    public enum Key {
        public static let moduleEnabled = "macUtils.vietnamese.moduleEnabled"
        public static let typingOn = "macUtils.vietnamese.typingOn"
        public static let typingMode = "macUtils.vietnamese.typingMode"
        public static let inputMethod = "macUtils.vietnamese.inputMethod"
        public static let modernStyle = "macUtils.vietnamese.modernStyle"
        public static let restoreEnglish = "macUtils.vietnamese.restoreEnglish"
        public static let codeTable = "macUtils.vietnamese.codeTable"
        public static let toggleHotkey = "macUtils.vietnamese.toggleHotkey"
        public static let rememberPerApp = "macUtils.vietnamese.rememberPerApp"
        public static let perAppTyping = "macUtils.vietnamese.perAppTyping"
        public static let macrosEnabled = "macUtils.vietnamese.macrosEnabled"
        public static let macros = "macUtils.vietnamese.macros"
        public static let appRules = "macUtils.vietnamese.appRules"
    }

    public var moduleEnabled = true
    public var typingOn = true
    public var typingMode = VietnameseTypingMode.inputMethod
    public var inputMethod = VietInputMethod.telex
    public var modernStyle = false
    public var restoreEnglish = true
    public var codeTable = VietCodeTable.unicode
    public var toggleHotkey = VietnameseToggleHotkey.controlShift
    public var rememberPerApp = false
    public var mapPerAppTyping: [String: Bool] = [:]
    public var macrosEnabled = true
    public var listMacros: [VietnameseMacro] = []
    public var listAppRules: [VietnameseAppRule] = []

    public init() {}

    public init(defaults: UserDefaults) {
        moduleEnabled = defaults.object(forKey: Key.moduleEnabled) as? Bool ?? moduleEnabled
        typingOn = defaults.object(forKey: Key.typingOn) as? Bool ?? typingOn
        typingMode = Self.raw(defaults, Key.typingMode) ?? typingMode
        inputMethod = Self.raw(defaults, Key.inputMethod) ?? inputMethod
        modernStyle = defaults.object(forKey: Key.modernStyle) as? Bool ?? modernStyle
        restoreEnglish = defaults.object(forKey: Key.restoreEnglish) as? Bool ?? restoreEnglish
        codeTable = Self.raw(defaults, Key.codeTable) ?? codeTable
        toggleHotkey = Self.raw(defaults, Key.toggleHotkey) ?? toggleHotkey
        rememberPerApp = defaults.object(forKey: Key.rememberPerApp) as? Bool ?? rememberPerApp
        mapPerAppTyping = defaults.dictionary(forKey: Key.perAppTyping) as? [String: Bool] ?? [:]
        macrosEnabled = defaults.object(forKey: Key.macrosEnabled) as? Bool ?? macrosEnabled
        listMacros = Self.jsonArray(defaults, Key.macros)
        listAppRules = Self.jsonArray(defaults, Key.appRules)
    }

    /// Writes only the values that differ from `old`, so concurrent writers of other keys are not overwritten.
    public func save(to defaults: UserDefaults, comparedTo old: Self? = nil) {
        func set<T: Equatable>(_ value: T, _ oldValue: T?, _ key: String, _ stored: @autoclosure () -> Any) {
            if old == nil || value != oldValue {
                defaults.set(stored(), forKey: key)
            }
        }
        set(moduleEnabled, old?.moduleEnabled, Key.moduleEnabled, moduleEnabled)
        set(typingOn, old?.typingOn, Key.typingOn, typingOn)
        set(typingMode, old?.typingMode, Key.typingMode, typingMode.rawValue)
        set(inputMethod, old?.inputMethod, Key.inputMethod, inputMethod.rawValue)
        set(modernStyle, old?.modernStyle, Key.modernStyle, modernStyle)
        set(restoreEnglish, old?.restoreEnglish, Key.restoreEnglish, restoreEnglish)
        set(codeTable, old?.codeTable, Key.codeTable, codeTable.rawValue)
        set(toggleHotkey, old?.toggleHotkey, Key.toggleHotkey, toggleHotkey.rawValue)
        set(rememberPerApp, old?.rememberPerApp, Key.rememberPerApp, rememberPerApp)
        set(mapPerAppTyping, old?.mapPerAppTyping, Key.perAppTyping, mapPerAppTyping)
        set(macrosEnabled, old?.macrosEnabled, Key.macrosEnabled, macrosEnabled)
        set(listMacros, old?.listMacros, Key.macros, Self.jsonStrings(listMacros))
        set(listAppRules, old?.listAppRules, Key.appRules, Self.jsonStrings(listAppRules))
    }

    /// Module on and Vietnamese (V) selected.
    public var typesVietnamese: Bool {
        moduleEnabled && typingOn
    }

    public func isExcluded(bundleID: String?) -> Bool {
        guard let bundleID else {
            return false
        }
        return listAppRules.contains { $0.bundleID == bundleID && $0.excluded }
    }

    public var engineSettings: VietTypingSettings {
        var settings = VietTypingSettings()
        settings.method = inputMethod
        settings.modernStyle = modernStyle
        settings.restoreEnglish = restoreEnglish
        settings.codeTable = codeTable
        if macrosEnabled {
            var mapMacros: [String: String] = [:]
            for macro in listMacros where !macro.shortcut.isEmpty {
                mapMacros[macro.shortcut.lowercased()] = mapMacros[macro.shortcut.lowercased()] ?? macro.expansion
            }
            settings.macros = mapMacros
        }
        return settings
    }

    private static func raw<T: RawRepresentable>(_ defaults: UserDefaults, _ key: String) -> T? where T.RawValue == String {
        defaults.string(forKey: key).flatMap(T.init(rawValue:))
    }

    private static func jsonArray<T: Decodable>(_ defaults: UserDefaults, _ key: String) -> [T] {
        let listJSON = defaults.array(forKey: key) as? [String] ?? []
        return listJSON.compactMap { try? JSONDecoder().decode(T.self, from: Data($0.utf8)) }
    }

    private static func jsonStrings<T: Encodable>(_ list: [T]) -> [String] {
        list.compactMap { (try? JSONEncoder().encode($0)).flatMap { String(data: $0, encoding: .utf8) } }
    }
}
