// MIT License
// Copyright (c) 2026 MacUtils

import AppKit
import SwiftUI

struct GeneralPage: View {
    let model: AppModel

    var body: some View {
        @Bindable var general = model.general
        Form {
            Section {
                Picker(selection: $general.language) {
                    Text("System").tag(AppLanguage.system)
                    Text(verbatim: "Tiếng Việt").tag(AppLanguage.vietnamese)
                    Text(verbatim: "English").tag(AppLanguage.english)
                } label: {
                    Text("Language")
                }
                if general.language != general.launchLanguage {
                    HStack {
                        Text("Takes effect after MacUtils restarts.")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button {
                            Self.relaunch()
                        } label: {
                            Text("Restart Now")
                        }
                    }
                }
                Toggle(isOn: Binding(get: { general.launchesAtLogin }, set: { general.setLaunchesAtLogin($0) })) {
                    Text("Open at login")
                }
                if let error = general.loginItemError {
                    Text(error)
                        .foregroundStyle(.red)
                }
            }

            Section("Permissions") {
                LabeledContent {
                    if model.permission.isTrusted {
                        StatusBadge(text: "Granted")
                    } else {
                        Button {
                            model.permission.request()
                            model.permission.openSystemSettings()
                        } label: {
                            Text("Open System Settings")
                        }
                    }
                } label: {
                    RowLabel(title: "Accessibility", detail: "Needed to catch keys, move windows and change mouse events.")
                }
                LabeledContent {
                    if VietnameseInputSource.isEnabled {
                        StatusBadge(text: "Installed")
                    } else if VietnameseInputSource.isInstalled {
                        StatusBadge(text: "Not added in Input Sources", isOK: false)
                    } else {
                        StatusBadge(text: "Not installed", isOK: false)
                    }
                } label: {
                    RowLabel(title: "MacUtils Vietnamese input source", detail: "Used by the macOS input source typing method.")
                }
            }

            Section("About") {
                LabeledContent {
                    Text(verbatim: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–")
                        .monospacedDigit()
                } label: {
                    Text("Version")
                }
                LabeledContent {
                    Link(destination: URL(string: "https://github.com/locphamduc96/mac-utils")!) {
                        Text(verbatim: "github.com/locphamduc96/mac-utils")
                    }
                } label: {
                    Text("Source code")
                }
                Text("MIT License. Window layouts follow the behaviour of Rectangle; the typing engine and mouse handling are written for MacUtils.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    static func relaunch() {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration) { _, _ in
            DispatchQueue.main.async {
                NSApp.terminate(nil)
            }
        }
    }
}
