// MIT License
// Copyright (c) 2026 MacUtils

import MacUtilsCore
import Observation
import SwiftUI
import VietTyping

@Observable
final class VietnameseSettings {
    var preferences: VietnamesePreferences {
        didSet {
            preferences.save(to: defaults, comparedTo: oldValue)
        }
    }

    /// The input source method was chosen but macOS has not added the input source; typing falls back to key capture.
    var inputSourceMissing = false

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
        preferences = VietnamesePreferences(defaults: defaults)
    }
}

extension VietInputMethod {
    var title: LocalizedStringResource {
        switch self {
        case .telex:
            return "Telex"
        case .vni:
            return "VNI"
        case .simpleTelex:
            return "Simple Telex"
        }
    }
}

extension VietCodeTable {
    var title: LocalizedStringResource {
        switch self {
        case .unicode:
            return "Unicode"
        case .tcvn3:
            return "TCVN3 (ABC)"
        case .vniWindows:
            return "VNI-Windows"
        }
    }
}

extension VietnameseTypingMode {
    var title: LocalizedStringResource {
        switch self {
        case .inputMethod:
            return "macOS input source"
        case .eventTap:
            return "Key capture"
        }
    }
}

extension VietnameseInjectionMode {
    var title: LocalizedStringResource {
        switch self {
        case .auto:
            return "Automatic"
        case .immediate:
            return "Fast"
        case .paced:
            return "Slow"
        case .slower:
            return "Slower"
        case .slowest:
            return "Slowest"
        }
    }
}
