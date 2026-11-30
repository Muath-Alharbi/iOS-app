import SwiftData
import SwiftUI

/// A short, guided reflection after a setback or close call: what came before, the thought–
/// feeling chain, a plan adjustment, and an immediate restart. History is never reset.
struct SetbackFlowView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppSettings.self) private var settings
    @Query private var checkIns: [DailyCheckIn]
    @Query private var reflections: [ReflectionEntry]

    @State private var viewModel: SetbackReflectionViewModel
    @State private var error: AppError?

    init(prefilledTrigger: UrgeTrigger? = nil, eventDate: Date = .now) {
        _viewModel = State(initialValue: SetbackReflectionViewModel(eventDate: eventDate, trigger: prefilledTrigger))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ProgressView(value: viewModel.progress)
                    .tint(Theme.accent)
                    .padding(.horizontal)
                    .animation(.smooth, value: viewModel.progress)

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        Text(viewModel.step.title)
                            .font(.title.weight(.semibold))
                            .accessibilityAddTraits(.isHeader)
                        stepContent
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .id(viewModel.step)
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
                }
                .scrollDismissesKeyboard(.interactively)

                HStack(spacing: 12) {
                    if !viewModel.isFirstStep {
                        Button("Back") { withAnimation(.smooth) { viewModel.back() } }
                            .buttonStyle(SecondaryButtonStyle())
                            .frame(maxWidth: 120)
                    }
                    Button(viewModel.isLastStep ? "Save and restart" : "Continue") {
                        if viewModel.isLastStep {
                            save()
                        } else {
                            withAnimation(.smooth) { viewModel.next() }
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
                .padding(20)
            }
            .screenBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .errorAlert($error)
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch viewModel.step {
        case .pause: pauseStep
        case .before: beforeStep
        case .thoughts: thoughtsStep
        case .adjust: adjustStep
        case .restart: restartStep
        }
    }

    private var pauseStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("A setback is information, not a failure. You're here, looking at what happened with curiosity. That's exactly the skill that makes change last.")
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 12) {
                Text("What happened?").font(.subheadline.weight(.semibold))
                Picker("Kind", selection: $viewModel.isCloseCall) {
                    Text("A setback").tag(false)
                    Text("A close call").tag(true)
                }
                .pickerStyle(.segmented)
                Text(viewModel.isCloseCall
                     ? "Close calls are great learning moments, and they don't affect your goal tracking."
                     : "This day will be marked as a setback for your current run. Your aligned days and history stay.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                if !viewModel.isCloseCall {
                    FlowLayout(spacing: 8) {
                        ForEach(SetbackBehavior.allCases) { behavior in
                            SelectableChip(title: behavior.title, isSelected: viewModel.behavior == behavior, tint: Theme.lavender) {
                                viewModel.behavior = viewModel.behavior == behavior ? nil : behavior
                            }
                        }
                    }
                }
            }
            .card()

            DatePicker("When", selection: $viewModel.eventDate, in: ...Date.now)
                .card()
        }
    }

    private var beforeStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Think back to the hour before. Where were you, what were you doing, and how were you feeling?")
                .foregroundStyle(.secondary)
            textArea("What was happening beforehand?", text: $viewModel.whatHappenedBefore)
            VStack(alignment: .leading, spacing: 10) {
                Text("Main trigger").font(.subheadline.weight(.semibold))
                FlowLayout(spacing: 8) {
                    ForEach(UrgeTrigger.allCases) { trigger in
                        SelectableChip(title: trigger.title, symbol: trigger.symbol, isSelected: viewModel.trigger == trigger) {
                            viewModel.selectTrigger(trigger)
                        }
                    }
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                Text("Where").font(.subheadline.weight(.semibold))
                FlowLayout(spacing: 8) {
                    ForEach(UrgeLocation.allCases) { location in
                        SelectableChip(title: location.title, symbol: location.symbol, isSelected: viewModel.location == location, tint: Theme.lavender) {
                            viewModel.location = viewModel.location == location ? nil : location
                        }
                    }
                }
            }
        }
    }

    private var thoughtsStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("CBT looks at the chain: situation → thoughts → feelings → action. Thoughts like \"just this once\" or \"I've already blown it\" are common and worth noticing.")
                .foregroundStyle(.secondary)
            textArea("What were you thinking and feeling?", text: $viewModel.thoughtsAndFeelings)
            FlowLayout(spacing: 8) {
                ForEach(["Tired", "Lonely", "Stressed", "Bored", "Low", "Restless", "\"Just this once\"", "\"It doesn't matter\""], id: \.self) { word in
                    SelectableChip(title: word, isSelected: viewModel.thoughtsAndFeelings.contains(word), tint: Theme.lavender) {
                        appendWord(word)
                    }
                }
            }
        }
    }

    private var adjustStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("What could make the next time easier? Think environment, timing, and a specific alternative.")
                .foregroundStyle(.secondary)
            textArea("What could help next time?", text: $viewModel.whatCouldHelp)

            VStack(alignment: .leading, spacing: 12) {
                Toggle("Turn this into an If–Then plan", isOn: $viewModel.createPlan)
                if viewModel.createPlan {
                    TextField("If…", text: $viewModel.planSituation, axis: .vertical)
                        .padding(12)
                        .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    TextField("Then I will…", text: $viewModel.planResponse, axis: .vertical)
                        .padding(12)
                        .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            .card()
        }
    }

    private var restartStep: some View {
        let setbackDays = Derived.setbackDays(checkIns: checkIns, reflections: reflections, goal: settings.goal)
        let summary = StreakCalculator.summarize(startDate: settings.journeyStartDate, setbackDays: setbackDays, today: .now, calendar: .current)

        return VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                Label("Nothing is erased", systemImage: "checkmark.seal")
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
                Text("You've had \(summary.alignedDays) days aligned with your goal since you started, and the skills you built on those days are still yours. Your next aligned day starts now.")
            }
            .card()

            Text("What would you say to a good friend in your situation?")
                .font(.subheadline.weight(.semibold))
            textArea("A few kind, honest words to yourself", text: $viewModel.kindWords)

            NavigationLink {
                if let article = LearnLibrary.article(id: "relapse-prevention") {
                    ArticleView(article: article)
                }
            } label: {
                Label("Why setbacks are part of change", systemImage: "book")
                    .font(.subheadline)
            }
        }
    }

    // MARK: Helpers

    private func textArea(_ prompt: String, text: Binding<String>) -> some View {
        TextField(prompt, text: text, axis: .vertical)
            .lineLimit(3...10)
            .padding(14)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.stroke, lineWidth: 1)
            }
    }

    private func appendWord(_ word: String) {
        if viewModel.thoughtsAndFeelings.contains(word) { return }
        let separator = viewModel.thoughtsAndFeelings.isEmpty ? "" : ", "
        viewModel.thoughtsAndFeelings += separator + word
    }

    private func save() {
        do {
            try viewModel.save(context: modelContext)
            dismiss()
        } catch {
            self.error = AppError(error, action: "Saving your reflection")
        }
    }
}

#Preview {
    SetbackFlowView(prefilledTrigger: .beforeSleep)
        .previewEnvironment()
}
