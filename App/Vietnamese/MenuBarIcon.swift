// MIT License
// Copyright (c) 2026 MacUtils

import AppKit

enum MenuBarIcon {
    /// Hollow letter (outline only) as a template image, so the menu bar draws it white or black to match.
    static func outlinedLetter(_ letter: String) -> NSImage {
        let text = NSAttributedString(
            string: letter,
            attributes: [
                .font: NSFont.systemFont(ofSize: 15, weight: .bold),
                .strokeColor: NSColor.black,
                // A positive stroke width draws the outline without filling the glyph.
                .strokeWidth: 4.5
            ]
        )
        let textSize = text.size()
        let size = NSSize(width: ceil(textSize.width) + 2, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            text.draw(at: NSPoint(x: (rect.width - textSize.width) / 2, y: (rect.height - textSize.height) / 2))
            return true
        }
        image.isTemplate = true
        return image
    }
}
