// MIT License
// Copyright (c) 2026 MacUtils

import MacUtilsCore
import Observation
import SwiftUI

@Observable
final class WindowSettings {
    var preferences: WindowPreferences {
        didSet {
            preferences.save(to: defaults)
        }
    }

    /// A shortcut field is listening: global shortcuts are paused so the keys reach it.
    var isRecording = false

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
        preferences = WindowPreferences(defaults: defaults)
    }

    func binding(for action: WindowAction) -> Binding<WindowBinding> {
        Binding(
            get: { self.preferences.binding(for: action) },
            set: { self.preferences.setBinding($0, for: action) }
        )
    }
}

extension WindowActionGroup {
    var title: LocalizedStringResource {
        switch self {
        case .halves:
            return "Halves"
        case .corners:
            return "Quarters"
        case .thirds:
            return "Thirds"
        case .size:
            return "Size and position"
        case .displays:
            return "Displays"
        }
    }
}

extension WindowAction {
    var title: LocalizedStringResource {
        switch self {
        case .leftHalf:
            return "Left Half"
        case .rightHalf:
            return "Right Half"
        case .topHalf:
            return "Top Half"
        case .bottomHalf:
            return "Bottom Half"
        case .topLeft:
            return "Top Left"
        case .topRight:
            return "Top Right"
        case .bottomLeft:
            return "Bottom Left"
        case .bottomRight:
            return "Bottom Right"
        case .firstThird:
            return "First Third"
        case .centerThird:
            return "Center Third"
        case .lastThird:
            return "Last Third"
        case .firstTwoThirds:
            return "First Two Thirds"
        case .lastTwoThirds:
            return "Last Two Thirds"
        case .maximize:
            return "Maximize"
        case .almostMaximize:
            return "Almost Maximize"
        case .maximizeHeight:
            return "Maximize Height"
        case .center:
            return "Center"
        case .centerHalf:
            return "Center Half"
        case .centerTwoThirds:
            return "Center Two Thirds"
        case .larger:
            return "Larger"
        case .smaller:
            return "Smaller"
        case .restore:
            return "Restore"
        case .nextDisplay:
            return "Next Display"
        case .previousDisplay:
            return "Previous Display"
        }
    }

    var detail: LocalizedStringResource? {
        switch self {
        case .almostMaximize:
            return "90% of the screen, centered."
        case .centerTwoThirds:
            return "Two thirds wide, full height, centered."
        case .restore:
            return "Back to the size before MacUtils moved it."
        case .larger, .smaller:
            return "30 points on each side."
        default:
            return nil
        }
    }
}
