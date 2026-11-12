// MIT License
// Copyright (c) 2026 MacUtils

import MacUtilsCore
import SwiftUI

struct MousePage: View {
    @Bindable var settings: MouseSettings
    let devices: DeviceStore
    /// Nil: the default profile for mice without their own.
    @State var selected: DeviceKey?

    var body: some View {
        let profile = settings.profile(for: selected)
        Form {
            Section {
                Toggle(isOn: $settings.preferences.enabled) {
                    RowLabel(title: "Mouse settings", detail: "Applies to mice only. Trackpads keep the behaviour set in System Settings.")
                }
            }

            Section {
                DevicePicker(devices: devices, selected: $selected)
            } header: {
                Text("Device")
            }

            Group {
                Section("Pointer") {
                    PointerSpeedRow(speed: profile.pointerSpeed)
                    Toggle(isOn: profile.linearPointer) {
                        RowLabel(title: "Turn off acceleration", detail: "The pointer moves exactly as far as your hand, at any speed.")
                    }
                }

                Section("Scrolling") {
                    Toggle(isOn: profile.reverseVertical) {
                        RowLabel(title: "Reverse vertical scrolling", detail: "Only this mouse: the trackpad keeps natural scrolling.")
                    }
                    Toggle(isOn: profile.reverseHorizontal) {
                        Text("Reverse horizontal scrolling")
                    }
                    LabeledContent {
                        HStack {
                            Slider(value: Self.logScale(profile.scrollSpeed), in: -2 ... 2) {
                                Text("Scroll speed")
                            } minimumValueLabel: {
                                Image(systemName: "tortoise")
                            } maximumValueLabel: {
                                Image(systemName: "hare")
                            }
                            .labelsHidden()
                            Text("\(profile.wrappedValue.scrollSpeed, format: .number.precision(.fractionLength(0 ... 2)))×")
                                .monospacedDigit()
                                .frame(width: 44, alignment: .trailing)
                        }
                        .frame(width: 280)
                    } label: {
                        Text("Scroll speed")
                    }
                    Toggle(isOn: profile.smoothScrolling) {
                        RowLabel(title: "Smooth scrolling", detail: "Each wheel notch glides instead of jumping a line.")
                    }
                    LabeledContent {
                        Slider(value: profile.smoothness, in: 0 ... 1) {
                            Text("Smoothness")
                        } minimumValueLabel: {
                            Text("Short")
                        } maximumValueLabel: {
                            Text("Long")
                        }
                        .labelsHidden()
                        .frame(width: 280)
                    } label: {
                        Text("Glide")
                    }
                    .disabled(!profile.wrappedValue.smoothScrolling)
                }

                Section("Buttons") {
                    Toggle(isOn: profile.backForwardButtons) {
                        RowLabel(title: "Back and forward buttons", detail: "Side buttons 4 and 5 go back and forward in browsers, Finder and Xcode.")
                    }
                }
            }
            .disabled(!settings.preferences.enabled)
        }
        .formStyle(.grouped)
        .onAppear {
            if selected == nil {
                selected = devices.listMice.first?.key
            }
        }
    }

    /// Slider position −2…2 ↔ speed 0.25…4, so 1× sits in the middle.
    static func logScale(_ speed: Binding<Double>) -> Binding<Double> {
        Binding(
            get: { log2(speed.wrappedValue) },
            set: { speed.wrappedValue = (pow(2, $0) * 20).rounded() / 20 }
        )
    }

    static func summary(of profile: MouseProfile) -> LocalizedStringResource {
        switch (profile.reverseVertical, profile.smoothScrolling) {
        case (true, true):
            return "Reversed, smooth scrolling"
        case (true, false):
            return "Reversed scrolling"
        case (false, true):
            return "Smooth scrolling"
        case (false, false):
            return "macOS defaults"
        }
    }
}

private struct PointerSpeedRow: View {
    @Binding var speed: Double?

    var body: some View {
        LabeledContent {
            VStack(alignment: .trailing, spacing: 6) {
                Slider(
                    value: Binding(get: { speed ?? 0.5 }, set: { speed = $0 }),
                    in: 0 ... 1
                ) {
                    Text("Tracking speed")
                } minimumValueLabel: {
                    Text("Slow")
                } maximumValueLabel: {
                    Text("Fast")
                }
                .labelsHidden()
                .disabled(speed == nil)
                Toggle(isOn: Binding(get: { speed == nil }, set: { speed = $0 ? nil : 0.5 })) {
                    Text("Use macOS speed")
                }
                .toggleStyle(.checkbox)
            }
            .frame(width: 280)
        } label: {
            Text("Tracking speed")
        }
    }
}

private struct DevicePicker: View {
    let devices: DeviceStore
    @Binding var selected: DeviceKey?

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                ForEach(devices.listDevices) { device in
                    card(
                        name: Text(device.name),
                        detail: device.kind == .trackpad ? Text("Uses macOS settings") : Text(device.transport),
                        symbol: device.kind == .trackpad ? "rectangle.and.hand.point.up.left.fill" : "computermouse.fill",
                        isActive: device.isActive,
                        isSelected: selected == device.key,
                        isEnabled: device.kind == .mouse
                    ) {
                        selected = device.key
                    }
                }
                card(
                    name: Text("Other mice"),
                    detail: Text("Default settings"),
                    symbol: "square.stack.3d.up.fill",
                    isActive: false,
                    isSelected: selected == nil,
                    isEnabled: true
                ) {
                selected = nil
            }
        }
        .padding(.vertical, 2)
    }

    private func card(
        name: Text,
        detail: Text,
        symbol: String,
        isActive: Bool,
        isSelected: Bool,
        isEnabled: Bool,
        select: @escaping () -> Void
    ) -> some View {
        Button(action: select) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: symbol)
                        .font(.title2)
                        .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                    Spacer()
                    if isActive {
                        Circle()
                            .fill(.green)
                            .frame(width: 7, height: 7)
                    }
                }
                name
                    .font(.headline)
                    .lineLimit(1)
                detail
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background.secondary, in: .rect(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 2)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.55)
    }
}
