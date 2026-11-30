import SwiftData
import SwiftUI

/// Full-screen guided flow for managing an urge.
struct UrgeSessionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(filter: #Predicate<IfThenPlan> { $0.isActive }, sort: \IfThenPlan.timesUsed, order: .reverse)
    private var plans: [IfThenPlan]

    @State private var viewModel = UrgeSessionViewModel()
    @State private var confirmClose = false
    @State private var showReflection = false
    @State private var error: AppError?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ProgressView(value: viewModel.progress)
                    .tint(Theme.accent)
                    .padding(.horizontal)
                    .animation(.smooth, value: viewModel.progress)
                    .accessibilityLabel("Progress")

                ScrollView {
                    content
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .id(viewModel.step)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)
            }
            .animation(.smooth(duration: 0.35), value: viewModel.step)
            .screenBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if viewModel.canGoBack {
                        Button {
                            viewModel.goBack()
                        } label: {
                            Label("Back", systemImage: "chevron.left")
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if viewModel.step == .summary || !viewModel.hasMeaningfulInput {
                            close()
                        } else {
                            confirmClose = true
                        }
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Close")
                }
            }
            .confirmationDialog("Leave this session?", isPresented: $confirmClose, titleVisibility: .visible) {
                Button("Save and close") { saveAndClose() }
                Button("Discard", role: .destructive) { close() }
                Button("Keep going", role: .cancel) {}
            } message: {
                Text("Saving keeps a record of this urge for your insights.")
            }
            .sheet(isPresented: $showReflection, onDismiss: close) {
                SetbackFlowView(prefilledTrigger: viewModel.trigger, eventDate: viewModel.startedAt)
            }
            .errorAlert($error)
        }
        .interactiveDismissDisabled()
        .onDisappear { viewModel.tearDown() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.step {
        case .intensity: intensityStep
        case .trigger: triggerStep
        case .choose: chooseStep
        case .surfing: UrgeSurfingView(viewModel: viewModel)
        case .breathing: breathingStep
        case .alternatives: alternativesStep
        case .outcome: outcomeStep
        case .summary: summaryStep
        }
    }

    // MARK: Steps

    private var intensityStep: some View {
        VStack(alignment: .leading, spacing: 28) {
            stepTitle("How strong is the urge right now?", detail: "There's no wrong answer. Just notice and rate it.")
            IntensityPicker(value: $viewModel.intensity)
                .padding(.vertical, 8)
            Button("Continue") { viewModel.go(to: .trigger) }
                .buttonStyle(PrimaryButtonStyle())
        }
    }

    private var triggerStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            stepTitle("What set it off?", detail: "Pick what fits best. Noticing triggers is how patterns become visible.")

            FlowLayout(spacing: 10) {
                ForEach(UrgeTrigger.allCases) { trigger in
                    SelectableChip(title: trigger.title, symbol: trigger.symbol, isSelected: viewModel.trigger == trigger) {
                        viewModel.selectTrigger(trigger)
                    }
                }
            }

            if viewModel.trigger == .other {
                TextField("Describe it briefly (optional)", text: $viewModel.triggerNote, axis: .vertical)
                    .textFieldStyle(.plain)
                    .padding(14)
                    .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Where are you? (optional)")
                    .font(.subheadline.weight(.semibold))
                FlowLayout(spacing: 8) {
                    ForEach(UrgeLocation.allCases) { location in
                        SelectableChip(title: location.title, symbol: location.symbol, isSelected: viewModel.location == location, tint: Theme.lavender) {
                            viewModel.location = viewModel.location == location ? nil : location
                        }
                    }
                }
            }

            Button("Continue") { viewModel.go(to: .choose) }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(viewModel.trigger == nil)
        }
    }

    private var chooseStep: some View {
        let matching = plans.filter { $0.trigger == viewModel.trigger }
        let suggested = matching.isEmpty ? Array(plans.prefix(1)) : Array(matching.prefix(2))

        return VStack(alignment: .leading, spacing: 16) {
            stepTitle("What would help right now?", detail: "You don't need to act on the urge, and you don't need to fight it. Choose a tool.")

            optionCard(
                title: "Urge surfing",
                detail: "A 10-minute guided exercise to observe the urge as it rises and falls.",
                symbol: "water.waves",
                tint: Theme.accent,
                badge: "Recommended"
            ) {
                viewModel.startSurfing()
            }

            optionCard(
                title: "Slow breathing",
                detail: "A short paced-breathing break: 4 seconds in, 6 seconds out.",
                symbol: "wind",
                tint: Theme.night
            ) {
                viewModel.startBreathing()
            }

            optionCard(
                title: "Do something else",
                detail: "Pick an alternative action: change rooms, walk, read, move.",
                symbol: "figure.walk",
                tint: Theme.lavender
            ) {
                viewModel.go(to: .alternatives)
            }

            if !suggested.isEmpty {
                Text("Your plans")
                    .font(.subheadline.weight(.semibold))
                    .padding(.top, 8)
                ForEach(suggested) { plan in
                    Button {
                        viewModel.usePlan(plan)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("IF \(plan.situation)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text("THEN \(plan.response)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text("Use this plan →")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.accent)
                        }
                        .multilineTextAlignment(.leading)
                        .card(padding: 16)
                    }
                    .buttonStyle(PressableStyle())
                }
            }

            Button("Just log it for now") { viewModel.go(to: .outcome) }
                .buttonStyle(.borderless)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
        }
    }

    private var breathingStep: some View {
        VStack(spacing: 28) {
            stepTitle("Breathe with the circle", detail: "Follow the circle for a minute or two. Let the urge be there while you breathe.")
            BreathingPacer()
                .frame(maxWidth: .infinity)
            VStack(alignment: .leading, spacing: 10) {
                Text("How strong is it now?")
                    .font(.subheadline.weight(.semibold))
                IntensityPicker(
                    value: Binding(
                        get: { viewModel.endIntensity ?? viewModel.intensity },
                        set: { viewModel.endIntensity = $0 }
                    ),
                    showsDescription: false
                )
            }
            .card()
            Button("Continue") {
                if viewModel.endIntensity == nil { viewModel.endIntensity = viewModel.intensity }
                viewModel.go(to: .alternatives)
            }
            .buttonStyle(PrimaryButtonStyle())
        }
    }

    private var alternativesStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepTitle("Choose a next step", detail: "Doing something different gives the urge time to pass. Pick one or more.")

            if let planID = viewModel.selectedPlanID, let plan = plans.first(where: { $0.id == planID }) {
                Label("THEN \(plan.response)", systemImage: "arrow.branch")
                    .font(.subheadline.weight(.semibold))
                    .card(padding: 14)
            }

            VStack(spacing: 10) {
                ForEach(CopingAction.alternatives) { action in
                    let selected = viewModel.selectedActions.contains(action)
                    Button {
                        withAnimation(.snappy) { viewModel.toggleAction(action) }
                    } label: {
                        HStack(alignment: .top, spacing: 14) {
                            IconBadge(symbol: action.symbol, tint: selected ? Theme.accent : Theme.lavender)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(action.title).font(.headline).foregroundStyle(.primary)
                                if selected {
                                    Text(action.howTo).font(.subheadline).foregroundStyle(.secondary)
                                }
                            }
                            .multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(selected ? Theme.accent : Color.secondary)
                                .font(.title3)
                        }
                        .padding(14)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(selected ? Theme.accent.opacity(0.6) : Theme.stroke, lineWidth: 1)
                        }
                    }
                    .buttonStyle(PressableStyle())
                    .sensoryFeedback(.selection, trigger: selected)
                    .accessibilityAddTraits(selected ? [.isSelected] : [])
                }
            }

            if viewModel.selectedActions.contains(.journal) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Write a few lines")
                        .font(.subheadline.weight(.semibold))
                    TextField("What are you noticing? What do you need right now?", text: $viewModel.note, axis: .vertical)
                        .lineLimit(4...10)
                        .padding(14)
                        .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }

            Button("Continue") { viewModel.go(to: .outcome) }
                .buttonStyle(PrimaryButtonStyle())
        }
    }

    private var outcomeStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepTitle("How did it go?", detail: "Be honest with yourself. Every answer is useful, and none of them is a failure.")
            ForEach(UrgeOutcome.allCases) { outcome in
                Button {
                    choose(outcome)
                } label: {
                    HStack(spacing: 14) {
                        IconBadge(symbol: outcome.symbol, tint: tint(for: outcome))
                        Text(outcome.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(.tertiary)
                    }
                    .card(padding: 16)
                }
                .buttonStyle(PressableStyle())
            }
        }
    }

    private var summaryStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            Image(systemName: viewModel.outcome == .navigated ? "sparkles" : "leaf")
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(Theme.accentGradient)
                .symbolEffect(.bounce, value: viewModel.step)
                .padding(.top, 12)
                .accessibilityHidden(true)
            Text(viewModel.summaryTitle)
                .font(.largeTitle.weight(.semibold))
            Text(viewModel.summaryMessage)
                .font(.body)
                .foregroundStyle(.secondary)
            if let change = viewModel.intensityChangeDescription {
                Label(change, systemImage: "waveform")
                    .font(.subheadline)
                    .card(padding: 14)
            }

            if viewModel.outcome == .actedOnIt {
                Button("Reflect for 2 minutes") { showReflection = true }
                    .buttonStyle(PrimaryButtonStyle())
                Button("Not now") { close() }
                    .buttonStyle(SecondaryButtonStyle())
            } else if viewModel.outcome == .unsure {
                Button("Breathe again") { viewModel.startBreathing() }
                    .buttonStyle(PrimaryButtonStyle())
                Button("Done") { close() }
                    .buttonStyle(SecondaryButtonStyle())
            } else {
                Button("Done") { close() }
                    .buttonStyle(PrimaryButtonStyle())
            }
        }
    }

    // MARK: Helpers

    private func stepTitle(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.title.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func optionCard(title: String, detail: String, symbol: String, tint: Color, badge: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 14) {
                IconBadge(symbol: symbol, tint: tint, size: 44)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(title).font(.headline).foregroundStyle(.primary)
                        if let badge {
                            Text(badge)
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(tint.opacity(0.18), in: Capsule())
                                .foregroundStyle(tint)
                        }
                    }
                    Text(detail).font(.subheadline).foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .card(padding: 16)
        }
        .buttonStyle(PressableStyle())
    }

    private func tint(for outcome: UrgeOutcome) -> Color {
        switch outcome {
        case .navigated: Theme.accent
        case .actedOnIt: Theme.amber
        case .unsure: Theme.lavender
        }
    }

    private func choose(_ outcome: UrgeOutcome) {
        do {
            try viewModel.chooseOutcome(outcome, context: modelContext)
        } catch {
            self.error = AppError(error, action: "Saving this urge")
        }
    }

    private func saveAndClose() {
        do {
            try viewModel.save(context: modelContext)
            close()
        } catch {
            self.error = AppError(error, action: "Saving this urge")
        }
    }

    private func close() {
        viewModel.tearDown()
        dismiss()
    }
}

#Preview {
    UrgeSessionView()
        .previewEnvironment()
}
