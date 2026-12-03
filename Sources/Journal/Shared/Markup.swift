#if os(macOS)
import AppKit
#else
import UIKit
#endif

// Body is stored as plain text: **bold**, <i>italic</i>, <u>underline</u>, ~~strikethrough~~.
enum Markup {
    private static let markers: [(style: TextStyle, open: String, close: String)] = [
        (.bold, "**", "**"),
        (.italic, "<i>", "</i>"),
        (.underline, "<u>", "</u>"),
        (.strikethrough, "~~", "~~"),
    ]

    static func serialize(_ text: NSAttributedString) -> String {
        var out = ""
        var open: [TextStyle] = []  // stack, so markers stay nested
        func close(downTo keep: TextStyle) {
            while let last = open.last, !keep.isSuperset(of: open.reduce(into: TextStyle()) { $0.insert($1) }) {
                out += markers.first { $0.style == last }!.close
                open.removeLast()
            }
        }
        text.enumerateAttributes(in: NSRange(location: 0, length: text.length)) { attrs, range, _ in
            let wanted = TextStyle(attributes: attrs)
            close(downTo: wanted)
            for marker in markers where wanted.contains(marker.style) && !open.contains(marker.style) {
                out += marker.open
                open.append(marker.style)
            }
            out += (text.string as NSString).substring(with: range)
        }
        close(downTo: [])
        return out
    }

    static func parse(_ source: String) -> NSAttributedString {
        let result = NSMutableAttributedString()
        var style: TextStyle = []
        var buffer = ""
        func flush() {
            guard !buffer.isEmpty else { return }
            result.append(NSAttributedString(string: buffer, attributes: Theme.attributes(style)))
            buffer = ""
        }
        var rest = Substring(source)
        outer: while !rest.isEmpty {
            for marker in markers {
                if marker.open == marker.close, rest.hasPrefix(marker.open) {
                    flush(); style.formSymmetricDifference(marker.style); rest = rest.dropFirst(marker.open.count); continue outer
                }
                if marker.open != marker.close, rest.hasPrefix(marker.open) {
                    flush(); style.insert(marker.style); rest = rest.dropFirst(marker.open.count); continue outer
                }
                if marker.open != marker.close, rest.hasPrefix(marker.close) {
                    flush(); style.remove(marker.style); rest = rest.dropFirst(marker.close.count); continue outer
                }
            }
            buffer.append(rest.removeFirst())
        }
        flush()
        return result
    }
}
