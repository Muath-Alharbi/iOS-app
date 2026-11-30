import SwiftData
import SwiftUI

/// The "Manage Urges" tab: start a guided session, use quick tools, see your plans.
struct UrgeHubView: View {
    @Environment(AppRouter.self) private var router
    @Query(sort: \UrgeEvent.timestamp, order: .reverse) private var urges: [UrgeEvent]
    @Query(filter: #Predicate<IfThenPlan> { $0.isActive }, sort: \IfThenPlan.createdAt, order: .reverse)
    private var plans: [IfThenPlan]

    @State private var showBreathing = false
    @State private var showAlternatives = false
    @State private var showPlanEditor = false

    var body: some View {
        @Bindable var router = router
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.spacing) {
                    heroCard

                    HStack(spacing: 10) {
                        quickTool("Breathe", subtitle: "2 minutes", symbol: "wind", tint: Theme.accent) {
                            showBreathing = true
                        }
                        quickTool("Alternatives", subtitle: "Do something else", symbol: "figure.walk", tint: Theme.lavender) {
                            showAlternatives = true
                        }
                    }

                    plansCard
                    weekCard
                    recentCard
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .screenBackground()
            .navigationTitle("Manage Urges")
            .fullScreenCover(isPresented: $router.isUrgeSessionPresented) {
                UrgeSessionView()
            }
            .sheet(isPresented: $showBreathing) {
                BreathingSessionView()
            }
            .sheet(isPresented: $showAlternatives) {
                AlternativesSheet()
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showPlanEditor) {
                PlanEditorView(plan: nil)
            }
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "water.waves")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(Theme.accent)
                .symbolEffect(.variableColor.iterative, options: .repeating.speed(0.3))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text("Feeling an urge?")
                    .font(.title2.weight(.semibold))
                Text("Urges rise, peak, and pass. Let's notice this one together, without fighting it or following it.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Button {
                router.isUrgeSessionPresented = true
            } label: {
                Label("Manage an urge", systemImage: "arrow.right.circle.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .card(padding: 20)
    }

    private func quickTool(_ title: String, subtitle: String, symbol: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                IconBadge(symbol: symbol, tint: tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
            }
            .card(padding: 16)
        }
        .buttonStyle(PressableStyle())
    }

    private var plansCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Your If–Then plans") {
                NavigationLink("See all") { PlansListView() }
                    .font(.subheadline.weight(.semibold))
            }
            if plans.isEmpty {
                Text("Decide in advance how you'll respond to your most common trigger.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("Create a plan") { showPlanEditor = true }
                    .buttonStyle(SecondaryButtonStyle())
            } else {
                ForEach(plans.prefix(3)) { plan in
                    PlanRow(plan: plan)
                    if plan.id != plans.prefix(3).last?.id { Divider() }
                }
            }
        }
        .card()
    }

    private var weekCard: some View {
        let week = DateRange.lastDays(7, endingAt: .now, calendar: .current)
        let weekUrges = urges.filter { DateRange.contains(week, $0.timestamp) }
        let navigated = weekUrges.filter { $0.outcome == .navigated }.count
        let surfed = weekUrges.filter(\.usedUrgeSurfing).count
        return HStack(spacing: 10) {
            StatTile(value: "\(weekUrges.count)", label: "urges noticed this week", symbol: "eye", tint: Theme.accent)
            StatTile(value: "\(navigated)", label: "let pass", symbol: "water.waves", tint: Theme.lavender)
            StatTile(value: "\(surfed)", label: "surfed", symbol: "figure.surfing", tint: Theme.night)
        }
    }

    private var recentCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Recent") {
                NavigationLink("History") { UrgeHistoryView() }
                    .font(.subheadline.weight(.semibold))
            }
            if urges.isEmpty {
                Text("Nothing logged yet. Every entry, however brief, helps you spot patterns.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(urges.prefix(4)) { urge in
                    UrgeRow(urge: urge)
                }
            }
        }
        .card()
    }
}

/// One-line summary of a logged urge.
struct UrgeRow: View {
    let urge: UrgeEvent

    var body: some View {
        HStack(spacing: 12) {
            Text("\(urge.intensity)")
                .font(.headline.monospacedDigit())
                .fontDesign(.rounded)
                .foregroundStyle(Theme.intensityColor(urge.intensity))
                .frame(width: 36, height: 36)
                .background(Theme.intensityColor(urge.intensity).opacity(0.15), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(urge.trigger.title)
                    .font(.subheadline.weight(.medium))
                Text(urge.timestamp.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Label(urge.outcome.shortTitle, systemImage: urge.outcome.symbol)
                .font(.caption)
                .foregroundStyle(.secondary)
                .labelStyle(.titleAndIcon)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Quick list of alternative actions without starting a full session.
struct AlternativesSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(CopingAction.alternatives) { action in
                HStack(alignment: .top, spacing: 14) {
                    IconBadge(symbol: action.symbol, tint: Theme.lavender)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(action.title).font(.headline)
                        Text(action.howTo).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
                .listRowBackground(Theme.surface)
                .accessibilityElement(children: .combine)
            }
            .listScreenStyle()
            .navigationTitle("Do something else")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    UrgeHubView()
        .previewEnvironment()
}
