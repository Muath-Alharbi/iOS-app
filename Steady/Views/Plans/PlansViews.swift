import SwiftData
import SwiftUI

struct PlansListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \IfThenPlan.createdAt, order: .reverse) private var plans: [IfThenPlan]
    @State private var editing: IfThenPlan?
    @State private var isCreating = false
    @State private var error: AppError?

    var body: some View {
        List {
            Section {
                Text("Implementation intentions link a specific situation to a specific response. Deciding in advance makes it easier to act when the moment comes.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                NavigationLink("Learn about If–Then planning") {
                    if let article = LearnLibrary.article(id: "if-then") {
                        ArticleView(article: article)
                    }
                }
                .font(.subheadline)
            }
            .listRowBackground(Theme.surface)

            if plans.isEmpty {
                ContentUnavailableView {
                    Label("No plans yet", systemImage: "arrow.branch")
                } description: {
                    Text("Start with your most common trigger.")
                } actions: {
                    Button("Create a plan") { isCreating = true }
                        .buttonStyle(.borderedProminent)
                }
                .listRowBackground(Color.clear)
            } else {
                Section("Your plans") {
                    ForEach(plans) { plan in
                        Button {
                            editing = plan
                        } label: {
                            PlanRow(plan: plan, showsStatus: true)
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .leading) {
                            Button(plan.isActive ? "Pause" : "Activate") {
                                plan.isActive.toggle()
                                save()
                            }
                            .tint(plan.isActive ? Theme.amber : Theme.accent)
                        }
                    }
                    .onDelete { offsets in
                        offsets.map { plans[$0] }.forEach { modelContext.delete($0) }
                        save()
                    }
                }
                .listRowBackground(Theme.surface)
            }
        }
        .listScreenStyle()
        .navigationTitle("If–Then plans")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isCreating = true
                } label: {
                    Label("New plan", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isCreating) { PlanEditorView(plan: nil) }
        .sheet(item: $editing) { plan in PlanEditorView(plan: plan) }
        .errorAlert($error)
    }

    private func save() {
        do { try modelContext.save() } catch { self.error = AppError(error, action: "Saving") }
    }
}

struct PlanRow: View {
    let plan: IfThenPlan
    var showsStatus = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("IF")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.lavender)
                    .frame(width: 34, alignment: .leading)
                Text(plan.situation)
                    .font(.subheadline)
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("THEN")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 34, alignment: .leading)
                Text(plan.response)
                    .font(.subheadline.weight(.semibold))
            }
            if showsStatus {
                HStack(spacing: 10) {
                    if let trigger = plan.trigger {
                        Label(trigger.title, systemImage: trigger.symbol)
                    }
                    Text(plan.timesUsed == 1 ? "Used once" : "Used \(plan.timesUsed) times")
                    if !plan.isActive {
                        Text("Paused").foregroundStyle(Theme.amber)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, 2)
            }
        }
        .padding(.vertical, 4)
        .opacity(plan.isActive ? 1 : 0.6)
        .accessibilityElement(children: .combine)
    }
}

struct PlanEditorView: View {
    let plan: IfThenPlan?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var situation = ""
    @State private var response = ""
    @State private var trigger: UrgeTrigger?
    @State private var isActive = true
    @State private var confirmDelete = false
    @State private var error: AppError?

    private var canSave: Bool {
        !situation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !response.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("e.g. I feel an urge before sleeping", text: $situation, axis: .vertical)
                        .lineLimit(1...4)
                } header: {
                    Text("If…")
                } footer: {
                    Text("A specific situation, time, place, or feeling you'll recognize.")
                }
                .listRowBackground(Theme.surface)

                Section {
                    TextField("e.g. I will leave my bedroom and read for 10 minutes", text: $response, axis: .vertical)
                        .lineLimit(1...4)
                } header: {
                    Text("Then I will…")
                } footer: {
                    Text("A concrete action you can start immediately.")
                }
                .listRowBackground(Theme.surface)

                Section("Linked trigger (optional)") {
                    Picker("Trigger", selection: $trigger) {
                        Text("None").tag(UrgeTrigger?.none)
                        ForEach(UrgeTrigger.allCases) { trigger in
                            Label(trigger.title, systemImage: trigger.symbol).tag(Optional(trigger))
                        }
                    }
                    if plan != nil {
                        Toggle("Active", isOn: $isActive)
                    }
                }
                .listRowBackground(Theme.surface)

                if plan == nil {
                    Section("Start from an example") {
                        ForEach([UrgeTrigger.beforeSleep, .boredom, .sexualContent, .stress, .loneliness]) { example in
                            Button {
                                situation = example.planTemplate.situation
                                response = example.planTemplate.response
                                trigger = example
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("IF \(example.planTemplate.situation)")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                    Text("THEN \(example.planTemplate.response)")
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(.primary)
                                }
                            }
                        }
                    }
                    .listRowBackground(Theme.surface)
                } else {
                    Section {
                        Button("Delete plan", role: .destructive) { confirmDelete = true }
                    }
                    .listRowBackground(Theme.surface)
                }
            }
            .listScreenStyle()
            .navigationTitle(plan == nil ? "New plan" : "Edit plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
            .onAppear(perform: load)
            .confirmationDialog("Delete this plan?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive, action: delete)
            }
            .errorAlert($error)
        }
    }

    private func load() {
        guard let plan, situation.isEmpty, response.isEmpty else { return }
        situation = plan.situation
        response = plan.response
        trigger = plan.trigger
        isActive = plan.isActive
    }

    private func save() {
        let cleanSituation = situation.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanResponse = response.trimmingCharacters(in: .whitespacesAndNewlines)
        if let plan {
            plan.situation = cleanSituation
            plan.response = cleanResponse
            plan.trigger = trigger
            plan.isActive = isActive
        } else {
            modelContext.insert(IfThenPlan(situation: cleanSituation, response: cleanResponse, trigger: trigger))
        }
        do {
            try modelContext.save()
            dismiss()
        } catch {
            self.error = AppError(error, action: "Saving the plan")
        }
    }

    private func delete() {
        guard let plan else { return }
        dismiss()
        modelContext.delete(plan)
        do {
            try modelContext.save()
        } catch {
            self.error = AppError(error, action: "Deleting the plan")
        }
    }
}

#Preview {
    NavigationStack { PlansListView() }
        .previewEnvironment()
}
