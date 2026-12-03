import SwiftUI
import UIKit

/// Same A5 notebook PDFs as on the Mac: white paper, thin frame, three-box header, dot grid.
@MainActor
enum PDFExport {
    static let pageSize = CGSize(width: 420, height: 595)  // A5 in points
    private static let margin: CGFloat = 28
    private static let headerHeight: CGFloat = 24
    private static let bodySize: CGFloat = 10.5
    private static let lineHeight: CGFloat = 17
    private static let light = UITraitCollection(userInterfaceStyle: .light)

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
        var containers: [NSTextContainer] = []
        repeat {
            let container = NSTextContainer(size: textRect.size)
            container.lineFragmentPadding = 0
            layout.addTextContainer(container)
            containers.append(container)
            _ = layout.glyphRange(for: container)
        } while NSMaxRange(layout.glyphRange(for: containers.last!)) < layout.numberOfGlyphs && containers.count < 500

        var data = Data()
        light.performAsCurrent {
            data = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: pageSize)).pdfData { context in
                for page in containers.indices {
                    context.beginPage()
                    drawFrame(frame, left: tag1, middle: tag2, right: date)
                    drawDots(in: textRect)
                    let glyphs = layout.glyphRange(for: containers[page])
                    layout.drawBackground(forGlyphRange: glyphs, at: textRect.origin)
                    layout.drawGlyphs(forGlyphRange: glyphs, at: textRect.origin)
                }
            }
        }
        return data
    }

    static func tracker(store: Store) -> Data {
        let scale: CGFloat = 0.75
        let view = TrackerPage(store: store, printing: true)
            .padding(margin / scale)
            .frame(width: pageSize.width / scale, height: pageSize.height / scale)
            .background(Color.white)
            .environment(\.colorScheme, .light)
        let renderer = ImageRenderer(content: view)
        let data = NSMutableData()
        light.performAsCurrent {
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

    /// Writes the PDF to a temporary file for the share sheet.
    static func file(_ data: Data, name: String) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    private static func drawFrame(_ frame: CGRect, left: String, middle: String, right: String) {
        Theme.rule.setStroke()
        let path = UIBezierPath(rect: frame)
        let headerBottom = frame.minY + headerHeight
        path.move(to: CGPoint(x: frame.minX, y: headerBottom))
        path.addLine(to: CGPoint(x: frame.maxX, y: headerBottom))
        let splits = [frame.minX + frame.width * 0.37, frame.minX + frame.width * 0.72]
        for x in splits {
            path.move(to: CGPoint(x: x, y: frame.minY))
            path.addLine(to: CGPoint(x: x, y: headerBottom))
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

    private static func drawDots(in rect: CGRect) {
        Theme.dot.setFill()
        var y = rect.minY
        while y <= rect.maxY {
            var x = rect.minX
            while x <= rect.maxX {
                UIBezierPath(ovalIn: CGRect(x: x - 0.6, y: y - 0.6, width: 1.2, height: 1.2)).fill()
                x += lineHeight
            }
            y += lineHeight
        }
    }
}
