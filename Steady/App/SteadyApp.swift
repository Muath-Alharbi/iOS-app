import SwiftData
import SwiftUI

@main
struct SteadyApp: App {
    @State private var settings: AppSettings
    @State private var lockManager: AppLockManager
    @State private var bootstrap: AppBootstrap

    init() {
        let settings = AppSettings()
        _settings = State(initialValue: settings)
        _lockManager = State(initialValue: AppLockManager(settings: settings))
        _bootstrap = State(initialValue: AppBootstrap(excludeFromBackup: settings.excludeFromBackup))
        NotificationScheduler.registerCategories()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                switch bootstrap.state {
                case .ready(let container):
                    RootView()
                        .modelContainer(container)
                case .failed(let message):
                    StartupErrorView(
                        message: message,
                        retry: { bootstrap.retry(excludeFromBackup: settings.excludeFromBackup) },
                        reset: { bootstrap.resetStore(excludeFromBackup: settings.excludeFromBackup) }
                    )
                }
            }
            .environment(settings)
            .environment(lockManager)
            .tint(Theme.accent)
            .preferredColorScheme(settings.appearance.colorScheme)
        }
    }
}

/// Shown only if the local database can't be opened. Never crashes the app.
struct StartupErrorView: View {
    let message: String
    let retry: () -> Void
    let reset: () -> Void
    @State private var confirmReset = false

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            IconBadge(symbol: "externaldrive.badge.exclamationmark", tint: Theme.amber, size: 72)
            Text("Your data couldn't be opened")
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
            Text(message)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
            Button("Try again", action: retry)
                .buttonStyle(PrimaryButtonStyle())
            Button("Reset local data…", role: .destructive) { confirmReset = true }
                .buttonStyle(SecondaryButtonStyle())
        }
        .padding(24)
        .screenBackground()
        .confirmationDialog("Reset local data?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Erase and start fresh", role: .destructive, action: reset)
        } message: {
            Text("This permanently removes the unreadable local store. This can't be undone.")
        }
    }
}
