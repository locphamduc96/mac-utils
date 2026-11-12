// MIT License
// Copyright (c) 2026 MacUtils

import AppKit
import ApplicationServices
import Observation

/// Event taps and window moving need the Accessibility permission. macOS sends no notification when it is
/// granted, so this polls once a second until it is.
@Observable
final class AccessibilityPermission {
    private(set) var isTrusted: Bool

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var listCallbacks: [() -> Void] = []

    init(isTrusted: Bool = AXIsProcessTrusted()) {
        self.isTrusted = isTrusted
    }

    /// Runs `callback` now when trusted, otherwise once the permission is granted.
    func whenTrusted(_ callback: @escaping () -> Void) {
        if isTrusted {
            callback()
            return
        }
        listCallbacks.append(callback)
        guard timer == nil else {
            return
        }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            MainActor.assumeIsolated {
                self.poll()
            }
        }
    }

    /// Shows macOS's prompt, which adds MacUtils to the list in System Settings.
    func request() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        isTrusted = AXIsProcessTrustedWithOptions(options)
    }

    func openSystemSettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    private func poll() {
        guard AXIsProcessTrusted() else {
            return
        }
        isTrusted = true
        timer?.invalidate()
        timer = nil
        let listPending = listCallbacks
        listCallbacks.removeAll()
        listPending.forEach { $0() }
    }
}
