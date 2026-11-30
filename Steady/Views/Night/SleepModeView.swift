import SwiftUI

/// Calm, very dim bedtime screen. Tap to reveal controls; they fade away again on their own.
struct SleepModeView: View {
    /// Called when the person wants help with an urge from bed.
    var onNeedHelp: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showControls = true
    @State private var breathing = false
    @State private var hideTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Theme.nightGradient.opacity(0.35).ignoresSafeArea()

            VStack(spacing: 28) {
                Spacer()
                TimelineView(.everyMinute) { context in
                    Text(context.date.formatted(date: .omitted, time: .shortened))
                        .font(.system(size: 64, weight: .ultraLight, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
                        .monospacedDigit()
                }
                Text(breathing ? "Follow the circle. Let your body get heavy." : "Phone down. Lights low. You did enough today.")
                    .font(.headline.weight(.regular))
                    .foregroundStyle(.white.opacity(0.45))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)

                if breathing {
                    BreathingPacer(size: 200)
                        .opacity(0.6)
                        .transition(.opacity)
                }
                Spacer()

                if showControls {
                    VStack(spacing: 12) {
                        Button(breathing ? "Stop breathing guide" : "Slow breathing") {
                            withAnimation(.easeInOut(duration: 0.6)) { breathing.toggle() }
                            scheduleHide()
                        }
                        .buttonStyle(SecondaryButtonStyle())

                        Button("I'm feeling an urge") {
                            dismiss()
                            onNeedHelp()
                        }
                        .buttonStyle(SecondaryButtonStyle())

                        Button("Close") { dismiss() }
                            .foregroundStyle(.white.opacity(0.6))
                            .padding(.top, 4)
                    }
                    .padding(.horizontal, 32)
                    .transition(.opacity)
                } else {
                    Text("Tap for options")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.25))
                        .transition(.opacity)
                }
            }
            .padding(.bottom, 24)
        }
        .environment(\.colorScheme, .dark)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.4)) { showControls = true }
            scheduleHide()
        }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onAppear(perform: scheduleHide)
        .onDisappear { hideTask?.cancel() }
    }

    private func scheduleHide() {
        hideTask?.cancel()
        hideTask = Task {
            try? await Task.sleep(for: .seconds(8))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 1.2)) { showControls = false }
        }
    }
}

#Preview {
    SleepModeView(onNeedHelp: {})
}
