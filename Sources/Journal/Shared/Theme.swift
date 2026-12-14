#if os(macOS)
import AppKit
#else
import UIKit
#endif
import SwiftUI

enum Theme {
    static let paper = PlatformColor.dynamic(light: PlatformColor(hex: 0xF6F1E4), dark: PlatformColor(hex: 0x000000))
    static let ink = PlatformColor.dynamic(light: PlatformColor(hex: 0x34302B), dark: PlatformColor(hex: 0xEFE7D4))
    static let rule = PlatformColor.dynamic(light: PlatformColor(hex: 0xC9BFAB), dark: PlatformColor(hex: 0xEFE7D4, alpha: 0.35))
    static let dot = PlatformColor.dynamic(light: PlatformColor(hex: 0xC2B8A3), dark: PlatformColor(hex: 0xEFE7D4, alpha: 0.28))

    /// The font notes are written in; set by the store from Settings.
    nonisolated(unsafe) static var writingFont: WritingFont = .modern

    /// The size notes are written at; set by the store from Settings.
    nonisolated(unsafe) static var textSize: TextSize = .small

    static var lineHeight: CGFloat { textSize.lineHeight }
    static var bodySize: CGFloat { textSize.bodySize }
    /// Dot grid behind pages that hold no text (tracker, welcome, tiles): never changes with the text size.
    static let gridStep: CGFloat = 24

    static func sans(_ size: CGFloat, bold: Bool = false) -> PlatformFont {
        let name = bold ? "HelveticaNeue-Bold" : "HelveticaNeue"
        return PlatformFont(name: name, size: size) ?? PlatformFont.systemFont(ofSize: size, weight: bold ? .semibold : .regular)
    }

    static func paragraph(lineHeight: CGFloat = lineHeight) -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.minimumLineHeight = lineHeight
        style.maximumLineHeight = lineHeight
        return style
    }

    static func sans(_ size: CGFloat, bold: Bool = false, italic: Bool) -> PlatformFont {
        guard italic else { return sans(size, bold: bold) }
        let name = bold ? "HelveticaNeue-BoldItalic" : "HelveticaNeue-Italic"
        return PlatformFont(name: name, size: size) ?? sans(size, bold: bold).italicized
    }

    static func attributes(_ style: TextStyle = [], size: CGFloat = bodySize, lineHeight: CGFloat = lineHeight) -> [NSAttributedString.Key: Any] {
        var attrs: [NSAttributedString.Key: Any] = [
            .font: writingFont.font(size, bold: style.contains(.bold), italic: style.contains(.italic)),
            .foregroundColor: ink,
            .paragraphStyle: paragraph(lineHeight: lineHeight),
        ]
        // Handwriting and typewriter have no italic face: slant the regular one.
        if style.contains(.italic), !writingFont.hasItalic { attrs[.obliqueness] = 0.18 }
        if style.contains(.underline) { attrs[.underlineStyle] = NSUnderlineStyle.single.rawValue }
        if style.contains(.strikethrough) { attrs[.strikethroughStyle] = NSUnderlineStyle.single.rawValue }
        return attrs
    }
}

/// The only styles the journal supports.
struct TextStyle: OptionSet, Hashable {
    let rawValue: Int
    static let bold = TextStyle(rawValue: 1)
    static let italic = TextStyle(rawValue: 2)
    static let underline = TextStyle(rawValue: 4)
    static let strikethrough = TextStyle(rawValue: 8)

    init(rawValue: Int) { self.rawValue = rawValue }

    init(attributes attrs: [NSAttributedString.Key: Any]) {
        self = []
        let font = attrs[.font] as? PlatformFont
        if font?.isBold ?? false { insert(.bold) }
        if font?.isItalic ?? false || ((attrs[.obliqueness] as? NSNumber)?.doubleValue ?? 0) > 0 { insert(.italic) }
        if ((attrs[.underlineStyle] as? Int) ?? 0) != 0 { insert(.underline) }
        if ((attrs[.strikethroughStyle] as? Int) ?? 0) != 0 { insert(.strikethrough) }
    }
}

/// Day or night paper, or follow the system.
enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: L10n.t(.appearanceSystem)
        case .light: L10n.t(.appearanceLight)
        case .dark: L10n.t(.appearanceDark)
        }
    }
}

// SwiftUI counterparts of the theme, shared by every view.
let ink = Color(platform: Theme.ink)
let rule = Color(platform: Theme.rule)
let dotColor = Color(platform: Theme.dot)
let paperColor = Color(platform: Theme.paper)
let hairline: CGFloat = 0.75

func sans(_ size: CGFloat, bold: Bool = false) -> Font {
    .custom(bold ? "HelveticaNeue-Bold" : "HelveticaNeue", size: size)
}

/// How large notes are written. The line height grows with it, so the text stays on the dot grid.
enum TextSize: String, CaseIterable, Identifiable {
    case small, medium, large

    var id: String { rawValue }

    var bodySize: CGFloat {
        switch self {
        case .small: 14
        case .medium: 16
        case .large: 18
        }
    }

    var lineHeight: CGFloat {
        switch self {
        case .small: 24
        case .medium: 27
        case .large: 30
        }
    }

    var label: String {
        switch self {
        case .small: L10n.t(.sizeSmall)
        case .medium: L10n.t(.sizeMedium)
        case .large: L10n.t(.sizeLarge)
        }
    }
}

/// Fonts for the notes. All ship with macOS and iOS.
enum WritingFont: String, CaseIterable, Identifiable {
    case modern, handwriting, typewriter

    var id: String { rawValue }

    var label: String {
        switch self {
        case .modern: L10n.t(.fontModern)
        case .handwriting: L10n.t(.fontHandwriting)
        case .typewriter: L10n.t(.fontTypewriter)
        }
    }

    /// Regular and bold faces; italic exists only for Helvetica Neue.
    private var faces: (regular: String, bold: String) {
        switch self {
        case .modern: ("HelveticaNeue", "HelveticaNeue-Bold")
        case .handwriting: ("Noteworthy-Light", "Noteworthy-Bold")
        case .typewriter: ("AmericanTypewriter", "AmericanTypewriter-Bold")
        }
    }

    var hasItalic: Bool { self == .modern }

    /// Evens out how large each face looks at the same point size.
    private var scale: CGFloat {
        switch self {
        case .modern: 1
        case .handwriting: 1.08
        case .typewriter: 0.95
        }
    }

    func font(_ size: CGFloat, bold: Bool = false, italic: Bool = false) -> PlatformFont {
        if self == .modern { return Theme.sans(size, bold: bold, italic: italic) }
        return PlatformFont(name: bold ? faces.bold : faces.regular, size: (size * scale).rounded())
            ?? Theme.sans(size, bold: bold)
    }
}
