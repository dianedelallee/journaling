import AppKit
import SwiftUI

enum Theme {
    static let paper = dynamic(light: NSColor(hex: 0xF6F1E4), dark: NSColor(hex: 0x000000))
    static let ink = dynamic(light: NSColor(hex: 0x34302B), dark: NSColor(hex: 0xEFE7D4))
    static let rule = dynamic(light: NSColor(hex: 0xC9BFAB), dark: NSColor(hex: 0xEFE7D4, alpha: 0.35))
    static let dot = dynamic(light: NSColor(hex: 0xC2B8A3), dark: NSColor(hex: 0xEFE7D4, alpha: 0.28))

    static let lineHeight: CGFloat = 24
    static let bodySize: CGFloat = 14

    static func sans(_ size: CGFloat, bold: Bool = false) -> NSFont {
        let name = bold ? "HelveticaNeue-Bold" : "HelveticaNeue"
        return NSFont(name: name, size: size) ?? NSFont.systemFont(ofSize: size, weight: bold ? .semibold : .regular)
    }

    static func paragraph(lineHeight: CGFloat = lineHeight) -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.minimumLineHeight = lineHeight
        style.maximumLineHeight = lineHeight
        return style
    }

    static func sans(_ size: CGFloat, bold: Bool = false, italic: Bool) -> NSFont {
        guard italic else { return sans(size, bold: bold) }
        let name = bold ? "HelveticaNeue-BoldItalic" : "HelveticaNeue-Italic"
        return NSFont(name: name, size: size) ?? NSFontManager.shared.convert(sans(size, bold: bold), toHaveTrait: .italicFontMask)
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

    private static func dynamic(light: NSColor, dark: NSColor) -> NSColor {
        NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        }
    }
}

extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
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
        let font = attrs[.font] as? NSFont
        if font?.isBold ?? false { insert(.bold) }
        if font?.fontDescriptor.symbolicTraits.contains(.italic) ?? false { insert(.italic) }
        if ((attrs[.underlineStyle] as? Int) ?? 0) != 0 { insert(.underline) }
        if ((attrs[.strikethroughStyle] as? Int) ?? 0) != 0 { insert(.strikethrough) }
    }
}

extension NSFont {
    var isBold: Bool { fontDescriptor.symbolicTraits.contains(.bold) || NSFontManager.shared.weight(of: self) >= 8 }
}
