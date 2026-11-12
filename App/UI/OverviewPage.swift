// MIT License
// Copyright (c) 2026 MacUtils

import MacUtilsCore
import SwiftUI

struct OverviewPage: View {
    let model: AppModel
    let open: (SettingsPage) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                if !model.permission.isTrusted {
                    PermissionCallout(permission: model.permission)
                }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                    vietnameseCard
                    windowCard
                    mouseCard
                    shortcutsCard
                }
            }
            .padding(24)
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 4) {
                Text("MacUtils")
                    .font(.title2.weight(.semibold))
                Text("Vietnamese typing, window layouts and mouse settings in one menu bar app.")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if model.permission.isTrusted {
                StatusBadge(text: "Accessibility granted")
            }
        }
    }

    private var vietnameseCard: some View {
        let preferences = model.vietnamese.preferences
        return ModuleCard(
            title: "Vietnamese",
            symbol: SettingsPage.vietnamese.symbol,
            color: SettingsPage.vietnamese.color,
            isOn: Binding(
                get: { model.vietnamese.preferences.moduleEnabled },
                set: { model.vietnamese.preferences.moduleEnabled = $0 }
            ),
            open: { open(.vietnamese) }
        ) {
            HStack(spacing: 10) {
                Text(preferences.typingOn ? "V" : "E")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(preferences.typingOn ? Color.accentColor : .secondary)
                    .frame(width: 40, height: 40)
                    .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(preferences.typingOn ? "Typing Vietnamese" : "Typing English")
                        .font(.headline)
                    Text("\(Text(preferences.inputMethod.title)) · \(Text(preferences.typingMode.title))")
                        .foregroundStyle(.secondary)
                    Text("Press \(preferences.toggleHotkey.display) to switch")
                        .font(.callout)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }

    private var windowCard: some View {
        let listActive = model.window.preferences.activeBindings
        return ModuleCard(
            title: "Windows",
            symbol: SettingsPage.window.symbol,
            color: SettingsPage.window.color,
            isOn: Binding(
                get: { model.window.preferences.enabled },
                set: { model.window.preferences.enabled = $0 }
            ),
            open: { open(.window) }
        ) {
            VStack(alignment: .leading, spacing: 6) {
                Text("^[\(listActive.count) shortcut](inflect: true) on")
                    .font(.headline)
                ForEach(listActive.prefix(3), id: \.action) { entry in
                    HStack(spacing: 8) {
                        LayoutGlyph(action: entry.action)
                        Text(entry.action.title)
                        Spacer()
                        ShortcutCaps(text: entry.combo.display)
                    }
                }
                if listActive.count > 3 {
                    Text("and \(listActive.count - 3) more")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var mouseCard: some View {
        let listMice = model.devices.listMice
        return ModuleCard(
            title: "Mouse",
            symbol: SettingsPage.mouse.symbol,
            color: SettingsPage.mouse.color,
            isOn: Binding(
                get: { model.mouse.preferences.enabled },
                set: { model.mouse.preferences.enabled = $0 }
            ),
            open: { open(.mouse) }
        ) {
            VStack(alignment: .leading, spacing: 6) {
                if listMice.isEmpty {
                    Text("No mouse connected")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                ForEach(listMice) { device in
                    let profile = model.mouse.preferences.profile(for: device.key)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(device.name)
                            .font(.headline)
                        Text(MousePage.summary(of: profile))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var shortcutsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label {
                Text("Quick keys")
                    .font(.headline)
            } icon: {
                SettingsIcon(symbol: "keyboard.fill", color: .orange)
            }
            Divider()
            quickKey(model.vietnamese.preferences.toggleHotkey.display, "Switch Vietnamese / English")
            ForEach(model.window.preferences.activeBindings.prefix(2), id: \.action) { entry in
                quickKey(entry.combo.display, entry.action.title)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .background(.background.secondary, in: .rect(cornerRadius: 14, style: .continuous))
    }

    private func quickKey(_ keys: String, _ title: LocalizedStringResource) -> some View {
        HStack {
            Text(title)
            Spacer()
            ShortcutCaps(text: keys)
        }
    }
}

private struct ModuleCard<Content: View>: View {
    let title: LocalizedStringResource
    let symbol: String
    let color: Color
    @Binding var isOn: Bool
    let open: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label {
                    Text(title)
                        .font(.headline)
                } icon: {
                    SettingsIcon(symbol: symbol, color: color)
                }
                Spacer()
                Toggle(isOn: $isOn) {
                    Text(title)
                }
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
            }
            Divider()
            content
                .opacity(isOn ? 1 : 0.45)
            Spacer(minLength: 0)
            Button(action: open) {
                Text("Settings…")
            }
            .buttonStyle(.link)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .background(.background.secondary, in: .rect(cornerRadius: 14, style: .continuous))
    }
}

struct PermissionCallout: View {
    let permission: AccessibilityPermission

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "hand.raised.fill")
                .font(.title2)
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text("MacUtils needs Accessibility access")
                    .font(.headline)
                Text("Typing, window shortcuts and mouse settings stay off until you allow it in System Settings.")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                permission.request()
                permission.openSystemSettings()
            } label: {
                Text("Open System Settings")
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(14)
        .background(.orange.opacity(0.1), in: .rect(cornerRadius: 14, style: .continuous))
    }
}
