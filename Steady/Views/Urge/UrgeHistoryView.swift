import SwiftData
import SwiftUI

/// Every logged urge, grouped by day, with details and deletion.
struct UrgeHistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \UrgeEvent.timestamp, order: .reverse) private var urges: [UrgeEvent]
    @State private var error: AppError?

    private struct DayGroup: Identifiable {
        let day: Date
        let urges: [UrgeEvent]
        var id: Date { day }
    }

    private var grouped: [DayGroup] {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: urges) { calendar.startOfDay(for: $0.timestamp) }
        return groups.keys.sorted(by: >).map { DayGroup(day: $0, urges: groups[$0] ?? []) }
    }

    var body: some View {
        List {
            if urges.isEmpty {
                ContentUnavailableView(
                    "No urges logged",
                    systemImage: "water.waves",
                    description: Text("When you use \"Manage an urge\", entries appear here.")
                )
                .listRowBackground(Color.clear)
            }
            ForEach(grouped) { group in
                Section(group.day.formatted(date: .complete, time: .omitted)) {
                    ForEach(group.urges) { urge in
                        NavigationLink {
                            UrgeDetailView(urge: urge)
                        } label: {
                            UrgeRow(urge: urge)
                        }
                        .listRowBackground(Theme.surface)
                    }
                    .onDelete { offsets in
                        delete(offsets.map { group.urges[$0] })
                    }
                }
            }
        }
        .listScreenStyle()
        .navigationTitle("Urge history")
        .errorAlert($error)
    }

    private func delete(_ items: [UrgeEvent]) {
        items.forEach { modelContext.delete($0) }
        do {
            try modelContext.save()
        } catch {
            self.error = AppError(error, action: "Deleting")
        }
    }
}

struct UrgeDetailView: View {
    @Bindable var urge: UrgeEvent
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false
    @State private var isDeleted = false
    @State private var error: AppError?

    var body: some View {
        if isDeleted {
            Color.clear
        } else {
            form
        }
    }

    private var form: some View {
        Form {
            Section {
                LabeledContent("When", value: urge.timestamp.formatted(date: .abbreviated, time: .shortened))
                LabeledContent("Starting intensity", value: "\(urge.intensity)/10")
                if let end = urge.endIntensity {
                    LabeledContent("Later intensity", value: "\(end)/10")
                }
                LabeledContent("Trigger", value: urge.trigger.title)
                if !urge.triggerNote.isEmpty {
                    Text(urge.triggerNote).foregroundStyle(.secondary)
                }
                if let location = urge.location {
                    LabeledContent("Where", value: location.title)
                }
            }
            .listRowBackground(Theme.surface)

            Section("What helped") {
                if urge.usedUrgeSurfing {
                    LabeledContent("Urge surfing", value: Duration.seconds(urge.surfingSeconds).formatted(.units(allowed: [.minutes, .seconds], width: .abbreviated)))
                }
                if urge.copingActions.isEmpty && !urge.usedUrgeSurfing {
                    Text("No tools recorded").foregroundStyle(.secondary)
                }
                ForEach(urge.copingActions) { action in
                    Label(action.title, systemImage: action.symbol)
                }
            }
            .listRowBackground(Theme.surface)

            Section("Outcome") {
                Picker("Outcome", selection: Binding(get: { urge.outcome }, set: { urge.outcome = $0; save() })) {
                    ForEach(UrgeOutcome.allCases) { Text($0.shortTitle).tag($0) }
                }
            }
            .listRowBackground(Theme.surface)

            Section("Note") {
                TextField("Add a note", text: $urge.note, axis: .vertical)
                    .lineLimit(2...8)
                    .onSubmit(save)
            }
            .listRowBackground(Theme.surface)

            Section {
                Button("Delete entry", role: .destructive) { confirmDelete = true }
            }
            .listRowBackground(Theme.surface)
        }
        .listScreenStyle()
        .navigationTitle(urge.trigger.title)
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            if !isDeleted { save() }
        }
        .confirmationDialog("Delete this entry?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                isDeleted = true
                modelContext.delete(urge)
                save()
                dismiss()
            }
        }
        .errorAlert($error)
    }

    private func save() {
        do {
            if modelContext.hasChanges { try modelContext.save() }
        } catch {
            self.error = AppError(error, action: "Saving")
        }
    }
}
