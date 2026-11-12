// MIT License
// Copyright (c) 2026 MacUtils

import Foundation

public struct MousePreferences: Equatable, Sendable {
    public enum Key {
        public static let enabled = "macUtils.mouse.enabled"
        public static let defaultProfile = "macUtils.mouse.defaultProfile"
        public static let profiles = "macUtils.mouse.profiles"
    }

    public var enabled = true
    /// Used by mice without their own profile.
    public var defaultProfile = MouseProfile()
    /// `DeviceKey.id` → profile.
    public var mapProfiles: [String: MouseProfile] = [:]

    public init() {}

    public init(defaults: UserDefaults) {
        enabled = defaults.object(forKey: Key.enabled) as? Bool ?? enabled
        if let json = defaults.string(forKey: Key.defaultProfile),
           let profile = try? JSONDecoder().decode(MouseProfile.self, from: Data(json.utf8)) {
            defaultProfile = profile
        }
        if let json = defaults.string(forKey: Key.profiles),
           let mapStored = try? JSONDecoder().decode([String: MouseProfile].self, from: Data(json.utf8)) {
            mapProfiles = mapStored
        }
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(enabled, forKey: Key.enabled)
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        if let data = try? encoder.encode(defaultProfile) {
            defaults.set(String(data: data, encoding: .utf8), forKey: Key.defaultProfile)
        }
        if let data = try? encoder.encode(mapProfiles) {
            defaults.set(String(data: data, encoding: .utf8), forKey: Key.profiles)
        }
    }

    public func profile(for device: DeviceKey?) -> MouseProfile {
        device.flatMap { mapProfiles[$0.id] } ?? defaultProfile
    }

    /// Nil edits the default profile.
    public mutating func setProfile(_ profile: MouseProfile, for device: DeviceKey?) {
        if let device {
            mapProfiles[device.id] = profile
        } else {
            defaultProfile = profile
        }
    }
}
