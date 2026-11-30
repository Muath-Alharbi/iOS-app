import SwiftUI

/// Customize bedtime and routine steps. Changes reschedule local reminders.
struct RoutineEditorView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    @State private var bedtime = Date.now
    @State private var steps: [RoutineStep] = []
    @State private var newStepTitle = ""
    @State private var newStepMinutes = 45
    @State private var error: AppError?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Bedtime", selection: $bedtime, displayedComponents: .hourAndMinute)
                } footer: {
                    Text("A consistent bedtime, even on weekends, helps the routine become automatic.")
                }
                .listRowBackground(Theme.surface)

                Section {
                    ForEach($steps) { $step in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: step.symbol)
                                    .foregroundStyle(Theme.night)
                                    .frame(width: 24)
                                TextField("Step name", text: $step.title)
                                    .font(.headline)
                                Toggle("Enabled", isOn: $step.isEnabled)
                                    .labelsHidden()
                            }
                            Stepper(value: $step.minutesBefore, in: 0...180, step: 5) {
                                Text(step.minutesBefore == 0 ? "At bedtime" : "\(step.minutesBefore) min before bed")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                        .opacity(step.isEnabled ? 1 : 0.55)
                    }
                    .onDelete { steps.remove(atOffsets: $0) }
                } header: {
                    Text("Steps")
                } footer: {
                    Text("Swipe to delete. Steps are sorted by time when saved.")
                }
                .listRowBackground(Theme.surface)

                Section("Add a step") {
                    TextField("e.g. Stretch for 5 minutes", text: $newStepTitle)
                    Stepper(value: $newStepMinutes, in: 0...180, step: 5) {
                        Text(newStepMinutes == 0 ? "At bedtime" : "\(newStepMinutes) min before bed")
                    }
                    Button("Add step") {
                        steps.append(.custom(title: newStepTitle.trimmingCharacters(in: .whitespacesAndNewlines), minutesBefore: newStepMinutes))
                        newStepTitle = ""
                    }
                    .disabled(newStepTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .listRowBackground(Theme.surface)

                Section {
                    Button("Restore default routine") {
                        withAnimation { steps = RoutineStep.defaults }
                    }
                }
                .listRowBackground(Theme.surface)
            }
            .listScreenStyle()
            .navigationTitle("Customize routine")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await save() } }
                        .fontWeight(.semibold)
                }
            }
            .onAppear {
                bedtime = ClockTime.date(fromMinutes: settings.bedtimeMinutes, on: .now)
                steps = settings.routineSteps
            }
            .errorAlert($error)
        }
    }

    private func save() async {
        settings.bedtimeMinutes = ClockTime.minutes(from: bedtime)
        settings.routineSteps = steps
            .map { step in
                var step = step
                step.title = step.title.trimmingCharacters(in: .whitespacesAndNewlines)
                if step.title.isEmpty { step.title = "Routine step" }
                return step
            }
            .sorted { $0.minutesBefore > $1.minutesBefore }
        do {
            try await NotificationScheduler.apply(settings.reminderPlan)
        } catch {
            self.error = AppError(error, action: "Updating reminders")
            return
        }
        dismiss()
    }
}
