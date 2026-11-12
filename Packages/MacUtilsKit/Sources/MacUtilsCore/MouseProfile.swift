// MIT License
// Copyright (c) 2026 MacUtils

/// Identifies a pointing device across reconnects: USB / Bluetooth vendor and product IDs.
public struct DeviceKey: Codable, Hashable, Sendable {
    public var vendorID: Int
    public var productID: Int

    public init(vendorID: Int, productID: Int) {
        self.vendorID = vendorID
        self.productID = productID
    }

    /// "0x373b:0x1085", the form stored in settings.
    public var id: String {
        "0x" + String(vendorID, radix: 16) + ":0x" + String(productID, radix: 16)
    }
}

/// Settings of one mouse. Trackpads keep macOS's own behaviour.
public struct MouseProfile: Codable, Equatable, Sendable {
    /// 0…1 slider position; nil leaves macOS's tracking speed alone.
    public var pointerSpeed: Double?
    /// Pointer moves in proportion to the hand, no acceleration curve.
    public var linearPointer = false
    public var reverseVertical = false
    public var reverseHorizontal = false
    /// Multiplier of scroll distance, 0.25…4.
    public var scrollSpeed = 1.0
    public var smoothScrolling = false
    /// 0…1: how long a wheel notch keeps gliding.
    public var smoothness = 0.5
    /// Buttons 4 / 5 go back / forward.
    public var backForwardButtons = true

    public init() {}

    public static let scrollSpeedRange = 0.25 ... 4.0
}
