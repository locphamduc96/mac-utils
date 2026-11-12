// MIT License
// Copyright (c) 2026 MacUtils

import Carbon.HIToolbox
@testable import MacUtilsCore
import XCTest

final class KeyComboTests: XCTestCase {
    func testDisplayFollowsMenuOrder() {
        XCTAssertEqual(KeyCombo(keyCode: kVK_ANSI_C, modifiers: controlKey | optionKey).display, "⌃⌥C")
        XCTAssertEqual(KeyCombo(keyCode: kVK_UpArrow, modifiers: cmdKey | shiftKey | optionKey | controlKey).display, "⌃⌥⇧⌘↑")
        XCTAssertEqual(KeyCombo(keyCode: kVK_Return, modifiers: controlKey | optionKey).display, "⌃⌥↩")
    }

    func testShortcutNeedsARealModifier() {
        XCTAssertFalse(KeyCombo(keyCode: kVK_ANSI_A, modifiers: shiftKey).isValid)
        XCTAssertFalse(KeyCombo(keyCode: kVK_ANSI_A, modifiers: 0).isValid)
        XCTAssertTrue(KeyCombo(keyCode: kVK_ANSI_A, modifiers: cmdKey).isValid)
    }

    func testDefaultsAreUniqueAndOnlyTheOwnersTwoAreOn() {
        let listCombos = WindowAction.allCases.compactMap(\.defaultCombo)
        XCTAssertEqual(Set(listCombos).count, listCombos.count)
        XCTAssertEqual(WindowAction.allCases.filter(\.enabledByDefault), [.almostMaximize, .centerTwoThirds])
        XCTAssertEqual(WindowAction.almostMaximize.defaultCombo?.display, "⌃⌥C")
        XCTAssertEqual(WindowAction.centerTwoThirds.defaultCombo?.display, "⌃⌥X")
    }

    func testDeviceKeyID() {
        XCTAssertEqual(DeviceKey(vendorID: 0x373B, productID: 0x1085).id, "0x373b:0x1085")
    }
}
