import SwiftData
import SwiftUI

/// Environment for SwiftUI previews: in-memory store, sample data (Debug only), dark mode.
/// Available in all configurations because `#Preview` bodies are type-checked in Release too.
private struct PreviewEnvironmentModifier: ViewModifier {
    @State private var settings: AppSettings
    @State private var lockManager: AppLockManager
    @State private var router = AppRouter()
    private let container: ModelContainer?

    init() {
        let settings = AppSettings(defaults: UserDefaults(suiteName: "steady.previews") ?? .standard)
        settings.hasCompletedOnboarding = true
        let container = try? PersistenceController.makeInMemoryContainer()
        #if DEBUG
        if let container {
            SampleData.populate(container.mainContext, settings: settings)
        }
        #endif
        _settings = State(initialValue: settings)
        _lockManager = State(initialValue: AppLockManager(settings: settings))
        self.container = container
    }

    func body(content: Content) -> some View {
        if let container {
            content
                .modelContainer(container)
                .environment(settings)
                .environment(lockManager)
                .environment(router)
                .tint(Theme.accent)
                .preferredColorScheme(.dark)
        } else {
            Text("Preview store unavailable")
        }
    }
}

extension View {
    func previewEnvironment() -> some View {
        modifier(PreviewEnvironmentModifier())
    }
}
