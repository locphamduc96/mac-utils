// MIT License
// Copyright (c) 2026 MacUtils

import Carbon.HIToolbox
import MacUtilsCore
import os.log

/// System-wide shortcuts through Carbon `RegisterEventHotKey`, which needs no extra permission.
final class GlobalHotKeys {
    static let shared = GlobalHotKeys()

    private static let log = Logger(subsystem: "com.rhodo.MacUtils", category: "GlobalHotKeys")
    fileprivate static let signature: OSType = 0x4D55_484B // "MUHK"

    private var eventHandler: EventHandlerRef?
    private var mapRegistered: [UInt32: (ref: EventHotKeyRef, action: () -> Void)] = [:]
    private var nextID: UInt32 = 1

    /// Combos another app already owns, so registration failed.
    private(set) var failedCombos: Set<KeyCombo> = []

    @discardableResult
    func register(_ combo: KeyCombo, action: @escaping () -> Void) -> Bool {
        installHandlerIfNeeded()

        let id = nextID
        nextID += 1
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(
            combo.keyCode,
            combo.modifiers,
            EventHotKeyID(signature: Self.signature, id: id),
            GetApplicationEventTarget(),
            0,
            &ref
        )
        guard status == noErr, let ref else {
            Self.log.error("Cannot register \(combo.display, privacy: .public): \(status)")
            failedCombos.insert(combo)
            return false
        }
        mapRegistered[id] = (ref, action)
        return true
    }

    func unregisterAll() {
        for entry in mapRegistered.values {
            UnregisterEventHotKey(entry.ref)
        }
        mapRegistered.removeAll()
        failedCombos.removeAll()
    }

    private func installHandlerIfNeeded() {
        guard eventHandler == nil else {
            return
        }
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), hotKeyHandler, 1, &eventType, nil, &eventHandler)
    }

    fileprivate func handle(_ hotKeyID: EventHotKeyID) -> OSStatus {
        guard hotKeyID.signature == Self.signature, let entry = mapRegistered[hotKeyID.id] else {
            return OSStatus(eventNotHandledErr)
        }
        entry.action()
        return noErr
    }
}

nonisolated private func hotKeyHandler(_: EventHandlerCallRef?, _ event: EventRef?, _: UnsafeMutableRawPointer?) -> OSStatus {
    var hotKeyID = EventHotKeyID()
    let status = GetEventParameter(
        event,
        EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID),
        nil,
        MemoryLayout<EventHotKeyID>.size,
        nil,
        &hotKeyID
    )
    guard status == noErr else {
        return status
    }
    // Carbon delivers hot keys on the main thread.
    return MainActor.assumeIsolated {
        GlobalHotKeys.shared.handle(hotKeyID)
    }
}
