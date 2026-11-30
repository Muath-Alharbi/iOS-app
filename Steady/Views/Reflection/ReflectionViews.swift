import SwiftData
import SwiftUI

/// Private reflections: setbacks, close calls, and journal entries.
struct ReflectionListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Query(sort: \ReflectionEntry.eventDate, order: .reverse) private var entries: [ReflectionEntry]
    @Query private var checkIns: [DailyCheckIn]

    @State private var showSetback = false
    @State private var showJournal = false
    @State private var error: AppError?

    var body: some View {
        let setbackDays = Derived.setbackDays(checkIns: checkIns, reflections: entries, goal: settings.goal)
        let summary = StreakCalculator.summarize(startDate: settings.journeyStartDate, setbackDays: setbackDays, today: .now, calendar: .current)

        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Your progress is never reset")
                        .font(.headline)
                    Text("\(summary.alignedDays) aligned days out of \(summary.trackedDays) since you started. Current run: \(summary.current) · Longest: \(summary.longest).")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)

                Button {
                    showSetback = true
                } label: {
                    Label("Reflect on a setback or close call", systemImage: "arrow.uturn.forward")
                }
                Button {
                    showJournal = true
                } label: {
                    Label("New journal entry", systemImage: "square.and.pencil")
                }
            }
            .listRowBackground(Theme.surface)

            if entries.isEmpty {
                ContentUnavailableView(
                    "Nothing here yet",
                    systemImage: "book.closed",
                    description: Text("Reflections are private and stay on this device.")
                )
                .listRowBackground(Color.clear)
            } else {
                Section("Entries") {
                    ForEach(entries) { entry in
                        NavigationLink {
                            ReflectionDetailView(entry: entry)
                        } label: {
                            ReflectionRow(entry: entry)
                        }
                    }
                    .onDelete { offsets in
                        offsets.map { entries[$0] }.forEach { modelContext.delete($0) }
                        do { try modelContext.save() } catch { self.error = AppError(error, action: "Deleting") }
                    }
                }
                .listRowBackground(Theme.surface)
            }
        }
        .listScreenStyle()
        .navigationTitle("Reflections")
        .sheet(isPresented: $showSetback) { SetbackFlowView() }
        .sheet(isPresented: $showJournal) { JournalEditorView() }
        .errorAlert($error)
    }
}

struct ReflectionRow: View {
    let entry: ReflectionEntry

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            IconBadge(symbol: symbol, tint: tint, size: 34)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(entry.previewText.isEmpty ? "No notes" : entry.previewText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Text(entry.eventDate.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private var title: String {
        switch entry.kind {
        case .journal: entry.prompt.isEmpty ? "Journal" : entry.prompt
        case .setback: entry.countsAsSetback ? "Setback reflection" : "Close call"
        }
    }

    private var symbol: String {
        switch entry.kind {
        case .journal: "square.and.pencil"
        case .setback: entry.countsAsSetback ? "arrow.uturn.forward" : "hand.raised"
        }
    }

    private var tint: Color {
        switch entry.kind {
        case .journal: Theme.night
        case .setback: entry.countsAsSetback ? Theme.amber : Theme.lavender
        }
    }
}

struct ReflectionDetailView: View {
    let entry: ReflectionEntry
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false
    @State private var isDeleted = false
    @State private var error: AppError?

    var body: some View {
        if isDeleted {
            Color.clear
        } else {
            content
        }
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(entry.eventDate.formatted(date: .complete, time: .shortened))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if entry.kind == .setback {
                    HStack(spacing: 8) {
                        tag(entry.countsAsSetback ? "Setback" : "Close call", Theme.amber)
                        if let behavior = entry.behavior { tag(behavior.title, Theme.lavender) }
                        if let trigger = entry.trigger { tag(trigger.title, Theme.accent) }
                        if let location = entry.location { tag(location.title, Theme.night) }
                    }
                    section("What came before", entry.whatHappenedBefore)
                    section("Thoughts and feelings", entry.thoughtsAndFeelings)
                    section("What could help next time", entry.whatCouldHelp)
                    section("Kind words", entry.kindWords)
                } else {
                    if !entry.prompt.isEmpty {
                        Text(entry.prompt).font(.headline)
                    }
                    Text(entry.body)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card()
                }
            }
            .padding()
        }
        .screenBackground()
        .navigationTitle(entry.kind == .journal ? "Journal" : "Reflection")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .destructive) {
                    confirmDelete = true
                } label: {
                    Image(systemName: "trash")
                }
                .accessibilityLabel("Delete")
            }
        }
        .confirmationDialog("Delete this entry?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                isDeleted = true
                modelContext.delete(entry)
                do { try modelContext.save() } catch { self.error = AppError(error, action: "Deleting") }
                dismiss()
            }
        }
        .errorAlert($error)
    }

    @ViewBuilder
    private func section(_ title: String, _ text: String) -> some View {
        if !text.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Text(text)
            }
            .card()
        }
    }

    private func tag(_ text: String, _ tint: Color) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(tint.opacity(0.15), in: Capsule())
            .foregroundStyle(tint)
    }
}

struct JournalEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = JournalViewModel()
    @State private var error: AppError?
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    Text(viewModel.prompt)
                        .font(.title3.weight(.semibold))
                    Spacer()
                    Button {
                        withAnimation { viewModel.shufflePrompt() }
                    } label: {
                        Image(systemName: "shuffle")
                    }
                    .accessibilityLabel("Different prompt")
                }
                TextEditor(text: $viewModel.text)
                    .focused($focused)
                    .scrollContentBackground(.hidden)
                    .padding(12)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.stroke, lineWidth: 1)
                    }
                    .accessibilityLabel("Journal entry")
                Text("Private. Stored only on this device.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding()
            .screenBackground()
            .navigationTitle("Journal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do {
                            try viewModel.save(context: modelContext)
                            dismiss()
                        } catch {
                            self.error = AppError(error, action: "Saving")
                        }
                    }
                    .fontWeight(.semibold)
                    .disabled(!viewModel.canSave)
                }
            }
            .onAppear { focused = true }
            .errorAlert($error)
        }
    }
}

#Preview {
    NavigationStack { ReflectionListView() }
        .previewEnvironment()
}
