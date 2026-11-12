// MIT License
// Copyright (c) 2026 MacUtils

import MacUtilsCore
import Observation
import SwiftUI

@Observable
final class MouseSettings {
    var preferences: MousePreferences {
        didSet {
            preferences.save(to: defaults)
        }
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
        preferences = MousePreferences(defaults: defaults)
    }

    /// Nil edits the default profile.
    func profile(for device: DeviceKey?) -> Binding<MouseProfile> {
        Binding(
            get: { self.preferences.profile(for: device) },
            set: { self.preferences.setProfile($0, for: device) }
        )
    }
}
