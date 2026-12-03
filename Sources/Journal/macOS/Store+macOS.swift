import AppKit

/// The parts of the store that show Mac dialogs or talk to Finder.
extension Store {
    /// The real home folder; inside the sandbox `homeDirectoryForCurrentUser` is the app container.
    private static var realHome: URL {
        if let pw = getpwuid(getuid()), let dir = pw.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: dir), isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }

    /// Asks for the notes folder, then loads it.
    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = L10n.t(.chooseFolder)
        panel.message = L10n.t(.welcomeBody)
        let suggested = Store.realHome.appendingPathComponent("journaling", isDirectory: true)
        panel.directoryURL = FileManager.default.fileExists(atPath: suggested.path) ? suggested : Store.realHome
        guard panel.runModal() == .OK, let url = panel.url else { return }
        useFolder(url)
    }

    func showFolderInFinder() {
        guard let folder else { return }
        NSWorkspace.shared.activateFileViewerSelecting([folder])
    }

    func exportPDF() {
        guard canExportPDF else { return }
        switch selection {
        case .page:
            save()
            let key = Store.keyFormatter.string(from: day)
            let name = tag1.isEmpty ? key : "\(key) \(tag1)"
            PDFExport.save(PDFExport.note(tag1: tag1, tag2: tag2, date: displayDate, body: body), suggestedName: name + ".pdf")
        case .tracker:
            PDFExport.save(PDFExport.tracker(store: self), suggestedName: "\(L10n.t(.tracker)) \(trackerYear).pdf")
        case .tag:
            break
        }
    }

    /// Applies the Day / Night / System choice to every window, AppKit views included.
    func applyAppearance() {
        switch appearance {
        case .system: NSApp.appearance = nil
        case .light: NSApp.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }
}
