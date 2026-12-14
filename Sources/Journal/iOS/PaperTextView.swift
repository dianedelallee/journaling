import SwiftUI
import UIKit

/// Dot grid behind the text. It is a subview of the text view, so it scrolls with the lines.
final class DotsView: UIView {
    var top: CGFloat = 0 { didSet { setNeedsDisplay() } }
    var left: CGFloat = 0 { didSet { setNeedsDisplay() } }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = false
        isUserInteractionEnabled = false
        contentMode = .redraw
    }

    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ rect: CGRect) {
        Theme.dot.setFill()
        let step = Theme.lineHeight
        let radius: CGFloat = 0.9
        let firstRow = max(0, Int(((rect.minY - top) / step).rounded(.down)))
        let lastRow = Int(((rect.maxY - top) / step).rounded(.up))
        let columns = Int((bounds.width - left * 2) / step)
        guard lastRow >= firstRow, columns > 0 else { return }
        for row in firstRow...lastRow {
            let y = top + CGFloat(row) * step
            for col in 0...columns {
                let x = left + CGFloat(col) * step
                UIBezierPath(ovalIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)).fill()
            }
        }
    }
}

/// Text view limited to bold, italic, underline and strikethrough, stored through Theme so Markdown round-trips.
final class DottedTextView: UITextView {
    private let dots = DotsView()
    private let placeholderLabel = UILabel()
    var onChange: ((NSAttributedString) -> Void)?

    var placeholder: String? {
        didSet {
            var attrs = Theme.attributes()
            attrs[.foregroundColor] = Theme.ink.withAlphaComponent(0.4)
            placeholderLabel.attributedText = placeholder.map { NSAttributedString(string: $0, attributes: attrs) }
            updatePlaceholder()
        }
    }

    init() {
        super.init(frame: .zero, textContainer: nil)
        backgroundColor = .clear
        textContainerInset = UIEdgeInsets(top: 0, left: 10, bottom: 40, right: 10)
        textContainer.lineFragmentPadding = 0
        alwaysBounceVertical = true
        keyboardDismissMode = .interactive
        autocorrectionType = .default
        smartQuotesType = .no
        smartDashesType = .no
        allowsEditingTextAttributes = true
        tintColor = Theme.ink
        typingAttributes = Theme.attributes()
        insertSubview(dots, at: 0)
        placeholderLabel.numberOfLines = 0
        addSubview(placeholderLabel)
        inputAccessoryView = makeFormatBar()
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        // Cover the content plus one screen, so the grid never ends while scrolling.
        let height = max(contentSize.height, bounds.height) + bounds.height
        if dots.frame.size != CGSize(width: bounds.width, height: height) {
            dots.frame = CGRect(x: 0, y: 0, width: bounds.width, height: height)
        }
        dots.top = textContainerInset.top
        dots.left = textContainerInset.left
        let width = bounds.width - textContainerInset.left - textContainerInset.right
        let size = placeholderLabel.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        placeholderLabel.frame = CGRect(x: textContainerInset.left, y: textContainerInset.top, width: width, height: size.height)
    }

    /// After a text size change: dots at the new spacing, question at the new size.
    func restyle() {
        dots.setNeedsDisplay()
        let current = placeholder
        placeholder = current
    }

    func updatePlaceholder() {
        placeholderLabel.isHidden = placeholder == nil || !text.isEmpty
    }

    // Plain-text paste keeps the page free of foreign styles.
    override func paste(_ sender: Any?) {
        guard let string = UIPasteboard.general.string else { return }
        let style = TextStyle(attributes: typingAttributes)
        textStorage.replaceCharacters(in: selectedRange, with: NSAttributedString(string: string, attributes: Theme.attributes(style)))
        selectedRange = NSRange(location: selectedRange.location + (string as NSString).length, length: 0)
        delegate?.textViewDidChange?(self)
    }

    // The edit menu's B / I / U go through the journal styles, not raw font traits.
    override func toggleBoldface(_ sender: Any?) { toggle(.bold) }
    override func toggleItalics(_ sender: Any?) { toggle(.italic) }
    override func toggleUnderline(_ sender: Any?) { toggle(.underline) }
    @objc func toggleStrikethrough(_ sender: Any?) { toggle(.strikethrough) }

    /// Styles shared by the whole range.
    private func selectionStyle(_ range: NSRange) -> TextStyle {
        var shared: TextStyle = [.bold, .italic, .underline, .strikethrough]
        textStorage.enumerateAttributes(in: range) { attrs, _, _ in
            shared.formIntersection(TextStyle(attributes: attrs))
        }
        return shared
    }

    func toggle(_ style: TextStyle) {
        let range = selectedRange
        guard range.length > 0 else {
            typingAttributes = Theme.attributes(TextStyle(attributes: typingAttributes).symmetricDifference(style))
            return
        }
        let turnOn = !selectionStyle(range).contains(style)
        textStorage.beginEditing()
        textStorage.enumerateAttributes(in: range) { attrs, sub, _ in
            var current = TextStyle(attributes: attrs)
            if turnOn { current.insert(style) } else { current.remove(style) }
            textStorage.setAttributes(Theme.attributes(current), range: sub)
        }
        textStorage.endEditing()
        selectedRange = range
        delegate?.textViewDidChange?(self)
    }

    /// B, I, U, S above the keyboard.
    private func makeFormatBar() -> UIView {
        let bar = UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
        func item(_ title: String, _ attrs: [NSAttributedString.Key: Any], _ style: TextStyle, _ label: L10n.Key) -> UIBarButtonItem {
            let button = UIButton(type: .system)
            var all = attrs
            all[.foregroundColor] = Theme.ink
            button.setAttributedTitle(NSAttributedString(string: title, attributes: all), for: .normal)
            button.frame = CGRect(x: 0, y: 0, width: 44, height: 36)
            button.accessibilityLabel = L10n.t(label)
            button.addAction(UIAction { [weak self] _ in self?.toggle(style) }, for: .touchUpInside)
            return UIBarButtonItem(customView: button)
        }
        let done = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in self?.resignFirstResponder() })
        done.tintColor = Theme.ink
        bar.items = [
            item("B", [.font: Theme.sans(17, bold: true)], .bold, .bold),
            item("I", [.font: Theme.sans(17, italic: true)], .italic, .italic),
            item("U", [.font: Theme.sans(17), .underlineStyle: NSUnderlineStyle.single.rawValue], .underline, .underline),
            item("S", [.font: Theme.sans(17), .strikethroughStyle: NSUnderlineStyle.single.rawValue], .strikethrough, .strikethrough),
            UIBarButtonItem(systemItem: .flexibleSpace),
            done,
        ]
        return bar
    }
}

struct PaperTextView: UIViewRepresentable {
    @ObservedObject var store: Store
    var placeholder: String? = nil

    func makeCoordinator() -> Coordinator { Coordinator(store: store) }

    func makeUIView(context: Context) -> DottedTextView {
        let textView = DottedTextView()
        textView.delegate = context.coordinator
        context.coordinator.textView = textView
        context.coordinator.reload()
        if ProcessInfo.processInfo.environment["JOURNAL_SCREEN"] == "edit" {  // screenshots of the keyboard bar
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { textView.becomeFirstResponder() }
        }
        return textView
    }

    func updateUIView(_ textView: DottedTextView, context: Context) {
        if context.coordinator.revision != store.revision { context.coordinator.reload() }
        textView.placeholder = placeholder
    }

    @MainActor
    final class Coordinator: NSObject, UITextViewDelegate {
        let store: Store
        weak var textView: DottedTextView?
        var revision = -1

        init(store: Store) { self.store = store }

        func reload() {
            guard let tv = textView else { return }
            revision = store.revision
            tv.attributedText = store.body
            tv.typingAttributes = Theme.attributes()
            tv.restyle()
            tv.setNeedsLayout()
        }

        func textViewDidChange(_ textView: UITextView) {
            store.bodyChanged(NSAttributedString(attributedString: textView.attributedText))
            (textView as? DottedTextView)?.updatePlaceholder()
        }

        // New text keeps the journal style even after the system tries to carry over foreign attributes.
        func textViewDidChangeSelection(_ textView: UITextView) {
            if textView.selectedRange.length == 0 {
                textView.typingAttributes = Theme.attributes(TextStyle(attributes: textView.typingAttributes))
            }
        }
    }
}
