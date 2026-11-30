import SwiftUI

/// Paced breathing: 4 seconds in, 6 seconds out (about six breaths per minute).
/// Respects Reduce Motion by replacing the expanding circle with a static one.
struct BreathingPacer: View {
    var inhale: Double = 4
    var exhale: Double = 6
    var size: CGFloat = 220
    var isRunning = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now
    @State private var pausedPhase: Phase = .inhale

    enum Phase: String {
        case inhale = "Breathe in"
        case exhale = "Breathe out"
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !isRunning)) { context in
            let cycle = inhale + exhale
            let t = context.date.timeIntervalSince(start).truncatingRemainder(dividingBy: cycle)
            let phase: Phase = t < inhale ? .inhale : .exhale
            let fraction = phase == .inhale ? t / inhale : (t - inhale) / exhale
            let eased = 0.5 - 0.5 * cos(.pi * fraction)
            let scale = phase == .inhale ? 0.55 + 0.45 * eased : 1.0 - 0.45 * eased
            let secondsLeft = Int((phase == .inhale ? inhale - t : cycle - t).rounded(.up))

            ZStack {
                Circle()
                    .fill(Theme.accent.opacity(0.08))
                    .frame(width: size, height: size)
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Theme.accent.opacity(0.55), Theme.lavender.opacity(0.25)],
                            center: .center,
                            startRadius: 4,
                            endRadius: size / 2
                        )
                    )
                    .frame(width: size, height: size)
                    .scaleEffect(reduceMotion ? 0.8 : scale)
                    .opacity(reduceMotion ? (phase == .inhale ? 0.9 : 0.55) : 1)
                VStack(spacing: 4) {
                    Text(phase.rawValue)
                        .font(.title3.weight(.semibold))
                    if isRunning {
                        Text("\(secondsLeft)")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.5), trigger: phase)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Breathing guide")
            .accessibilityValue("\(phase.rawValue), \(secondsLeft) seconds")
        }
        .onChange(of: isRunning) { _, running in
            if running { start = .now }
        }
    }
}

/// A short, standalone breathing session.
struct BreathingSessionView: View {
    var minutes: Double = 2
    var onFinish: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var startedAt = Date.now

    var body: some View {
        NavigationStack {
            VStack(spacing: 28) {
                Text("Let the exhale be longer than the inhale. If your mind wanders, gently come back to the count.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                Spacer()
                BreathingPacer()
                Spacer()
                TimelineView(.periodic(from: startedAt, by: 1)) { context in
                    let remaining = max(0, minutes * 60 - context.date.timeIntervalSince(startedAt))
                    Text(remaining > 0 ? Duration.seconds(remaining).formatted(.time(pattern: .minuteSecond)) : "Nicely done")
                        .font(.title3.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText())
                }
                Button("Done") {
                    onFinish?()
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding(24)
            .screenBackground()
            .navigationTitle("Slow breathing")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    BreathingSessionView()
        .previewEnvironment()
}
