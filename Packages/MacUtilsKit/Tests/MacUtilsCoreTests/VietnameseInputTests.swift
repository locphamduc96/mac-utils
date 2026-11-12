// MIT License
// Copyright (c) 2026 MacUtils

import Carbon.HIToolbox
@testable import MacUtilsCore
import VietTyping
import XCTest

final class VietnameseInputTests: XCTestCase {
    private func keyEvent(_ keyCode: Int, text: String? = nil, flags: CGEventFlags = []) -> CGEvent {
        let event = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(keyCode), keyDown: true)!
        event.flags = flags
        if let text {
            var units = Array(text.utf16)
            event.keyboardSetUnicodeString(stringLength: units.count, unicodeString: &units)
        }
        return event
    }

    func testKeyEventsMapToEngineKeys() {
        XCTAssertEqual(VietKeyMapping.key(for: keyEvent(kVK_ANSI_A, text: "a")), .character("a"))
        XCTAssertEqual(VietKeyMapping.key(for: keyEvent(kVK_ANSI_A, text: "A", flags: .maskShift)), .character("A"))
        XCTAssertEqual(VietKeyMapping.key(for: keyEvent(kVK_Space, text: " ")), .character(" "))
        XCTAssertEqual(VietKeyMapping.key(for: keyEvent(kVK_Delete)), .backspace)
        XCTAssertEqual(VietKeyMapping.key(for: keyEvent(kVK_Escape)), .escape)
        XCTAssertEqual(VietKeyMapping.key(for: keyEvent(kVK_Return)), .commit)
        XCTAssertEqual(VietKeyMapping.key(for: keyEvent(kVK_Tab)), .commit)
        XCTAssertEqual(VietKeyMapping.key(for: keyEvent(kVK_LeftArrow)), .reset)
        XCTAssertEqual(VietKeyMapping.key(for: keyEvent(kVK_ANSI_C, text: "c", flags: .maskCommand)), .reset)
    }

    private func freshSuite(_ name: String) throws -> UserDefaults {
        let suite = try XCTUnwrap(UserDefaults(suiteName: name))
        suite.removePersistentDomain(forName: name)
        return suite
    }

    /// The input source reads these keys as plain strings and arrays of JSON strings (format of MacUtils 0.1).
    func testPreferencesKeepTheStoredFormat() throws {
        let suite = try freshSuite("MacUtilsTests.vietnamese")
        var preferences = VietnamesePreferences()
        preferences.inputMethod = .vni
        preferences.codeTable = .vniWindows
        preferences.listMacros = [VietnameseMacro(shortcut: "vn", expansion: "Việt Nam")]
        preferences.listAppRules = [VietnameseAppRule(bundleID: "com.example", name: "Example", excluded: true)]
        preferences.save(to: suite)

        XCTAssertEqual(suite.string(forKey: VietnamesePreferences.Key.inputMethod), "vni")
        XCTAssertEqual(suite.string(forKey: VietnamesePreferences.Key.codeTable), "vniWindows")
        let macro = try XCTUnwrap((suite.array(forKey: VietnamesePreferences.Key.macros) as? [String])?.first)
        let macroObject = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(macro.utf8)) as? [String: Any])
        XCTAssertEqual(macroObject["shortcut"] as? String, "vn")
        XCTAssertEqual(macroObject["expansion"] as? String, "Việt Nam")
        let rule = try XCTUnwrap((suite.array(forKey: VietnamesePreferences.Key.appRules) as? [String])?.first)
        let ruleObject = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(rule.utf8)) as? [String: Any])
        XCTAssertEqual(ruleObject["bundleID"] as? String, "com.example")
        XCTAssertEqual(ruleObject["excluded"] as? Bool, true)

        let loaded = VietnamesePreferences(defaults: suite)
        XCTAssertEqual(loaded, preferences)
        XCTAssertTrue(loaded.isExcluded(bundleID: "com.example"))
        XCTAssertEqual(loaded.engineSettings.macros, ["vn": "Việt Nam"])
        XCTAssertEqual(loaded.engineSettings.method, .vni)
    }

    /// Values written by MacUtils 0.1 (Defaults library) load unchanged.
    func testReadsSettingsOfTheFirstVersion() throws {
        let suite = try freshSuite("MacUtilsTests.legacy")
        suite.set("inputMethod", forKey: VietnamesePreferences.Key.typingMode)
        suite.set(false, forKey: VietnamesePreferences.Key.typingOn)
        suite.set(["com.apple.Terminal": false], forKey: VietnamesePreferences.Key.perAppTyping)
        suite.set(
            [#"{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","shortcut":"ko","expansion":"không"}"#],
            forKey: VietnamesePreferences.Key.macros
        )
        let loaded = VietnamesePreferences(defaults: suite)
        XCTAssertEqual(loaded.typingMode, .inputMethod)
        XCTAssertFalse(loaded.typesVietnamese)
        XCTAssertEqual(loaded.mapPerAppTyping, ["com.apple.Terminal": false])
        XCTAssertEqual(loaded.listMacros.first?.expansion, "không")
    }

    func testSaveWritesOnlyChangedKeys() throws {
        let suite = try freshSuite("MacUtilsTests.partial")
        let old = VietnamesePreferences()
        var new = old
        new.typingOn = false
        new.save(to: suite, comparedTo: old)
        XCTAssertEqual(suite.object(forKey: VietnamesePreferences.Key.typingOn) as? Bool, false)
        XCTAssertNil(suite.object(forKey: VietnamesePreferences.Key.inputMethod))
    }

    func testToggleDetectorFiresOnCleanControlShiftRelease() {
        var detector = ModifierToggleDetector()
        XCTAssertFalse(detector.flagsChanged(.maskControl))
        XCTAssertFalse(detector.flagsChanged([.maskControl, .maskShift]))
        XCTAssertFalse(detector.flagsChanged(.maskShift))
        XCTAssertTrue(detector.flagsChanged([]))
    }

    func testToggleDetectorIgnoresShortcutsWithOtherKeys() {
        var detector = ModifierToggleDetector()
        XCTAssertFalse(detector.flagsChanged([.maskControl, .maskShift]))
        detector.cancel(flags: [.maskControl, .maskShift]) // ⌃⇧Tab
        XCTAssertFalse(detector.flagsChanged(.maskShift))
        XCTAssertFalse(detector.flagsChanged([]))

        XCTAssertFalse(detector.flagsChanged([.maskControl, .maskShift]))
        XCTAssertFalse(detector.flagsChanged([.maskControl, .maskShift, .maskCommand]))
        XCTAssertFalse(detector.flagsChanged([]))

        XCTAssertFalse(detector.flagsChanged(.maskShift))
        XCTAssertFalse(detector.flagsChanged([]))
    }

    func testToggleDetectorStaysRejectedWhenExtraModifierIsReleasedFirst() {
        var detector = ModifierToggleDetector()
        XCTAssertFalse(detector.flagsChanged([.maskControl, .maskShift, .maskCommand]))
        detector.cancel(flags: [.maskControl, .maskShift, .maskCommand]) // ⌃⇧⌘ + key
        XCTAssertFalse(detector.flagsChanged([.maskControl, .maskShift])) // ⌘ released first
        XCTAssertFalse(detector.flagsChanged([]))
    }

    func testToggleDetectorIgnoresPlainTypingBeforeShortcut() {
        var detector = ModifierToggleDetector()
        detector.cancel(flags: []) // a plain key with nothing held must not block the next gesture
        XCTAssertFalse(detector.flagsChanged(.maskControl))
        XCTAssertFalse(detector.flagsChanged([.maskControl, .maskShift]))
        XCTAssertTrue(detector.flagsChanged([]))
    }
}
