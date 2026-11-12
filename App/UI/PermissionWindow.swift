// MIT License
// Copyright (c) 2026 MacUtils

import AppKit
import SwiftUI

/// First-run window asking for the Accessibility permission; closes itself once it is granted.
enum PermissionWindow {
    private static var window: NSWindow?

    static func show(model: AppModel) {
        if window == nil {
            let hosting = NSHostingController(rootView: PermissionView(permission: model.permission) {
                window?.close()
                window = nil
            })
            let newWindow = NSWindow(contentViewController: hosting)
            newWindow.styleMask = [.titled, .closable, .fullSizeContentView]
            newWindow.titlebarAppearsTransparent = true
            newWindow.title = ""
            newWindow.isReleasedWhenClosed = false
            newWindow.center()
            window = newWindow
        }
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }
}

struct PermissionView: View {
    let permission: AccessibilityPermission
    let done: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 72, height: 72)
            VStack(spacing: 6) {
                Text("Allow MacUtils to control your Mac")
                    .font(.title2.weight(.semibold))
                Text("macOS asks for Accessibility access once. Without it nothing below works.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 12) {
                reason("character.bubble.fill", .red, "Vietnamese typing", "Reads keys to turn Telex / VNI into Vietnamese.")
                reason("macwindow", .blue, "Window shortcuts", "Moves and resizes the front window.")
                reason("computermouse.fill", .indigo, "Mouse", "Changes scrolling and side buttons of your mouse.")
            }
            .padding(14)
            .background(.background.secondary, in: .rect(cornerRadius: 12, style: .continuous))

            if permission.isTrusted {
                StatusBadge(text: "Access granted")
                Button {
                    done()
                } label: {
                    Text("Done")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            } else {
                Button {
                    permission.request()
                    permission.openSystemSettings()
                } label: {
                    Text("Open System Settings")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                Text("Turn on MacUtils in Privacy & Security › Accessibility. This window updates by itself.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(28)
        .frame(width: 440)
    }

    private func reason(
        _ symbol: String,
        _ color: Color,
        _ title: LocalizedStringResource,
        _ detail: LocalizedStringResource
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            SettingsIcon(symbol: symbol, color: color, size: 26)
            RowLabel(title: title, detail: detail)
            Spacer(minLength: 0)
        }
    }
}
