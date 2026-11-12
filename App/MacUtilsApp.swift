// MIT License
// Copyright (c) 2026 MacUtils

import SwiftUI

@main
struct MacUtilsApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuBarMenu(model: appDelegate.model)
        } label: {
            MenuBarLabel(model: appDelegate.model)
        }

        Window("MacUtils", id: SettingsWindow.id) {
            SettingsView(model: appDelegate.model)
        }
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = AppModel(defaults: .standard, devices: DeviceStore())

    func applicationDidFinishLaunching(_: Notification) {
        #if DEBUG
            if DesignRenderer.runIfRequested() {
                return
            }
        #endif
        model.start()
    }

    func applicationWillTerminate(_: Notification) {
        model.stop()
    }
}
