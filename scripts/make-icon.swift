// Draws the app icon (a Midori-style dot-grid page) and writes the macOS icon sizes.
// Usage: swift scripts/make-icon.swift <output-dir>
import AppKit

let out = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let size: CGFloat = 1024

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// Page body on the standard macOS icon grid (824pt square, ~22% corner radius).
let body = NSRect(x: 100, y: 100, width: 824, height: 824)
let shape = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
shadow.shadowBlurRadius = 24
shadow.shadowOffset = NSSize(width: 0, height: -10)
shadow.set()
color(0xF6F1E4).setFill()
shape.fill()
NSGraphicsContext.restoreGraphicsState()

shape.addClip()

// Frame and three-box header.
let frame = body.insetBy(dx: 120, dy: 120)
let ruleColor = color(0x8F8572)
ruleColor.setStroke()
let border = NSBezierPath(rect: frame)
border.lineWidth = 7
border.stroke()
let headerHeight: CGFloat = 92
let headerY = frame.maxY - headerHeight
let header = NSBezierPath()
header.lineWidth = 7
header.move(to: NSPoint(x: frame.minX, y: headerY)); header.line(to: NSPoint(x: frame.maxX, y: headerY))
for fraction in [0.37, 0.72] {
    let x = frame.minX + frame.width * fraction
    header.move(to: NSPoint(x: x, y: headerY)); header.line(to: NSPoint(x: x, y: frame.maxY))
}
header.stroke()

// Dot grid below the header.
color(0xB3A994).setFill()
let step: CGFloat = 58
var y = headerY - step * 0.8
while y > frame.minY + 20 {
    var x = frame.minX + step * 0.6
    while x < frame.maxX - 10 {
        NSBezierPath(ovalIn: NSRect(x: x - 6, y: y - 6, width: 12, height: 12)).fill()
        x += step
    }
    y -= step
}

// Red ribbon bookmark.
let ribbonX: CGFloat = 712, ribbonWidth: CGFloat = 46, ribbonBottom: CGFloat = 330
let ribbon = NSBezierPath()
ribbon.move(to: NSPoint(x: ribbonX, y: body.maxY))
ribbon.line(to: NSPoint(x: ribbonX + ribbonWidth, y: body.maxY))
ribbon.line(to: NSPoint(x: ribbonX + ribbonWidth, y: ribbonBottom))
ribbon.line(to: NSPoint(x: ribbonX + ribbonWidth / 2, y: ribbonBottom + 26))
ribbon.line(to: NSPoint(x: ribbonX, y: ribbonBottom))
ribbon.close()
color(0x9E2B25).setFill()
ribbon.fill()

NSGraphicsContext.restoreGraphicsState()

try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
let master = out.appendingPathComponent("icon-1024.png")
try rep.representation(using: .png, properties: [:])!.write(to: master)
print(master.path)
