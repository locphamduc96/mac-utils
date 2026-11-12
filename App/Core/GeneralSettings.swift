// MIT License
// Copyright (c) 2026 MacUtils

import Foundation
import Observation
import ServiceManagement

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case vietnamese = "vi"
    case english = "en"

    var id: String {
        rawValue
    }
}

@Observable
final class GeneralSettings {
    /// Takes effect at the next launch (macOS picks the localization when the app starts).
    var language: AppLanguage {
        didSet {
            if language == .system {
                defaults.removeObject(forKey: "AppleLanguages")
            } else {
                defaults.set([language.rawValue], forKey: "AppleLanguages")
            }
        }
    }

    private(set) var launchesAtLogin = SMAppService.mainApp.status == .enabled
    private(set) var loginItemError: String?

    @ObservationIgnored private let defaults: UserDefaults
    /// Language the app started with, to tell whether a relaunch is needed.
    @ObservationIgnored let launchLanguage: AppLanguage

    init(defaults: UserDefaults) {
        self.defaults = defaults
        let stored = (defaults.array(forKey: "AppleLanguages") as? [String])?.first
        let current = stored.flatMap(AppLanguage.init(rawValue:)) ?? .system
        language = current
        launchLanguage = current
    }

    func setLaunchesAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            loginItemError = nil
        } catch {
            loginItemError = error.localizedDescription
        }
        launchesAtLogin = SMAppService.mainApp.status == .enabled
    }
}
