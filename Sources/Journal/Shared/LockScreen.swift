import SwiftUI

/// Shown instead of the journal while the app is locked; nothing of the notes is drawn behind it.
struct LockScreen: View {
    @ObservedObject var lock: AppLock

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "lock")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(ink.opacity(0.8))
            Text(L10n.t(.lockedTitle)).font(sans(18)).foregroundStyle(ink)
            Button(L10n.t(.unlock)) { lock.unlock() }
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
                .disabled(lock.authenticating)
        }
        .padding(.horizontal, 48)
        .padding(.vertical, 36)
        .background(paperColor)
        .overlay(Rectangle().stroke(rule, lineWidth: hairline))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DotGrid())
        .onAppear { lock.unlock() }
    }
}
