import UIKit

/// The parts of the store that are specific to iPhone and iPad.
extension Store {
    /// The open note or the tracker as a PDF file, ready for the share sheet.
    func exportPDFFile() -> URL? {
        guard canExportPDF else { return nil }
        switch selection {
        case .page:
            save()
            let key = Store.keyFormatter.string(from: day)
            let name = tag1.isEmpty ? key : "\(key) \(tag1)"
            return PDFExport.file(PDFExport.note(tag1: tag1, tag2: tag2, date: displayDate, body: body), name: name + ".pdf")
        case .tracker:
            return PDFExport.file(PDFExport.tracker(store: self), name: "\(L10n.t(.tracker)) \(trackerYear).pdf")
        case .tag:
            return nil
        }
    }

    /// Day / Night / System for every window, UIKit text views included.
    func applyAppearance() {
        let style: UIUserInterfaceStyle = switch appearance {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
        for scene in UIApplication.shared.connectedScenes {
            (scene as? UIWindowScene)?.windows.forEach { $0.overrideUserInterfaceStyle = style }
        }
    }
}
