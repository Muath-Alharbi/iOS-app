import SwiftUI

/// First-run flow: philosophy, privacy promise, personal goal, and evening setup.
struct OnboardingView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(AppLockManager.self) private var lockManager

    @State private var page = 0
    @State private var goal = GoalConfiguration.default
    @State private var bedtime = ClockTime.date(fromMinutes: 23 * 60, on: .now)
    @State private var wantsLock = false
    @State private var isFinishing = false

    private let pageCount = 4

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                ForEach(0..<pageCount, id: \.self) { index in
                    Capsule()
                        .fill(index <= page ? Theme.accent : Theme.surfaceRaised)
                        .frame(height: 4)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .accessibilityElement()
            .accessibilityLabel("Step \(page + 1) of \(pageCount)")

            ScrollView {
                Group {
                    switch page {
                    case 0: welcome
                    case 1: approach
                    case 2: goals
                    default: evenings
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .leading)
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                        removal: .move(edge: .leading).combined(with: .opacity)))
                .id(page)
            }
            .scrollBounceBehavior(.basedOnSize)

            HStack(spacing: 12) {
                if page > 0 {
                    Button("Back") { withAnimation(.smooth) { page -= 1 } }
                        .buttonStyle(SecondaryButtonStyle())
                        .frame(maxWidth: 120)
                }
                Button(page == pageCount - 1 ? "Begin" : "Continue") {
                    if page == pageCount - 1 {
                        Task { await finish() }
                    } else {
                        withAnimation(.smooth) { page += 1 }
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(isFinishing)
            }
            .padding(24)
        }
        .screenBackground()
    }

    // MARK: Pages

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 20) {
            Image(systemName: "leaf.circle")
                .font(.system(size: 64, weight: .light))
                .foregroundStyle(Theme.accentGradient)
                .padding(.top, 24)
                .accessibilityHidden(true)
            Text("Welcome to Steady")
                .font(.largeTitle.weight(.semibold))
            Text("A private space to understand your urges, build the routines you want, and keep going after hard days.")
                .font(.title3)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 16) {
                bullet("lock.shield", "Private by design", "Everything stays on this device. No account, no cloud, no tracking, no ads.")
                bullet("heart", "No shame, no judgment", "Setbacks are information, not failures. Your history is never wiped.")
                bullet("books.vertical", "Evidence-informed", "Built on CBT, ACT, urge surfing, habit research, and relapse prevention.")
            }
            .padding(.top, 8)
        }
    }

    private var approach: some View {
        VStack(alignment: .leading, spacing: 18) {
            IconBadge(symbol: "hand.raised", tint: Theme.lavender, size: 56)
                .padding(.top, 24)
            Text("Before we begin")
                .font(.largeTitle.weight(.semibold))
            Text("Masturbation is a normal part of human sexuality and isn't harmful in itself. Wanting to change how it, or pornography, fits into your life is a valid personal goal, and you get to define it.")
            Text("Steady is a self-management tool, not a medical treatment. It doesn't diagnose anything and won't promise effects like hormone changes or a \"brain reset\". It helps you notice patterns and practice skills that research supports.")
                .foregroundStyle(.secondary)
            Label {
                Text("If this feels out of control, is causing real distress, or affects your relationships or work, talking to a licensed professional is a strong step. Learn more in the library.")
            } icon: {
                Image(systemName: "stethoscope")
                    .foregroundStyle(Theme.accent)
            }
            .font(.subheadline)
            .card()
        }
    }

    private var goals: some View {
        VStack(alignment: .leading, spacing: 18) {
            IconBadge(symbol: "scope", tint: Theme.accent, size: 56)
                .padding(.top, 24)
            Text("Your goal")
                .font(.largeTitle.weight(.semibold))
            Text("Choose what you'd like to work on. You can change this anytime in Settings.")
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 14) {
                Toggle("Avoid pornography", isOn: $goal.avoidPornography)
                Divider()
                Text("Masturbation")
                    .font(.subheadline.weight(.semibold))
                Picker("Masturbation goal", selection: $goal.masturbationGoal) {
                    ForEach(MasturbationGoal.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                Text(goal.masturbationGoal.explanation)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if goal.masturbationGoal == .reduce {
                    Stepper("At most \(goal.weeklyLimit)× per week", value: $goal.weeklyLimit, in: 0...14)
                }
            }
            .card()

            VStack(alignment: .leading, spacing: 10) {
                Text("A first milestone")
                    .font(.subheadline.weight(.semibold))
                Picker("Milestone", selection: $goal.targetDays) {
                    ForEach([7, 14, 30, 60, 90], id: \.self) { days in
                        Text("\(days) days").tag(days)
                    }
                }
                .pickerStyle(.segmented)
                Text("Streaks are only one way Steady shows progress. Urges navigated, routines kept, and aligned days all count too.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .card()
        }
    }

    private var evenings: some View {
        VStack(alignment: .leading, spacing: 18) {
            IconBadge(symbol: "moon.stars", tint: Theme.night, size: 56)
                .padding(.top, 24)
            Text("Evenings and privacy")
                .font(.largeTitle.weight(.semibold))
            Text("Many people find nights are the hardest time. A consistent wind-down routine can help.")
                .foregroundStyle(.secondary)

            DatePicker("Usual bedtime", selection: $bedtime, displayedComponents: .hourAndMinute)
                .card()

            let availability = BiometricAuthenticator.availability()
            VStack(alignment: .leading, spacing: 8) {
                Toggle(isOn: $wantsLock) {
                    Label("Lock with \(availability.methodName)", systemImage: availability.symbol)
                }
                .disabled(!availability.isAvailable)
                Text(availability.isAvailable
                     ? "Steady will ask for \(availability.methodName) when it opens."
                     : "Set a device passcode in iOS Settings to enable App Lock.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .card()
        }
    }

    private func bullet(_ symbol: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            IconBadge(symbol: symbol, tint: Theme.accent, size: 40)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Finish

    private func finish() async {
        isFinishing = true
        defer { isFinishing = false }
        settings.goal = goal
        settings.bedtimeMinutes = ClockTime.minutes(from: bedtime)
        settings.journeyStartDate = .now
        if wantsLock {
            _ = await lockManager.enableLock()
        }
        withAnimation(.smooth) {
            settings.hasCompletedOnboarding = true
        }
    }
}

#Preview {
    OnboardingView()
        .previewEnvironment()
}
