// MIT License
// Copyright (c) 2026 MacUtils

#if DEBUG
    import AppKit
    import ObjectiveC
    import Carbon.HIToolbox
    import MacUtilsCore
    import SwiftUI

    /// Renders every screen with sample data to PNG for design review, then quits:
    /// `MacUtils.app/Contents/MacOS/MacUtils -renderDesign /abs/dir -AppleLanguages '(vi)'`
    /// Uses its own UserDefaults domain, so the real settings are never touched.
    enum DesignRenderer {
        static func runIfRequested() -> Bool {
            guard let path = UserDefaults.standard.string(forKey: "renderDesign") else {
                return false
            }
            let directory = URL(fileURLWithPath: path, isDirectory: true)
            // Controls draw in their inactive (grey) look unless the app is active, and macOS does not let an app
            // started from a shell take focus: pretend it is active.
            let isActive = class_getInstanceMethod(NSApplication.self, #selector(getter: NSApplication.isActive))!
            let alwaysActive: @convention(block) (AnyObject) -> Bool = { _ in true }
            method_setImplementation(isActive, imp_implementationWithBlock(alwaysActive))
            Task { @MainActor in
                do {
                    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                    try await render(to: directory)
                } catch {
                    FileHandle.standardError.write(Data("renderDesign failed: \(error)\n".utf8))
                }
                NSApp.terminate(nil)
            }
            return true
        }

        private static func sampleModel(trusted: Bool) -> AppModel {
            let suiteName = "com.rhodo.MacUtils.design"
            let defaults = UserDefaults(suiteName: suiteName)!
            defaults.removePersistentDomain(forName: suiteName)
            let devices = DeviceStore(listDevices: [
                PointingDevice(
                    key: DeviceKey(vendorID: 0x373B, productID: 0x1085),
                    name: "VXE Mouse 1K Dongle",
                    kind: .mouse,
                    transport: "USB",
                    isActive: true
                ),
                PointingDevice(
                    key: DeviceKey(vendorID: 0x4E8, productID: 0x7021),
                    name: "BT Keyboard-1503",
                    kind: .mouse,
                    transport: "Bluetooth"
                ),
                PointingDevice(
                    key: DeviceKey(vendorID: 0x5AC, productID: 0x0),
                    name: "Apple Internal Trackpad",
                    kind: .trackpad,
                    transport: "SPI"
                )
            ])
            let model = AppModel(defaults: defaults, devices: devices, permission: AccessibilityPermission(isTrusted: trusted))
            model.vietnamese.preferences.typingMode = .inputMethod
            model.vietnamese.preferences.listMacros = [
                VietnameseMacro(shortcut: "vn", expansion: "Việt Nam"),
                VietnameseMacro(shortcut: "ko", expansion: "không"),
                VietnameseMacro(shortcut: "dc", expansion: "được")
            ]
            model.vietnamese.preferences.listAppRules = [
                VietnameseAppRule(bundleID: "com.mitchellh.ghostty", name: "Ghostty", injection: .slower),
                VietnameseAppRule(bundleID: "com.apple.dt.Xcode", name: "Xcode", excluded: true)
            ]
            var profile = MouseProfile()
            profile.pointerSpeed = 0.35
            profile.reverseVertical = true
            profile.scrollSpeed = 1.5
            profile.smoothScrolling = true
            model.mouse.preferences.setProfile(profile, for: devices.listDevices[0].key)
            return model
        }

        private static func render(to directory: URL) async throws {
            let language = Locale.preferredLanguages.first?.hasPrefix("vi") == true ? "vi" : "en"
            for appearance in [NSAppearance.Name.aqua, .darkAqua] {
                let suffix = "\(language)-\(appearance == .aqua ? "light" : "dark")"
                let model = sampleModel(trusted: true)
                for (index, page) in SettingsPage.allCases.enumerated() {
                    let view = SettingsView(model: model, page: page)
                    try await save(view, size: SettingsWindow.size, appearance: appearance, to: directory, name: "\(index + 1)-\(page.rawValue)-\(suffix)")
                    if page != .overview, page != .general {
                        // Whole page in one image: the same view in a window tall enough for everything.
                        let tallSize = CGSize(width: SettingsWindow.size.width, height: tallHeight(page))
                        let tall = SettingsView(model: model, page: page, size: tallSize)
                        try await save(tall, size: tallSize, appearance: appearance, to: directory, name: "\(index + 1)-\(page.rawValue)-full-\(suffix)")
                    }
                }
                let untrusted = sampleModel(trusted: false)
                try await save(SettingsView(model: untrusted, page: .overview), size: SettingsWindow.size, appearance: appearance, to: directory, name: "1-overview-no-permission-\(suffix)")
                try await save(PermissionView(permission: untrusted.permission) {}, size: nil, appearance: appearance, to: directory, name: "7-permission-\(suffix)", titled: false)
                try await save(MenuPreview(model: model), size: nil, appearance: appearance, to: directory, name: "8-menu-\(suffix)", titled: false)
            }
        }

        private static func tallHeight(_ page: SettingsPage) -> CGFloat {
            switch page {
            case .vietnamese:
                return 1180
            case .window:
                return 1800
            case .mouse:
                return 1000
            default:
                return SettingsWindow.size.height
            }
        }

        private static func save(
            _ view: some View,
            size: CGSize?,
            appearance: NSAppearance.Name,
            to directory: URL,
            name: String,
            titled: Bool = true
        ) async throws {
            let hosting = NSHostingView(rootView: view.environment(\.controlActiveState, .key))
            let contentSize = size ?? hosting.fittingSize
            let window = UnconstrainedWindow(
                contentRect: NSRect(origin: .zero, size: contentSize),
                styleMask: titled ? [.titled, .closable, .miniaturizable, .fullSizeContentView] : [.titled, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            window.isReleasedWhenClosed = false
            window.appearance = NSAppearance(named: appearance)
            window.titlebarAppearsTransparent = !titled
            window.title = titled ? "MacUtils" : ""
            if !titled {
                window.standardWindowButton(.closeButton)?.isHidden = true
                window.standardWindowButton(.miniaturizeButton)?.isHidden = true
                window.standardWindowButton(.zoomButton)?.isHidden = true
            }
            window.contentView = hosting
            window.setContentSize(contentSize)
            window.setFrameOrigin(NSPoint(x: 40, y: 40))
            NSApp.activate()
            window.makeKeyAndOrderFront(nil)
            try await Task.sleep(for: .milliseconds(900))

            defer {
                window.close()
            }
            guard let image = WindowCapture.image(of: window) else {
                throw CocoaError(.fileWriteUnknown)
            }
            let bitmap = NSBitmapImageRep(cgImage: image)
            guard let png = bitmap.representation(using: .png, properties: [:]) else {
                return
            }
            try png.write(to: directory.appendingPathComponent("\(name).png"))
        }
    }

    /// Lets a window grow taller than the screen, for whole-page images.
    /// Also draws as the active window: an app started from a shell may not take focus.
    private final class UnconstrainedWindow: NSWindow {
        override func constrainFrameRect(_ frameRect: NSRect, to _: NSScreen?) -> NSRect {
            frameRect
        }

        override var isKeyWindow: Bool {
            true
        }

        override var isMainWindow: Bool {
            true
        }

        @objc func _hasActiveAppearance() -> Bool {
            true
        }

        @objc func _hasActiveAppearanceIgnoringKeyFocus() -> Bool {
            true
        }

        @objc func _hasKeyAppearance() -> Bool {
            true
        }

        @objc func _hasMainAppearance() -> Bool {
            true
        }
    }

    /// The window server's picture of one of our own windows, glass and all. An app may always capture its own
    /// windows; `CGWindowListCreateImage` is hidden from the macOS 15+ SDK, so it is looked up at run time.
    private enum WindowCapture {
        private typealias CreateImage = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?

        static func image(of window: NSWindow) -> CGImage? {
            guard let handle = dlopen(nil, RTLD_NOW), let symbol = dlsym(handle, "CGWindowListCreateImage") else {
                return nil
            }
            let create = unsafeBitCast(symbol, to: CreateImage.self)
            let includingWindow: UInt32 = 1 << 3
            let boundsIgnoreFraming: UInt32 = 1 << 0
            let bestResolution: UInt32 = 1 << 3
            return create(.null, includingWindow, UInt32(window.windowNumber), boundsIgnoreFraming | bestResolution)?
                .takeRetainedValue()
        }
    }

    /// Picture of the menu bar menu. The real menu is an NSMenu, which cannot be drawn off screen.
    private struct MenuPreview: View {
        let model: AppModel

        var body: some View {
            let preferences = model.vietnamese.preferences
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 14) {
                    Spacer()
                    Image(nsImage: MenuBarIcon.outlinedLetter("V"))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.quaternary, in: .rect(cornerRadius: 5))
                    Image(systemName: "wifi")
                    Image(systemName: "battery.75percent")
                    Text(verbatim: "21:30")
                }
                .font(.system(size: 13))
                .padding(.horizontal, 12)
                .frame(height: 26)
                .background(.bar)

                VStack(alignment: .leading, spacing: 0) {
                    item(Text("Vietnamese  \(preferences.toggleHotkey.display)"), checked: preferences.typingOn)
                    item(Text("Input style"), trailing: Text(preferences.inputMethod.title), submenu: true)
                    item(Text("Method"), trailing: Text(preferences.typingMode.title), submenu: true)
                    item(Text("Character set"), trailing: Text(preferences.codeTable.title), submenu: true)
                    Divider().padding(.vertical, 4)
                    item(Text("Window Layout"), submenu: true)
                    Divider().padding(.vertical, 4)
                    item(Text("MacUtils Settings…"), shortcut: "⌘,")
                    item(Text("Quit MacUtils"), shortcut: "⌘Q")
                }
                .padding(5)
                .frame(width: 300)
                .background(.regularMaterial, in: .rect(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.separator))
                .padding(.leading, 120)
                .padding(.top, 4)
                .padding(.bottom, 16)
            }
            .frame(width: 440)
        }

        private func item(_ title: Text, checked: Bool = false, trailing: Text? = nil, submenu: Bool = false, shortcut: String? = nil) -> some View {
            HStack(spacing: 6) {
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .semibold))
                    .opacity(checked ? 1 : 0)
                    .frame(width: 14)
                title
                Spacer()
                if let trailing {
                    trailing.foregroundStyle(.secondary)
                }
                if let shortcut {
                    Text(verbatim: shortcut).foregroundStyle(.secondary)
                }
                if submenu {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .font(.system(size: 13))
            .padding(.horizontal, 8)
            .frame(height: 24)
        }
    }
#endif
