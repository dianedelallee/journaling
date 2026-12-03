import SwiftUI

/// Language, appearance and notes folder.
struct SettingsView: View {
    @ObservedObject var store: Store

    var body: some View {
        Form {
            Picker(L10n.t(.language), selection: $store.language) {
                ForEach(Language.allCases) { Text($0.nativeName).tag($0) }
            }
            Picker(L10n.t(.appearance), selection: $store.appearance) {
                ForEach(Appearance.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            LabeledContent(L10n.t(.notesFolder)) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(store.folder.map { ($0.path as NSString).abbreviatingWithTildeInPath } ?? "—")
                        .lineLimit(1).truncationMode(.middle)
                    HStack {
                        Button(L10n.t(.change)) { store.chooseFolder() }
                        Button(L10n.t(.showInFinder)) { store.showFolderInFinder() }
                            .disabled(store.folder == nil)
                    }
                }
            }
        }
        .padding(24)
        .frame(width: 420)
    }
}
