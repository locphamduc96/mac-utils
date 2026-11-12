// MIT License
// Copyright (c) 2026 MacUtils

import MacUtilsCore
import SwiftUI

/// White symbol on a coloured rounded square, like System Settings' sidebar.
struct SettingsIcon: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 20

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.55, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color.gradient, in: .rect(cornerRadius: size * 0.27, style: .continuous))
    }
}

/// Title with a secondary line under it, for rows whose control sits on the right.
struct RowLabel: View {
    let title: LocalizedStringResource
    var detail: LocalizedStringResource?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
            if let detail {
                Text(detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Small capsule status: green when fine, orange when the user has something to do.
struct StatusBadge: View {
    let text: LocalizedStringResource
    var isOK = true

    var body: some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: isOK ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
        }
        .font(.callout.weight(.medium))
        .foregroundStyle(isOK ? Color.green : Color.orange)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background((isOK ? Color.green : Color.orange).opacity(0.12), in: .capsule)
    }
}

/// Key caps of a shortcut, e.g. ⌃⌥C.
struct ShortcutCaps: View {
    let text: String
    var dimmed = false

    var body: some View {
        Text(text)
            .font(.system(.callout, design: .rounded).weight(.medium))
            .monospacedDigit()
            .foregroundStyle(dimmed ? .tertiary : .primary)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(.quaternary.opacity(0.6), in: .rect(cornerRadius: 5, style: .continuous))
    }
}

/// Miniature screen with the area a layout fills.
struct LayoutGlyph: View {
    let action: WindowAction
    var isOn = true

    private static let screen = CGRect(x: 0, y: 0, width: 300, height: 200)

    var body: some View {
        Canvas { context, size in
            let scale = size.width / Self.screen.width
            let outer = CGRect(origin: .zero, size: size).insetBy(dx: 0.75, dy: 0.75)
            context.stroke(Path(roundedRect: outer, cornerRadius: 3), with: .style(.secondary), lineWidth: 1.2)
            for rect in Self.areas(for: action) {
                // Layouts are in AppKit coordinates (origin bottom-left); the canvas starts top-left.
                let flipped = CGRect(
                    x: rect.minX * scale,
                    y: size.height - rect.maxY * scale,
                    width: rect.width * scale,
                    height: rect.height * scale
                ).insetBy(dx: 2.5, dy: 2.5)
                context.fill(
                    Path(roundedRect: flipped, cornerRadius: 1.5),
                    with: isOn ? .style(.tint) : .style(.tertiary)
                )
            }
        }
        .frame(width: 30, height: 20)
    }

    private static func areas(for action: WindowAction) -> [CGRect] {
        let window = CGRect(x: 90, y: 60, width: 120, height: 80)
        switch action {
        case .restore:
            return [window]
        case .nextDisplay:
            return [CGRect(x: 160, y: 50, width: 140, height: 100)]
        case .previousDisplay:
            return [CGRect(x: 0, y: 50, width: 140, height: 100)]
        default:
            return [WindowLayout.frame(for: action, window: window, screen: screen) ?? window]
        }
    }
}
