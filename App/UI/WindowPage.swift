// MIT License
// Copyright (c) 2026 MacUtils

import AppKit
import Carbon.HIToolbox
import MacUtilsCore
import SwiftUI

struct WindowPage: View {
    @Bindable var settings: WindowSettings
    let unavailableCombos: Set<KeyCombo>

    var body: some View {
        let conflicts = settings.preferences.conflictingActions
        Form {
            Section {
                Toggle(isOn: $settings.preferences.enabled) {
                    RowLabel(title: "Window shortcuts", detail: "Move and resize the front window from the keyboard.")
                }
                Toggle(isOn: $settings.preferences.repeatRestores) {
                    RowLabel(title: "Press again to restore", detail: "Repeating a layout puts the window back where it was.")
                }
                .disabled(!settings.preferences.enabled)
            }

            ForEach(WindowActionGroup.allCases, id: \.self) { group in
                Section {
                    ForEach(WindowAction.allCases.filter { $0.group == group }, id: \.self) { action in
                        WindowActionRow(
                            action: action,
                            binding: settings.binding(for: action),
                            settings: settings,
                            problem: problem(for: action, conflicts: conflicts)
                        )
                    }
                } header: {
                    Text(group.title)
                }
                .disabled(!settings.preferences.enabled)
            }
        }
        .formStyle(.grouped)
    }

    private func problem(for action: WindowAction, conflicts: Set<WindowAction>) -> LocalizedStringResource? {
        let binding = settings.preferences.binding(for: action)
        guard binding.enabled, let combo = binding.combo else {
            return nil
        }
        if conflicts.contains(action) {
            return "Same shortcut as another layout"
        }
        if unavailableCombos.contains(combo) {
            return "Another app already uses this shortcut"
        }
        return nil
    }
}

private struct WindowActionRow: View {
    let action: WindowAction
    @Binding var binding: WindowBinding
    let settings: WindowSettings
    let problem: LocalizedStringResource?

    var body: some View {
        HStack(spacing: 12) {
            LayoutGlyph(action: action, isOn: binding.enabled)
            VStack(alignment: .leading, spacing: 2) {
                Text(action.title)
                if let problem {
                    Label {
                        Text(problem)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                    }
                    .font(.callout)
                    .foregroundStyle(.orange)
                } else if let detail = action.detail {
                    Text(detail)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            ShortcutField(combo: $binding.combo, settings: settings)
                .opacity(binding.enabled ? 1 : 0.5)
            Toggle(isOn: $binding.enabled) {
                Text(action.title)
            }
            .labelsHidden()
            .toggleStyle(.switch)
            .controlSize(.small)
        }
    }
}

/// Click, then press the new shortcut. Esc cancels, Delete clears.
struct ShortcutField: View {
    @Binding var combo: KeyCombo?
    let settings: WindowSettings
    @State private var isRecording = false
    @State private var monitor: Any?

    var body: some View {
        Button {
            isRecording ? stop() : start()
        } label: {
            Group {
                if isRecording {
                    Text("Type shortcut…")
                        .foregroundStyle(Color.accentColor)
                } else if let combo {
                    Text(combo.display)
                        .monospacedDigit()
                } else {
                    Text("None")
                        .foregroundStyle(.tertiary)
                }
            }
            .font(.system(.body, design: .rounded).weight(.medium))
            .frame(minWidth: 92)
            .padding(.vertical, 3)
        }
        .buttonStyle(.bordered)
        .onDisappear(perform: stop)
    }

    private func start() {
        isRecording = true
        settings.isRecording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handle(event)
            return nil
        }
    }

    private func stop() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
        isRecording = false
        settings.isRecording = false
    }

    private func handle(_ event: NSEvent) {
        let keyCode = Int(event.keyCode)
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if flags.isEmpty, keyCode == kVK_Escape {
            stop()
            return
        }
        if flags.isEmpty, keyCode == kVK_Delete || keyCode == kVK_ForwardDelete {
            combo = nil
            stop()
            return
        }
        var modifiers = 0
        if flags.contains(.control) {
            modifiers |= controlKey
        }
        if flags.contains(.option) {
            modifiers |= optionKey
        }
        if flags.contains(.shift) {
            modifiers |= shiftKey
        }
        if flags.contains(.command) {
            modifiers |= cmdKey
        }
        let candidate = KeyCombo(keyCode: keyCode, modifiers: modifiers)
        guard candidate.isValid else {
            NSSound.beep()
            return
        }
        combo = candidate
        stop()
    }
}
