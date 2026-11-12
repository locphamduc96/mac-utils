// MIT License
// Copyright (c) 2026 MacUtils

import MacUtilsCore
import Observation

struct PointingDevice: Identifiable, Hashable {
    enum Kind {
        case mouse
        case trackpad
    }

    var key: DeviceKey
    var name: String
    var kind: Kind
    var transport: String
    /// Recently produced input.
    var isActive = false

    var id: String {
        key.id
    }
}

/// Connected pointing devices. Filled by the HID monitor (task-003c); the design renderer injects samples.
@Observable
final class DeviceStore {
    var listDevices: [PointingDevice]

    init(listDevices: [PointingDevice] = []) {
        self.listDevices = listDevices
    }

    var listMice: [PointingDevice] {
        listDevices.filter { $0.kind == .mouse }
    }

    func start() {}

    func stop() {}
}
