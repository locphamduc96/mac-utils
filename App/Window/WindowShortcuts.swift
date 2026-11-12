// MIT License
// Copyright (c) 2026 MacUtils

import MacUtilsCore
import Observation

/// Registers the enabled window layouts as global shortcuts and keeps them in sync with the settings.
final class WindowShortcuts {
    private let settings: WindowSettings
    private let mover = WindowMover()
    private var observerTask: Task<Void, Never>?

    private(set) var failedCombos: Set<KeyCombo> = []

    init(settings: WindowSettings) {
        self.settings = settings
    }

    func start() {
        guard observerTask == nil else {
            return
        }
        observerTask = Task { [weak self, settings] in
            for await (preferences, isRecording) in Observations({ (settings.preferences, settings.isRecording) }) {
                self?.register(isRecording ? WindowPreferences.paused : preferences)
            }
        }
    }

    func stop() {
        observerTask?.cancel()
        observerTask = nil
        GlobalHotKeys.shared.unregisterAll()
    }

    func perform(_ action: WindowAction) {
        mover.perform(action, repeatRestores: settings.preferences.repeatRestores)
    }

    private func register(_ preferences: WindowPreferences) {
        let hotKeys = GlobalHotKeys.shared
        hotKeys.unregisterAll()
        for (action, combo) in preferences.activeBindings {
            hotKeys.register(combo) { [weak self] in
                self?.perform(action)
            }
        }
        failedCombos = hotKeys.failedCombos
    }
}

private extension WindowPreferences {
    static var paused: Self {
        var preferences = Self()
        preferences.enabled = false
        return preferences
    }
}
