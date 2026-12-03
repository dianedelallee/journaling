// Frames raw app screenshots for the App Store: paper background, headline, subline.
// Usage: swift scripts/compose-screenshots.swift <raw dir> <out dir> <captions.tsv>
// captions.tsv: one line per screenshot: file<TAB>headline<TAB>subline
import AppKit

let args = CommandLine.arguments
let rawDir = URL(fileURLWithPath: args[1]), outDir = URL(fileURLWithPath: args[2])
let lines = try String(contentsOfFile: args[3], encoding: .utf8).split(separator: "\n")
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

func color(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}
let W: CGFloat = 2880, H: CGFloat = 1800
let paper = color(0xEDE6D3), ink = color(0x34302B)

for line in lines {
    let parts = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
    guard parts.count == 3, let shot = NSImage(contentsOf: rawDir.appendingPathComponent(parts[0])) else { continue }
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: W, height: H)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    paper.setFill(); NSRect(x: 0, y: 0, width: W, height: H).fill()
    color(0xC2B8A3).setFill()
    var y: CGFloat = 30
    while y < H { var x: CGFloat = 30; while x < W { NSBezierPath(ovalIn: NSRect(x: x - 2.5, y: y - 2.5, width: 5, height: 5)).fill(); x += 60 }; y += 60 }

    let center = NSMutableParagraphStyle(); center.alignment = .center
    let headline = NSAttributedString(string: parts[1], attributes: [
        .font: NSFont(name: "HelveticaNeue-Medium", size: 92)!, .foregroundColor: ink, .paragraphStyle: center])
    let subline = NSAttributedString(string: parts[2], attributes: [
        .font: NSFont(name: "HelveticaNeue", size: 46)!, .foregroundColor: ink.withAlphaComponent(0.7), .paragraphStyle: center])
    headline.draw(in: NSRect(x: 120, y: H - 250, width: W - 240, height: 130))
    subline.draw(in: NSRect(x: 120, y: H - 340, width: W - 240, height: 70))

    // App window, bleeding off the bottom edge.
    let shotW: CGFloat = 2360, shotH = shotW * shot.size.height / shot.size.width
    let frame = NSRect(x: (W - shotW) / 2, y: H - 420 - shotH, width: shotW, height: shotH)
    let clip = NSBezierPath(roundedRect: frame, xRadius: 22, yRadius: 22)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow(); shadow.shadowColor = NSColor.black.withAlphaComponent(0.22)
    shadow.shadowBlurRadius = 50; shadow.shadowOffset = NSSize(width: 0, height: -16); shadow.set()
    paper.setFill(); clip.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGraphicsContext.saveGraphicsState()
    clip.addClip()
    shot.draw(in: frame)
    NSGraphicsContext.restoreGraphicsState()
    color(0x000000, 0.12).setStroke(); clip.lineWidth = 2; clip.stroke()

    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: outDir.appendingPathComponent(parts[0]))
    print(parts[0])
}
