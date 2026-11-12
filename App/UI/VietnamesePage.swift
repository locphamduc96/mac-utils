// MIT License
// Copyright (c) 2026 MacUtils

import AppKit
import MacUtilsCore
import SwiftUI
import UniformTypeIdentifiers
import VietTyping

struct VietnamesePage: View {
    @Bindable var settings: VietnameseSettings

    private var preferences: Binding<VietnamesePreferences> {
        $settings.preferences
    }

    var body: some View {
        Form {
            Section {
                Toggle(isOn: preferences.moduleEnabled) {
                    RowLabel(
                        title: "Vietnamese typing",
                        detail: "Shows V or E in the menu bar. Turn off to use another Vietnamese input method."
                    )
                }
            }

            Group {
                Section("Typing") {
                    Picker(selection: preferences.typingMode) {
                        ForEach(VietnameseTypingMode.allCases, id: \.self) { mode in
                            Text(mode.title).tag(mode)
                        }
                    } label: {
                        RowLabel(title: "Method", detail: typingModeDetail)
                    }
                    .pickerStyle(.segmented)

                    if settings.inputSourceMissing, settings.preferences.typingMode == .eventTap {
                        InputSourceMissingRow()
                    }

                    Picker(selection: preferences.inputMethod) {
                        ForEach(VietInputMethod.allCases, id: \.self) { method in
                            Text(method.title).tag(method)
                        }
                    } label: {
                        Text("Input style")
                    }
                    .pickerStyle(.segmented)

                    Picker(selection: preferences.modernStyle) {
                        Text("Classic: hòa, thủy").tag(false)
                        Text("Modern: hoà, thuỷ").tag(true)
                    } label: {
                        Text("Tone placement")
                    }

                    Picker(selection: preferences.codeTable) {
                        ForEach(VietCodeTable.allCases, id: \.self) { table in
                            Text(table.title).tag(table)
                        }
                    } label: {
                        Text("Character set")
                    }
                }

                Section("Switching") {
                    Picker(selection: preferences.toggleHotkey) {
                        ForEach(VietnameseToggleHotkey.allCases, id: \.self) { hotkey in
                            Text(hotkey.display).tag(hotkey)
                        }
                    } label: {
                        RowLabel(title: "Switch Vietnamese / English", detail: "⌃⇧ fires when both keys are released with nothing typed in between.")
                    }
                    Toggle(isOn: preferences.rememberPerApp) {
                        RowLabel(title: "Remember per app", detail: "Each app keeps the language you last used in it.")
                    }
                    Toggle(isOn: preferences.restoreEnglish) {
                        RowLabel(title: "Keep English words", detail: "Words that cannot be Vietnamese go back to the keys you typed: source, test, user.")
                    }
                }

                MacroSection(preferences: preferences)
                AppRuleSection(preferences: preferences)
            }
            .disabled(!settings.preferences.moduleEnabled)
        }
        .formStyle(.grouped)
    }

    private var typingModeDetail: LocalizedStringResource {
        switch settings.preferences.typingMode {
        case .inputMethod:
            return "Words are composed in place, underlined, like the built-in Japanese input. Recommended."
        case .eventTap:
            return "Like GoTiengViet: MacUtils rewrites each word with backspaces. Works with any keyboard layout selected."
        }
    }
}

private struct InputSourceMissingRow: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label {
                Text("macOS has not added the MacUtils Vietnamese input source yet, so MacUtils catches keys for now.")
            } icon: {
                Image(systemName: "exclamationmark.triangle.fill")
            }
            .foregroundStyle(.orange)
            Text("In System Settings → Keyboard, under Text Input → Input Sources press Edit…, then +, choose Vietnamese → MacUtils Tiếng Việt and press Add. MacUtils switches to it by itself.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                VietnameseInputSource.openKeyboardSettings()
            } label: {
                Text("Open Keyboard Settings")
            }
        }
        .font(.callout)
    }
}

private struct MacroSection: View {
    @Binding var preferences: VietnamesePreferences
    @State private var newShortcut = ""
    @State private var newExpansion = ""

    var body: some View {
        Section {
            Toggle(isOn: $preferences.macrosEnabled) {
                RowLabel(title: "Abbreviations", detail: "Type the short form and a space: “vn ” becomes “Việt Nam ”.")
            }
            ForEach($preferences.listMacros) { $macro in
                HStack {
                    TextField(text: $macro.shortcut) {
                        Text("Short form")
                    }
                    .frame(width: 110)
                    Image(systemName: "arrow.right")
                        .foregroundStyle(.tertiary)
                    TextField(text: $macro.expansion) {
                        Text("Expands to")
                    }
                    Button(role: .destructive) {
                        preferences.listMacros.removeAll { $0.id == macro.id }
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Remove"))
                }
                .textFieldStyle(.roundedBorder)
                .labelsHidden()
            }
            HStack {
                TextField(text: $newShortcut) {
                    Text("Short form")
                }
                .frame(width: 110)
                Image(systemName: "arrow.right")
                    .foregroundStyle(.tertiary)
                TextField(text: $newExpansion) {
                    Text("Expands to")
                }
                Button {
                    preferences.listMacros.append(VietnameseMacro(shortcut: newShortcut, expansion: newExpansion))
                    newShortcut = ""
                    newExpansion = ""
                } label: {
                    Text("Add")
                }
                .disabled(newShortcut.isEmpty || newExpansion.isEmpty)
            }
            .textFieldStyle(.roundedBorder)
            .labelsHidden()
        } header: {
            Text("Abbreviations")
        }
    }
}

private struct AppRuleSection: View {
    @Binding var preferences: VietnamesePreferences

    var body: some View {
        Section {
            if preferences.listAppRules.isEmpty {
                Text("No app rules. Terminals already get slower typing automatically.")
                    .foregroundStyle(.secondary)
            }
            ForEach($preferences.listAppRules) { $rule in
                HStack(spacing: 10) {
                    AppIcon(bundleID: rule.bundleID)
                    Text(rule.name)
                    Spacer()
                    Picker(selection: $rule.excluded) {
                        Text("Vietnamese allowed").tag(false)
                        Text("Always English").tag(true)
                    } label: {
                        Text("Language")
                    }
                    .labelsHidden()
                    .fixedSize()
                    Picker(selection: $rule.injection) {
                        ForEach(VietnameseInjectionMode.allCases, id: \.self) { mode in
                            Text(mode.title).tag(mode)
                        }
                    } label: {
                        Text("Speed")
                    }
                    .labelsHidden()
                    .fixedSize()
                    Button(role: .destructive) {
                        preferences.listAppRules.removeAll { $0.bundleID == rule.bundleID }
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Remove"))
                }
            }
            Button {
                addApp()
            } label: {
                Label {
                    Text("Add App…")
                } icon: {
                    Image(systemName: "plus")
                }
            }
        } header: {
            Text("Per-app rules")
        } footer: {
            Text("Speed applies to key capture only: slow down if an app swaps or drops letters.")
                .foregroundStyle(.secondary)
        }
    }

    private func addApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        guard panel.runModal() == .OK, let url = panel.url, let bundle = Bundle(url: url),
              let bundleID = bundle.bundleIdentifier,
              !preferences.listAppRules.contains(where: { $0.bundleID == bundleID })
        else {
            return
        }
        let name = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
        preferences.listAppRules.append(VietnameseAppRule(bundleID: bundleID, name: name))
    }
}

struct AppIcon: View {
    let bundleID: String

    var body: some View {
        Group {
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                    .resizable()
            } else {
                Image(systemName: "app.dashed")
                    .resizable()
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 22, height: 22)
    }
}
