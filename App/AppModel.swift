// MIT License
// Copyright (c) 2026 MacUtils

import MacUtilsCore
import Observation
import SwiftUI

/// Root of the app: settings of every module plus the services that act on them.
@Observable
final class AppModel {
    let vietnamese: VietnameseSettings
    let window: WindowSettings
    let mouse: MouseSettings
    let general: GeneralSettings
    let permission: AccessibilityPermission
    let devices: DeviceStore

    @ObservationIgnored private lazy var vietnameseInput = VietnameseInput(settings: vietnamese)
    @ObservationIgnored private lazy var windowShortcuts = WindowShortcuts(settings: window)

    init(defaults: UserDefaults, devices: DeviceStore, permission: AccessibilityPermission = AccessibilityPermission()) {
        vietnamese = VietnameseSettings(defaults: defaults)
        window = WindowSettings(defaults: defaults)
        mouse = MouseSettings(defaults: defaults)
        general = GeneralSettings(defaults: defaults)
        self.permission = permission
        self.devices = devices
    }

    func start() {
        windowShortcuts.start()
        devices.start()
        permission.whenTrusted { [weak self] in
            self?.vietnameseInput.start()
        }
        if !permission.isTrusted {
            PermissionWindow.show(model: self)
        }
    }

    func stop() {
        vietnameseInput.stop()
        windowShortcuts.stop()
        devices.stop()
    }

    func perform(_ action: WindowAction) {
        windowShortcuts.perform(action)
    }

    /// Shortcuts another app already holds.
    var unavailableCombos: Set<KeyCombo> {
        windowShortcuts.failedCombos
    }
}
