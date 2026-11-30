import SwiftUI

struct GoalSettingsView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section {
                Toggle("Avoid pornography", isOn: $settings.goal.avoidPornography)
            } footer: {
                Text("Viewing counts as a setback day. Encountering content and closing it doesn't. That's a skill.")
            }
            .listRowBackground(Theme.surface)

            Section {
                Picker("Masturbation", selection: $settings.goal.masturbationGoal) {
                    ForEach(MasturbationGoal.allCases) { Text($0.title).tag($0) }
                }
                if settings.goal.masturbationGoal == .reduce {
                    Stepper("At most \(settings.goal.weeklyLimit)× per week", value: $settings.goal.weeklyLimit, in: 0...14)
                }
                Toggle("Show private logging field", isOn: $settings.allowsPrivateLogging)
            } footer: {
                Text("\(settings.goal.masturbationGoal.explanation) Masturbation isn't harmful in itself. This is about your personal goal.")
            }
            .listRowBackground(Theme.surface)

            Section {
                Picker("Milestone", selection: $settings.goal.targetDays) {
                    ForEach([7, 14, 30, 60, 90, 180, 365], id: \.self) { Text("\($0) days").tag($0) }
                }
                DatePicker("Started on", selection: $settings.journeyStartDate, in: ...Date.now, displayedComponents: .date)
            } footer: {
                Text("Your milestone is personal, not a medical threshold. Changing your start date recalculates streaks from your logs.")
            }
            .listRowBackground(Theme.surface)
        }
        .listScreenStyle()
        .navigationTitle("Goals")
    }
}

struct ChecklistEditorView: View {
    @Environment(AppSettings.self) private var settings
    @State private var newItem = ""

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section {
                ForEach($settings.checklistItems) { $item in
                    HStack {
                        Image(systemName: item.symbol)
                            .foregroundStyle(Theme.accent)
                            .frame(width: 24)
                        TextField("Item", text: $item.title)
                        Toggle("Enabled", isOn: $item.isEnabled)
                            .labelsHidden()
                    }
                }
                .onDelete { settings.checklistItems.remove(atOffsets: $0) }
                .onMove { settings.checklistItems.move(fromOffsets: $0, toOffset: $1) }
            } header: {
                Text("Items")
            } footer: {
                Text("Small, doable actions work best. Swipe to delete, or use Edit to reorder.")
            }
            .listRowBackground(Theme.surface)

            Section("Add an item") {
                TextField("e.g. 10 minutes outside", text: $newItem)
                    .onSubmit(add)
                Button("Add", action: add)
                    .disabled(newItem.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .listRowBackground(Theme.surface)

            Section {
                Button("Restore defaults") { settings.checklistItems = ChecklistItem.defaults }
            }
            .listRowBackground(Theme.surface)
        }
        .listScreenStyle()
        .navigationTitle("Daily checklist")
        .toolbar { EditButton() }
    }

    private func add() {
        let title = newItem.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        settings.checklistItems.append(.custom(title: title))
        newItem = ""
    }
}

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                block(
                    "What Steady is",
                    "A private, self-management companion built on cognitive behavioral therapy (CBT), acceptance and commitment therapy (ACT), habit research, implementation intentions, urge surfing, stimulus control, and relapse prevention."
                )
                block(
                    "What Steady isn't",
                    "It isn't a medical device and doesn't diagnose or treat any condition. It isn't a substitute for a doctor, psychologist, or therapist."
                )
                block(
                    "Our stance",
                    "Masturbation is a normal part of sexuality and isn't harmful in itself. Steady doesn't use shame or fear, and doesn't claim that abstinence changes hormones, \"resets dopamine\", or guarantees any outcome. Your goals are yours to define."
                )
                block(
                    "When to seek help",
                    "Consider talking to a professional if the behavior feels out of control despite real effort, if it's harming your relationships, work, or health, or if you're feeling significant distress, anxiety, or low mood. A family doctor or licensed therapist is a good first step, and many therapists specialize in sexual behavior concerns."
                )
                VStack(alignment: .leading, spacing: 8) {
                    Label("If you're in crisis", systemImage: "heart.text.square")
                        .font(.headline)
                        .foregroundStyle(Theme.rose)
                    Text("If you're thinking about harming yourself, contact your local emergency number now, or reach a crisis line. In the US you can call or text 988. Elsewhere, find a local helpline at findahelpline.com.")
                        .font(.subheadline)
                    Link("Find a helpline", destination: URL(string: "https://findahelpline.com")!)
                        .font(.subheadline.weight(.semibold))
                }
                .card()
                block(
                    "Privacy",
                    "All data is stored only on this device using SwiftData, with iOS file protection. There's no account, no cloud sync, no analytics, no advertising, and no third-party code. Nothing is ever sent to an AI service or any server. You can export or permanently delete everything from Settings."
                )
                NavigationLink {
                    if let article = LearnLibrary.article(id: "goals-and-diagnoses") {
                        ArticleView(article: article)
                    }
                } label: {
                    Label("Personal goals vs. clinical concerns", systemImage: "book")
                        .font(.subheadline.weight(.semibold))
                }
                .padding(.horizontal, 4)
            }
            .padding()
        }
        .screenBackground()
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func block(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            Text(body)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card()
    }
}
