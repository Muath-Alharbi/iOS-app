import SwiftData
import SwiftUI

enum AppTab: Hashable {
    case home
    case urges
    case insights
    case night
    case settings
}

/// App-wide navigation state, e.g. jumping from Home to an urge session.
@MainActor
@Observable
final class AppRouter {
    var selectedTab: AppTab = .home
    var isUrgeSessionPresented = false

    func startUrgeSession() {
        selectedTab = .urges
        isUrgeSessionPresented = true
    }
}

struct RootView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(AppLockManager.self) private var lockManager
    @Environment(\.scenePhase) private var scenePhase
    @State private var router = AppRouter()

    var body: some View {
        ZStack {
            if settings.hasCompletedOnboarding {
                MainTabView()
                    .environment(router)
                    .transition(.opacity)
            } else {
                OnboardingView()
                    .transition(.opacity)
            }

            // Hides content in the app switcher and while inactive.
            if scenePhase != .active, !lockManager.isLocked {
                PrivacyCoverView()
                    .transition(.opacity)
                    .zIndex(1)
            }

            if lockManager.isLocked {
                LockScreenView()
                    .transition(.opacity)
                    .zIndex(2)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: settings.hasCompletedOnboarding)
        .onChange(of: scenePhase, initial: true) { _, phase in
            lockManager.handle(scenePhase: phase)
        }
    }
}

struct MainTabView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.selectedTab) {
            Tab("Home", systemImage: "house", value: AppTab.home) {
                HomeView()
            }
            Tab("Urges", systemImage: "water.waves", value: AppTab.urges) {
                UrgeHubView()
            }
            Tab("Insights", systemImage: "chart.xyaxis.line", value: AppTab.insights) {
                InsightsView()
            }
            Tab("Night", systemImage: "moon.stars", value: AppTab.night) {
                NightRoutineView()
            }
            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) {
                SettingsView()
            }
        }
    }
}

/// Neutral cover used for the app switcher snapshot and while the app is inactive.
struct PrivacyCoverView: View {
    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            Rectangle().fill(.ultraThinMaterial).ignoresSafeArea()
            Image(systemName: "leaf.circle")
                .font(.system(size: 56, weight: .light))
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
        }
    }
}

struct LockScreenView: View {
    @Environment(AppLockManager.self) private var lockManager
    private let availability = BiometricAuthenticator.availability()

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 24) {
                Spacer()
                Image(systemName: "leaf.circle")
                    .font(.system(size: 64, weight: .light))
                    .foregroundStyle(Theme.accentGradient)
                    .accessibilityHidden(true)
                VStack(spacing: 8) {
                    Text("Steady is locked")
                        .font(.title2.weight(.semibold))
                    Text("Your entries stay private on this device.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let message = lockManager.errorMessage {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(Theme.amber)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                Spacer()
                Button {
                    Task { await lockManager.unlock() }
                } label: {
                    Label("Unlock with \(availability.methodName)", systemImage: availability.symbol)
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(lockManager.isAuthenticating)
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
        }
        .accessibilityElement(children: .contain)
    }
}
