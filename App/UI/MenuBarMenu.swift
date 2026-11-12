// MIT License
// Copyright (c) 2026 MacUtils

import MacUtilsCore
import SwiftUI
import VietTyping

struct MenuBarLabel: View {
    let model: AppModel

    var body: some View {
        let preferences = model.vietnamese.preferences
        if preferences.moduleEnabled {
            Image(nsImage: MenuBarIcon.outlinedLetter(preferences.typingOn ? "V" : "E"))
                .accessibilityLabel(preferences.typingOn ? Text("Typing Vietnamese") : Text("Typing English"))
        } else {
            Image(systemName: "macwindow.on.rectangle")
                .accessibilityLabel(Text(verbatim: "MacUtils"))
        }
    }
}

struct MenuBarMenu: View {
    let model: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        @Bindable var vietnamese = model.vietnamese
        if vietnamese.preferences.moduleEnabled {
            Toggle(isOn: $vietnamese.preferences.typingOn) {
                Text("Vietnamese  \(vietnamese.preferences.toggleHotkey.display)")
            }
            Picker(selection: $vietnamese.preferences.inputMethod) {
                ForEach(VietInputMethod.allCases, id: \.self) { method in
                    Text(method.title).tag(method)
                }
            } label: {
                Text("Input style")
            }
            Picker(selection: $vietnamese.preferences.typingMode) {
                ForEach(VietnameseTypingMode.allCases, id: \.self) { mode in
                    Text(mode.title).tag(mode)
                }
            } label: {
                Text("Method")
            }
            Picker(selection: $vietnamese.preferences.codeTable) {
                ForEach(VietCodeTable.allCases, id: \.self) { table in
                    Text(table.title).tag(table)
                }
            } label: {
                Text("Character set")
            }
            Divider()
        }

        let listActive = model.window.preferences.activeBindings
        if !listActive.isEmpty {
            Menu {
                ForEach(listActive, id: \.action) { entry in
                    Button {
                        model.perform(entry.action)
                    } label: {
                        Text("\(Text(entry.action.title))    \(entry.combo.display)")
                    }
                }
            } label: {
                Text("Window Layout")
            }
            Divider()
        }

        Button {
            openSettings()
        } label: {
            Text("MacUtils Settings…")
        }
        .keyboardShortcut(",")
        Button {
            NSApp.terminate(nil)
        } label: {
            Text("Quit MacUtils")
        }
        .keyboardShortcut("q")
    }

    private func openSettings() {
        openWindow(id: SettingsWindow.id)
        NSApp.activate()
    }
}
