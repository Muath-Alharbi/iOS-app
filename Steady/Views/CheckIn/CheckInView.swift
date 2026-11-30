import SwiftData
import SwiftUI

/// Daily check-in: sleep, exercise, stress, exposure, optional private logging, and coping.
/// Every field is optional; only what's logged is analyzed.
struct CheckInView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppSettings.self) private var settings

    @State private var viewModel: CheckInViewModel
    @State private var error: AppError?
    @State private var offerReflection = false
    @State private var showReflection = false

    init(date: Date = .now) {
        _viewModel = State(initialValue: CheckInViewModel(date: date))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Day", selection: $viewModel.date, in: ...Date.now, displayedComponents: .date)
                } footer: {
                    if viewModel.isExisting {
                        Text("Editing your existing check-in for this day.")
                    }
                }
                .listRowBackground(Theme.surface)

                Section("Body") {
                    optionalDoubleRow(
                        title: "Sleep last night",
                        value: $viewModel.sleepHours,
                        defaultValue: 7,
                        range: 0...14,
                        step: 0.5,
                        format: { "\(Stats.oneDecimal($0)) h" }
                    )
                    optionalIntRow(
                        title: "Exercise",
                        value: $viewModel.exerciseMinutes,
                        defaultValue: 20,
                        range: 0...300,
                        step: 5,
                        format: { "\($0) min" }
                    )
                    ScaleRow(title: "Stress", value: $viewModel.stressLevel, lowLabel: "Calm", highLabel: "High")
                }
                .listRowBackground(Theme.surface)

                Section {
                    Picker("Pornography", selection: $viewModel.exposure) {
                        Text("Not logged").tag(ExposureLevel?.none)
                        ForEach(ExposureLevel.allCases) { level in
                            Text(level.title).tag(Optional(level))
                        }
                    }
                    if settings.allowsPrivateLogging {
                        optionalIntRow(
                            title: "Masturbation",
                            value: $viewModel.masturbationCount,
                            defaultValue: 0,
                            range: 0...10,
                            step: 1,
                            format: { $0 == 1 ? "1 time" : "\($0) times" }
                        )
                    }
                } header: {
                    Text("Private tracking")
                } footer: {
                    Text(privateFooter)
                }
                .listRowBackground(Theme.surface)

                Section("Coping strategies I used today") {
                    FlowLayout(spacing: 8) {
                        ForEach(CopingAction.allCases) { action in
                            SelectableChip(
                                title: action.title,
                                symbol: action.symbol,
                                isSelected: viewModel.copingActions.contains(action)
                            ) {
                                viewModel.toggle(action)
                            }
                        }
                    }
                    .padding(.vertical, 6)
                }
                .listRowBackground(Theme.surface)

                Section("Note") {
                    TextField("Anything worth remembering about today?", text: $viewModel.note, axis: .vertical)
                        .lineLimit(3...8)
                }
                .listRowBackground(Theme.surface)
            }
            .listScreenStyle()
            .navigationTitle("Daily check-in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .fontWeight(.semibold)
                }
            }
            .task { viewModel.load(context: modelContext) }
            .onChange(of: viewModel.date) { viewModel.load(context: modelContext) }
            .alert("Saved", isPresented: $offerReflection) {
                Button("Reflect now") { showReflection = true }
                Button("Not now", role: .cancel) { dismiss() }
            } message: {
                Text("Things didn't go the way you planned, and that's okay. A short reflection can help you adjust your plan. Your progress isn't erased.")
            }
            .sheet(isPresented: $showReflection, onDismiss: { dismiss() }) {
                SetbackFlowView(eventDate: viewModel.date)
            }
            .errorAlert($error)
        }
    }

    private var privateFooter: String {
        var text = "Optional and stored only on this device. \"Encountered & closed\" counts as using a skill, not a setback."
        if settings.allowsPrivateLogging {
            text += " Masturbation is logged only against the goal you chose (\(settings.goal.masturbationGoal.title.lowercased())), never as a judgment."
        }
        return text
    }

    private func save() {
        do {
            let differsFromGoal = try viewModel.save(
                context: modelContext,
                goal: settings.goal,
                privateLoggingEnabled: settings.allowsPrivateLogging
            )
            if differsFromGoal {
                offerReflection = true
            } else {
                dismiss()
            }
        } catch {
            self.error = AppError(error, action: "Saving your check-in")
        }
    }

    // MARK: Optional value rows

    private func optionalDoubleRow(
        title: String,
        value: Binding<Double?>,
        defaultValue: Double,
        range: ClosedRange<Double>,
        step: Double,
        format: @escaping (Double) -> String
    ) -> some View {
        HStack {
            Text(title)
            Spacer()
            if let current = value.wrappedValue {
                Stepper(value: Binding(get: { current }, set: { value.wrappedValue = $0 }), in: range, step: step) {
                    Text(format(current))
                        .monospacedDigit()
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .fixedSize()
                Button {
                    value.wrappedValue = nil
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Clear \(title)")
            } else {
                Button("Add") { value.wrappedValue = defaultValue }
                    .buttonStyle(.borderless)
            }
        }
    }

    private func optionalIntRow(
        title: String,
        value: Binding<Int?>,
        defaultValue: Int,
        range: ClosedRange<Int>,
        step: Int,
        format: @escaping (Int) -> String
    ) -> some View {
        HStack {
            Text(title)
            Spacer()
            if let current = value.wrappedValue {
                Stepper(value: Binding(get: { current }, set: { value.wrappedValue = $0 }), in: range, step: step) {
                    Text(format(current))
                        .monospacedDigit()
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .fixedSize()
                Button {
                    value.wrappedValue = nil
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Clear \(title)")
            } else {
                Button("Add") { value.wrappedValue = defaultValue }
                    .buttonStyle(.borderless)
            }
        }
    }
}

#Preview {
    CheckInView()
        .previewEnvironment()
}
