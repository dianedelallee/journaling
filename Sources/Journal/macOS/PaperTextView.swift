import AppKit
import SwiftUI

/// Text view that draws a dot grid aligned with its lines and supports only bold and underline.
final class DottedTextView: NSTextView {
    /// Faint text shown while the page is empty (the question of the day).
    var placeholder: String? {
        didSet { if oldValue != placeholder { needsDisplay = true } }
    }

    override func didChangeText() {
        super.didChangeText()
        if placeholder != nil { needsDisplay = true }
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.dot.setFill()
        let step = Theme.lineHeight
        let origin = textContainerOrigin
        let radius: CGFloat = 0.9
        let firstRow = max(0, Int(((dirtyRect.minY - origin.y) / step).rounded(.down)))
        let lastRow = Int(((dirtyRect.maxY - origin.y) / step).rounded(.up))
        let columns = Int((bounds.width - origin.x * 2) / step)
        guard lastRow >= firstRow, columns > 0 else { super.draw(dirtyRect); return }
        for row in firstRow...lastRow {
            let y = origin.y + CGFloat(row) * step
            for col in 0...columns {
                let x = origin.x + CGFloat(col) * step
                NSBezierPath(ovalIn: NSRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)).fill()
            }
        }
        super.draw(dirtyRect)
        if string.isEmpty, let placeholder {
            var attrs = Theme.attributes()
            attrs[.foregroundColor] = Theme.ink.withAlphaComponent(0.4)
            let width = bounds.width - textContainerOrigin.x * 2
            (placeholder as NSString).draw(with: NSRect(x: textContainerOrigin.x, y: textContainerOrigin.y, width: width, height: 200),
                                           options: [.usesLineFragmentOrigin], attributes: attrs)
        }
    }

    // Sent through the responder chain by the Format menu.
    @objc func toggleJournalBold(_ sender: Any?) { toggle(.bold) }
    @objc func toggleJournalItalic(_ sender: Any?) { toggle(.italic) }
    @objc func toggleJournalUnderline(_ sender: Any?) { toggle(.underline) }
    @objc func toggleJournalStrikethrough(_ sender: Any?) { toggle(.strikethrough) }

    // Plain-text paste keeps the page free of foreign styles.
    override var readablePasteboardTypes: [NSPasteboard.PasteboardType] { [.string] }

    // MARK: Floating format bar

    private lazy var formatBar: FormatBar = {
        let bar = FormatBar()
        bar.onToggle = { [weak self] style in self?.toggle(style) }
        bar.isHidden = true
        addSubview(bar)
        return bar
    }()

    override func setSelectedRanges(_ ranges: [NSValue], affinity: NSSelectionAffinity, stillSelecting: Bool) {
        super.setSelectedRanges(ranges, affinity: affinity, stillSelecting: stillSelecting)
        // Wait for the mouse to be released before showing the bar.
        if stillSelecting { formatBar.isHidden = true } else { updateFormatBar() }
    }

    override func resignFirstResponder() -> Bool {
        formatBar.isHidden = true
        return super.resignFirstResponder()
    }

    private func updateFormatBar() {
        let range = selectedRange()
        guard range.length > 0, let layoutManager, let textContainer else {
            formatBar.isHidden = true
            return
        }
        let glyphs = layoutManager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
        var selection = layoutManager.boundingRect(forGlyphRange: glyphs, in: textContainer)
        selection.origin.x += textContainerOrigin.x
        selection.origin.y += textContainerOrigin.y

        let size = formatBar.fittingSize
        let x = min(max(selection.minX, 0), bounds.width - size.width)
        // Above the selection (the view is flipped), or below it when there is no room.
        var y = selection.minY - size.height - 6
        if y < visibleRect.minY { y = selection.maxY + 6 }
        formatBar.frame = NSRect(x: x, y: y, width: size.width, height: size.height)
        formatBar.update(active: selectionStyle(range))
        formatBar.isHidden = false
    }

    // MARK: Styling

    /// Styles shared by the whole range.
    private func selectionStyle(_ range: NSRange) -> TextStyle {
        var shared: TextStyle = [.bold, .italic, .underline, .strikethrough]
        textStorage?.enumerateAttributes(in: range) { attrs, _, _ in
            shared.formIntersection(TextStyle(attributes: attrs))
        }
        return shared
    }

    private func toggle(_ style: TextStyle) {
        let range = selectedRange()
        guard range.length > 0, let storage = textStorage else {
            typingAttributes = Theme.attributes(TextStyle(attributes: typingAttributes).symmetricDifference(style))
            return
        }
        // Turn on unless the whole selection already has it.
        let turnOn = !selectionStyle(range).contains(style)
        guard shouldChangeText(in: range, replacementString: nil) else { return }
        storage.beginEditing()
        storage.enumerateAttributes(in: range) { attrs, sub, _ in
            var current = TextStyle(attributes: attrs)
            if turnOn { current.insert(style) } else { current.remove(style) }
            storage.setAttributes(Theme.attributes(current), range: sub)
        }
        storage.endEditing()
        didChangeText()
        updateFormatBar()
    }
}

/// Small ink-coloured bar with B, I, U and S, shown above selected text.
final class FormatBar: NSView {
    var onToggle: (TextStyle) -> Void = { _ in }

    private var buttons: [(style: TextStyle, button: FormatButton, tip: () -> String)] = []
    private let buttonSize = NSSize(width: 30, height: 26)

    override init(frame: NSRect) {
        super.init(frame: frame)
        let items: [(TextStyle, String, [NSAttributedString.Key: Any], () -> String)] = [
            (.bold, "B", [.font: Theme.sans(13, bold: true)], { L10n.t(.bold) + " (⌘B)" }),
            (.italic, "I", [.font: Theme.sans(13, italic: true)], { L10n.t(.italic) + " (⌘I)" }),
            (.underline, "U", [.font: Theme.sans(13), .underlineStyle: NSUnderlineStyle.single.rawValue], { L10n.t(.underline) + " (⌘U)" }),
            (.strikethrough, "S", [.font: Theme.sans(13), .strikethroughStyle: NSUnderlineStyle.single.rawValue], { L10n.t(.strikethrough) + " (⇧⌘X)" }),
        ]
        for (i, item) in items.enumerated() {
            let button = FormatButton()
            button.label = NSAttributedString(string: item.1, attributes: item.2)
            button.action = { [weak self] in self?.onToggle(item.0) }
            button.frame = NSRect(x: 3 + CGFloat(i) * buttonSize.width, y: 3, width: buttonSize.width, height: buttonSize.height)
            addSubview(button)
            buttons.append((item.0, button, item.3))
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    override var fittingSize: NSSize {
        NSSize(width: buttonSize.width * CGFloat(buttons.count) + 6, height: buttonSize.height + 6)
    }
    override var isFlipped: Bool { true }

    func update(active: TextStyle) {
        for item in buttons {
            item.button.isOn = active.contains(item.style)
            item.button.toolTip = item.tip()  // refreshed so a language change applies
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.ink.setFill()
        NSBezierPath(roundedRect: bounds, xRadius: 6, yRadius: 6).fill()
    }

    // Keep the text cursor from showing over the bar.
    override func resetCursorRects() { addCursorRect(bounds, cursor: .arrow) }
}

final class FormatButton: NSView {
    var label = NSAttributedString() { didSet { needsDisplay = true } }
    var isOn = false { didSet { needsDisplay = true } }
    var action: () -> Void = {}

    override func draw(_ dirtyRect: NSRect) {
        if isOn {
            Theme.paper.withAlphaComponent(0.22).setFill()
            NSBezierPath(roundedRect: bounds.insetBy(dx: 2, dy: 2), xRadius: 4, yRadius: 4).fill()
        }
        let text = NSMutableAttributedString(attributedString: label)
        text.addAttribute(.foregroundColor, value: Theme.paper, range: NSRange(location: 0, length: text.length))
        let size = text.size()
        text.draw(at: NSPoint(x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2))
    }

    // Act on click without moving focus away from the text.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { action() }
}

struct PaperTextView: NSViewRepresentable {
    @ObservedObject var store: Store
    var placeholder: String? = nil

    func makeCoordinator() -> Coordinator { Coordinator(store: store) }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay

        let textView = DottedTextView()
        textView.minSize = .zero
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.lineFragmentPadding = 0
        textView.textContainerInset = NSSize(width: 14, height: 0)
        textView.drawsBackground = false
        textView.isRichText = true
        textView.importsGraphics = false
        textView.allowsUndo = true
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.insertionPointColor = Theme.ink
        textView.typingAttributes = Theme.attributes()
        textView.delegate = context.coordinator

        scroll.documentView = textView
        context.coordinator.textView = textView
        context.coordinator.reload()
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.textView?.placeholder = placeholder
        if context.coordinator.revision != store.revision { context.coordinator.reload() }
        // Keep the dot grid covering the whole page even when the text is short.
        if let tv = context.coordinator.textView {
            tv.minSize = NSSize(width: 0, height: scroll.contentSize.height)
        }
    }

    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
        let store: Store
        weak var textView: DottedTextView?
        var revision = -1

        init(store: Store) { self.store = store }

        func reload() {
            guard let tv = textView else { return }
            revision = store.revision
            tv.textStorage?.setAttributedString(store.body)
            tv.typingAttributes = Theme.attributes()
            tv.needsDisplay = true
            tv.setSelectedRange(NSRange(location: tv.string.utf16.count, length: 0))
            tv.undoManager?.removeAllActions()
            DispatchQueue.main.async { tv.window?.makeFirstResponder(tv) }
        }

        func textDidChange(_ notification: Notification) {
            guard let tv = textView else { return }
            store.bodyChanged(tv.attributedString())
        }
    }
}
