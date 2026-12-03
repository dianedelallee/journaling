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

    static let lineHeight: CGFloat = 24
    static let bodySize: CGFloat = 14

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
            .font: sans(size, bold: style.contains(.bold), italic: style.contains(.italic)),
            .foregroundColor: ink,
            .paragraphStyle: paragraph(lineHeight: lineHeight),
        ]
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
        if font?.isItalic ?? false { insert(.italic) }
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
