import SwiftData
import SwiftUI

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router

    @Query(sort: \UrgeEvent.timestamp, order: .reverse) private var urges: [UrgeEvent]
    @Query(sort: \DailyCheckIn.day, order: .reverse) private var checkIns: [DailyCheckIn]
    @Query(sort: \ReflectionEntry.createdAt, order: .reverse) private var reflections: [ReflectionEntry]
    @Query(sort: \NightRoutineLog.night, order: .reverse) private var nightLogs: [NightRoutineLog]

    @State private var viewModel = HomeViewModel()
    @State private var sheet: HomeSheet?
    @State private var error: AppError?

    enum HomeSheet: String, Identifiable {
        case checkIn
        case setback
        case journal
        var id: String { rawValue }
    }

    var body: some View {
        let state = viewModel.makeState(
            urges: urges,
            checkIns: checkIns,
            reflections: reflections,
            nightLogs: nightLogs,
            settings: settings
        )

        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.spacing) {
                    header

                    StreakHeroCard(state: state, goal: settings.goal, isDiscreet: settings.discreetHome)

                    Button {
                        router.startUrgeSession()
                    } label: {
                        Label("Manage an urge", systemImage: "water.waves")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .accessibilityHint("Opens a guided exercise to help you ride out an urge")

                    ProgressBeyondStreakCard(state: state, isDiscreet: settings.discreetHome)

                    DailyChecklistCard(
                        items: settings.enabledChecklistItems,
                        completed: state.completedChecklistIDs,
                        toggle: toggleChecklist,
                        openCheckIn: { sheet = .checkIn }
                    )

                    RecentUrgesCard(days: state.recentDays, lastUrge: state.lastUrge)

                    SleepStatusCard(state: state) {
                        router.selectedTab = .night
                    }

                    MessageCard(message: state.message)

                    QuickActionsGrid(sheet: $sheet)
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .screenBackground()
            .navigationTitle("Today")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Daily check-in", systemImage: "checklist") { sheet = .checkIn }
                        Button("Reflect on a setback", systemImage: "arrow.uturn.forward") { sheet = .setback }
                        Button("Journal entry", systemImage: "square.and.pencil") { sheet = .journal }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .symbolRenderingMode(.hierarchical)
                    }
                    .accessibilityLabel("Log")
                }
            }
            .sheet(item: $sheet) { sheet in
                switch sheet {
                case .checkIn: CheckInView()
                case .setback: SetbackFlowView()
                case .journal: JournalEditorView()
                }
            }
            .errorAlert($error)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(Date.now, format: .dateTime.weekday(.wide).month().day())
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(viewModel.greeting())
                .font(.largeTitle.weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
        .accessibilityElement(children: .combine)
    }

    private func toggleChecklist(_ id: String) {
        do {
            try viewModel.toggleChecklistItem(id, context: modelContext)
        } catch {
            self.error = AppError(error, action: "Updating the checklist")
        }
    }
}

#Preview {
    HomeView()
        .previewEnvironment()
}
