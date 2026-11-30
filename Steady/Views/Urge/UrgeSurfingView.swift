import SwiftUI

/// The guided 10-minute urge-surfing exercise.
struct UrgeSurfingView: View {
    @Bindable var viewModel: UrgeSessionViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 24) {
            timerRing

            VStack(alignment: .leading, spacing: 10) {
                Text(viewModel.currentPhase.title.uppercased())
                    .font(.caption.weight(.semibold))
                    .tracking(1.4)
                    .foregroundStyle(Theme.accent)
                Text(viewModel.currentPhase.guidance)
                    .font(.title3)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
                    .id(viewModel.currentPhaseIndex)
                    .transition(.opacity)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card(padding: 20)
            .animation(.easeInOut(duration: 0.6), value: viewModel.currentPhaseIndex)
            .accessibilityElement(children: .combine)

            if viewModel.currentPhase.asksForRating || viewModel.surfingFinished {
                VStack(alignment: .leading, spacing: 10) {
                    Text(viewModel.surfingFinished ? "How strong is it now?" : "Quick check-in")
                        .font(.subheadline.weight(.semibold))
                    IntensityPicker(
                        value: Binding(
                            get: { viewModel.midIntensity ?? viewModel.intensity },
                            set: {
                                viewModel.midIntensity = $0
                                viewModel.endIntensity = $0
                            }
                        ),
                        showsDescription: false
                    )
                    Text("You started at \(viewModel.intensity).")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .card()
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            controls
        }
        .animation(.smooth, value: viewModel.currentPhase.asksForRating)
        .animation(.smooth, value: viewModel.surfingFinished)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: viewModel.currentPhaseIndex)
        .sensoryFeedback(.success, trigger: viewModel.surfingFinished) { _, finished in finished }
    }

    private var timerRing: some View {
        ZStack {
            ProgressRing(progress: viewModel.surfProgress, lineWidth: 8)
            BreathingPacer(size: 170, isRunning: !viewModel.isPaused && !viewModel.surfingFinished)
            VStack {
                Spacer()
                Text(viewModel.surfingFinished
                     ? "Complete"
                     : Duration.seconds(viewModel.surfRemaining).formatted(.time(pattern: .minuteSecond)))
                    .font(.footnote.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Theme.surface, in: Capsule())
                    .offset(y: 14)
            }
        }
        .frame(width: 230, height: 230)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Urge surfing timer")
        .accessibilityValue(viewModel.surfingFinished ? "Complete" : "\(Int(viewModel.surfRemaining / 60)) minutes \(Int(viewModel.surfRemaining) % 60) seconds remaining")
    }

    private var controls: some View {
        VStack(spacing: 12) {
            if viewModel.surfingFinished {
                Button("Choose my next step") { viewModel.finishSurfing() }
                    .buttonStyle(PrimaryButtonStyle())
            } else {
                HStack(spacing: 12) {
                    Button {
                        viewModel.togglePause()
                    } label: {
                        Label(viewModel.isPaused ? "Resume" : "Pause", systemImage: viewModel.isPaused ? "play.fill" : "pause.fill")
                    }
                    .buttonStyle(SecondaryButtonStyle())

                    Button("I'm ready to move on") { viewModel.finishSurfing() }
                        .buttonStyle(PrimaryButtonStyle())
                }
                Text("You can stop anytime. Even a few minutes of observing counts.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }
}
