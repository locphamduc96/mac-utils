// MIT License
// Copyright (c) 2026 MacUtils

import AppKit
import Carbon.HIToolbox
import MacUtilsCore
import os.log
import VietTyping

/// Vietnamese typing through a keyboard event tap: each key goes to `VietTypingEngine`, and when the
/// engine rewrites the word we swallow the key and send backspaces plus the new text.
/// In input-source mode the tap only watches the toggle shortcut.
final class VietnameseInput {
    private static let log = Logger(subsystem: "com.rhodo.MacUtils", category: "VietnameseInput")

    private let settings: VietnameseSettings
    private let engine = VietTypingEngine()
    private let injector = VietnameseInjector()
    private var tap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var observerTask: Task<Void, Never>?
    private var workspaceObserver: NSObjectProtocol?
    private var inputSourceObserver: NSObjectProtocol?
    private var enabledSourcesObserver: NSObjectProtocol?
    private var toggleDetector = ModifierToggleDetector()
    private var frontmostBundleID: String?
    /// False while an input method is selected (the MacUtils input source, Japanese, Korean…): it handles keys itself.
    private var keyboardLayoutActive = true
    private var applied: VietnamesePreferences?

    init(settings: VietnameseSettings) {
        self.settings = settings
        engine.isEnglishWord = EnglishDictionary.contains
    }

    private var preferences: VietnamesePreferences {
        settings.preferences
    }

    func start() {
        guard observerTask == nil else {
            return
        }
        apply(preferences)
        enabledSourcesObserver = DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name(kTISNotifyEnabledKeyboardInputSourcesChanged as String),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.enabledInputSourcesChanged()
            }
        }
        observerTask = Task { [weak self, settings] in
            for await preferences in Observations({ settings.preferences }) {
                self?.apply(preferences)
            }
        }
    }

    func stop() {
        observerTask?.cancel()
        observerTask = nil
        if let enabledSourcesObserver {
            DistributedNotificationCenter.default().removeObserver(enabledSourcesObserver)
        }
        enabledSourcesObserver = nil
        applied = nil
        removeTap()
    }

    private func apply(_ new: VietnamesePreferences) {
        let old = applied
        applied = new
        if new.moduleEnabled {
            installTap()
        } else {
            removeTap()
        }
        engine.settings = new.engineSettings
        engine.reset()
        if old?.typingOn != new.typingOn {
            rememberTypingState(new.typingOn)
        }
        if old?.moduleEnabled != new.moduleEnabled || old?.typingMode != new.typingMode {
            applyTypingMode(new)
        }
    }

    private func applyTypingMode(_ preferences: VietnamesePreferences) {
        switch preferences.typingMode {
        case .inputMethod where preferences.moduleEnabled:
            // Without the input source nothing would type Vietnamese: fall back to catching keys and say why.
            if VietnameseInputSource.selectInputMethod() {
                settings.inputSourceMissing = false
            } else {
                Self.log.error("Cannot select the MacUtils input source")
                settings.inputSourceMissing = true
                settings.preferences.typingMode = .eventTap
            }
        default:
            VietnameseInputSource.selectKeyboardLayout()
        }
    }

    // MARK: - Tap

    private func installTap() {
        guard tap == nil else {
            return
        }
        let mask = (1 << CGEventType.keyDown.rawValue)
            | (1 << CGEventType.flagsChanged.rawValue)
            | (1 << CGEventType.leftMouseDown.rawValue)
            | (1 << CGEventType.rightMouseDown.rawValue)
            | (1 << CGEventType.otherMouseDown.rawValue)
        // Session level at the head, like OpenKey / Mkey; replacements are posted through this tap's proxy.
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(mask),
            callback: { proxy, type, event, userInfo in
                let input = Unmanaged<VietnameseInput>.fromOpaque(userInfo!).takeUnretainedValue()
                // The tap's run loop source is on the main run loop. CGEvent is not Sendable, hence the box.
                nonisolated(unsafe) var result: Unmanaged<CGEvent>?
                nonisolated(unsafe) let event = event
                MainActor.assumeIsolated {
                    result = input.handle(proxy: proxy, type: type, event: event)
                }
                return result
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            Self.log.error("Cannot create keyboard event tap")
            return
        }

        self.tap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        workspaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let bundleID = (notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?
                .bundleIdentifier
            MainActor.assumeIsolated {
                self?.frontmostApplicationChanged(to: bundleID)
            }
        }
        frontmostApplicationChanged(to: NSWorkspace.shared.frontmostApplication?.bundleIdentifier)

        inputSourceObserver = DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.updateInputSourceState()
            }
        }
        updateInputSourceState()
    }

    private func removeTap() {
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        tap = nil
        runLoopSource = nil
        if let workspaceObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(workspaceObserver)
        }
        workspaceObserver = nil
        if let inputSourceObserver {
            DistributedNotificationCenter.default().removeObserver(inputSourceObserver)
        }
        inputSourceObserver = nil
        toggleDetector.reset()
        engine.reset()
    }

    /// The user added the input source after MacUtils fell back to key capture: switch to it as first chosen.
    private func enabledInputSourcesChanged() {
        guard settings.inputSourceMissing, VietnameseInputSource.isEnabled else {
            return
        }
        settings.preferences.typingMode = .inputMethod
    }

    private func updateInputSourceState() {
        engine.reset()
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue(),
              let pointer = TISGetInputSourceProperty(source, kTISPropertyInputSourceType)
        else {
            keyboardLayoutActive = true
            return
        }
        let type = Unmanaged<CFString>.fromOpaque(pointer).takeUnretainedValue()
        keyboardLayoutActive = CFEqual(type, kTISTypeKeyboardLayout)
    }

    // MARK: - Per-app state

    private func frontmostApplicationChanged(to bundleID: String?) {
        // Remember the app being left too, so a first visit's state is kept when coming back.
        rememberTypingState(preferences.typingOn)
        frontmostBundleID = bundleID
        injector.frontmostBundleID = bundleID
        engine.reset()
        guard preferences.rememberPerApp, let bundleID, bundleID != Bundle.main.bundleIdentifier,
              let stored = preferences.mapPerAppTyping[bundleID], stored != preferences.typingOn
        else {
            return
        }
        settings.preferences.typingOn = stored
    }

    private func rememberTypingState(_ typingOn: Bool) {
        guard preferences.rememberPerApp, let bundleID = frontmostBundleID, bundleID != Bundle.main.bundleIdentifier,
              preferences.mapPerAppTyping[bundleID] != typingOn
        else {
            return
        }
        settings.preferences.mapPerAppTyping[bundleID] = typingOn
    }

    /// Delay multiplier for the frontmost app, or nil to inject immediately.
    private var injectionPacing: UInt32? {
        guard let bundleID = frontmostBundleID else {
            return nil
        }
        let mode = preferences.listAppRules.first { $0.bundleID == bundleID }?.injection ?? .auto
        if mode == .auto, !VietnameseInjector.pacedBundleIDs.contains(bundleID) {
            return nil
        }
        return mode.pacing
    }

    // MARK: - Event handling

    private func handle(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            // Keys typed while the tap was off never reached the engine: its word no longer matches the screen.
            engine.reset()
            toggleDetector.reset()
            if let tap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            toggleDetector.cancel(flags: event.flags)
            engine.reset()
            return Unmanaged.passUnretained(event)
        case .flagsChanged:
            if preferences.toggleHotkey == .controlShift, toggleDetector.flagsChanged(event.flags) {
                toggleTypingLater()
            }
            return Unmanaged.passUnretained(event)
        case .keyDown:
            toggleDetector.cancel(flags: event.flags)
            return handleKeyDown(proxy: proxy, event: event)
        default:
            return Unmanaged.passUnretained(event)
        }
    }

    /// Outside the tap callback: the change re-applies settings, which must not run while the tap is handling an event.
    private func toggleTypingLater() {
        Task { @MainActor [settings] in
            settings.preferences.typingOn.toggle()
        }
    }

    private func handleKeyDown(proxy: CGEventTapProxy, event: CGEvent) -> Unmanaged<CGEvent>? {
        if event.getIntegerValueField(.eventSourceUserData) == VietnameseInjector.marker {
            return Unmanaged.passUnretained(event)
        }
        if isToggleShortcut(event) {
            engine.reset()
            toggleTypingLater()
            return nil
        }
        guard preferences.typingOn, preferences.typingMode == .eventTap, keyboardLayoutActive,
              !preferences.isExcluded(bundleID: frontmostBundleID)
        else {
            engine.reset()
            return Unmanaged.passUnretained(event)
        }

        switch engine.process(VietKeyMapping.key(for: event)) {
        case .pass:
            return Unmanaged.passUnretained(event)
        case let .replace(output, deliverKey):
            injector.inject(
                backspaces: output.backspaces,
                text: output.text,
                followedBy: deliverKey ? event.copy() : nil,
                pacing: injectionPacing,
                proxy: proxy
            )
            return nil
        }
    }

    private func isToggleShortcut(_ event: CGEvent) -> Bool {
        guard let shortcut = preferences.toggleHotkey.keyShortcut else {
            return false
        }
        let modifiers = event.flags.intersection([.maskControl, .maskAlternate, .maskShift, .maskCommand])
        return event.getIntegerValueField(.keyboardEventKeycode) == shortcut.keyCode && modifiers == shortcut.flags
    }
}
