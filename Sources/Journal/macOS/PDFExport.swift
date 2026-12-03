import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// A5 PDFs in the notebook style: white paper (printer-friendly), thin frame, three-box header, dot grid.
@MainActor
enum PDFExport {
    static let pageSize = CGSize(width: 420, height: 595)  // A5 in points
    private static let margin: CGFloat = 28
    private static let headerHeight: CGFloat = 24
    private static let bodySize: CGFloat = 10.5
    private static let lineHeight: CGFloat = 17
    private static let light = NSAppearance(named: .aqua)!

    // MARK: Note

    /// One or more pages; the header repeats on every page.
    static func note(tag1: String, tag2: String, date: String, body: NSAttributedString) -> Data {
        let text = NSMutableAttributedString()
        body.enumerateAttributes(in: NSRange(location: 0, length: body.length)) { attrs, range, _ in
            let piece = (body.string as NSString).substring(with: range)
            text.append(NSAttributedString(string: piece, attributes:
                Theme.attributes(TextStyle(attributes: attrs), size: bodySize, lineHeight: lineHeight)))
        }
        let storage = NSTextStorage(attributedString: text)
        let layout = NSLayoutManager()
        storage.addLayoutManager(layout)

        let frame = CGRect(origin: .zero, size: pageSize).insetBy(dx: margin, dy: margin)
        let textRect = CGRect(x: frame.minX + 10, y: frame.minY + headerHeight + 12,
                              width: frame.width - 20, height: frame.height - headerHeight - 22)
        // Lay text out page by page until every glyph has a place.
        var containers: [NSTextContainer] = []
        repeat {
            let container = NSTextContainer(size: textRect.size)
            container.lineFragmentPadding = 0
            layout.addTextContainer(container)
            containers.append(container)
            _ = layout.glyphRange(for: container)
        } while NSMaxRange(layout.glyphRange(for: containers.last!)) < layout.numberOfGlyphs && containers.count < 500

        return render(pages: containers.count) { page in
            drawFrame(frame, left: tag1, middle: tag2, right: date)
            drawDots(in: textRect, origin: textRect.origin)
            let glyphs = layout.glyphRange(for: containers[page])
            layout.drawBackground(forGlyphRange: glyphs, at: textRect.origin)
            layout.drawGlyphs(forGlyphRange: glyphs, at: textRect.origin)
        }
    }

    // MARK: Tracker

    /// The tracker page itself, rendered as vector PDF.
    static func tracker(store: Store) -> Data {
        // Laid out at app scale so the footer labels fit, then shrunk onto A5.
        let scale: CGFloat = 0.75
        let view = TrackerPage(store: store, printing: true)
            .padding(margin / scale)
            .frame(width: pageSize.width / scale, height: pageSize.height / scale)
            .background(Color.white)
            .environment(\.colorScheme, .light)
        let renderer = ImageRenderer(content: view)
        let data = NSMutableData()
        light.performAsCurrentDrawingAppearance {
            renderer.render { _, draw in
                var box = CGRect(origin: .zero, size: pageSize)
                guard let consumer = CGDataConsumer(data: data),
                      let context = CGContext(consumer: consumer, mediaBox: &box, nil) else { return }
                context.beginPDFPage(nil)
                context.scaleBy(x: scale, y: scale)
                draw(context)
                context.endPDFPage()
                context.closePDF()
            }
        }
        return data as Data
    }

    // MARK: Saving

    /// Asks where to save, then writes the PDF.
    static func save(_ data: Data, suggestedName: String) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = suggestedName
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try data.write(to: url, options: .atomic)
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    // MARK: Drawing

    /// Draws `pages` pages in a top-left (flipped) coordinate space, like the app.
    private static func render(pages: Int, draw: (Int) -> Void) -> Data {
        let data = NSMutableData()
        var box = CGRect(origin: .zero, size: pageSize)
        guard let consumer = CGDataConsumer(data: data),
              let context = CGContext(consumer: consumer, mediaBox: &box, nil) else { return Data() }
        light.performAsCurrentDrawingAppearance {
            for page in 0..<max(pages, 1) {
                context.beginPDFPage(nil)
                context.saveGState()
                context.translateBy(x: 0, y: pageSize.height)
                context.scaleBy(x: 1, y: -1)
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
                NSColor.white.setFill()
                CGRect(origin: .zero, size: pageSize).fill()
                draw(page)
                NSGraphicsContext.restoreGraphicsState()
                context.restoreGState()
                context.endPDFPage()
            }
        }
        context.closePDF()
        return data as Data
    }

    private static func drawFrame(_ frame: CGRect, left: String, middle: String, right: String) {
        Theme.rule.setStroke()
        let path = NSBezierPath(rect: frame)
        let headerBottom = frame.minY + headerHeight
        path.move(to: CGPoint(x: frame.minX, y: headerBottom))
        path.line(to: CGPoint(x: frame.maxX, y: headerBottom))
        let splits = [frame.minX + frame.width * 0.37, frame.minX + frame.width * 0.72]
        for x in splits {
            path.move(to: CGPoint(x: x, y: frame.minY))
            path.line(to: CGPoint(x: x, y: headerBottom))
        }
        path.lineWidth = 0.6
        path.stroke()

        let attrs: [NSAttributedString.Key: Any] = [.font: Theme.sans(8.5), .foregroundColor: Theme.ink]
        let y = frame.minY + (headerHeight - 11) / 2
        (left as NSString).draw(in: CGRect(x: frame.minX + 7, y: y, width: splits[0] - frame.minX - 14, height: 12), withAttributes: attrs)
        (middle as NSString).draw(in: CGRect(x: splits[0] + 7, y: y, width: splits[1] - splits[0] - 14, height: 12), withAttributes: attrs)
        let rightSize = (right as NSString).size(withAttributes: attrs)
        (right as NSString).draw(at: CGPoint(x: frame.maxX - 7 - rightSize.width, y: y), withAttributes: attrs)
    }

    private static func drawDots(in rect: CGRect, origin: CGPoint) {
        Theme.dot.setFill()
        var y = origin.y
        while y <= rect.maxY {
            var x = origin.x
            while x <= rect.maxX {
                NSBezierPath(ovalIn: CGRect(x: x - 0.6, y: y - 0.6, width: 1.2, height: 1.2)).fill()
                x += lineHeight
            }
            y += lineHeight
        }
    }
}
