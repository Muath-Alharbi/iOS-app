import SwiftData
import SwiftUI

struct NightRoutineView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Query(sort: \NightRoutineLog.night, order: .reverse) private var logs: [NightRoutineLog]

    @State private var viewModel = NightRoutineViewModel()
    @State private var showSleepMode = false
    @State private var showEditor = false
    @State private var error: AppError?

    var body: some View {
        NavigationStack {
            TimelineView(.everyMinute) { context in
                let now = context.date
                let tonight = viewModel.evening(for: now)
                let log = logs.first { Calendar.current.isDate($0.night, inSameDayAs: tonight) }
                let schedule = viewModel.schedule(settings: settings, log: log, now: now)
                let completed = schedule.filter { $0.status == .done }.count

                ScrollView {
                    VStack(spacing: Theme.spacing) {
                        header(now: now, completed: completed, total: schedule.count)
                        timeline(schedule)
                        sleepModeCard
                        weekCard(now: now)
                        tipsCard
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 24)
                }
            }
            .screenBackground()
            .navigationTitle("Night Routine")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Customize") { showEditor = true }
                }
            }
            .sheet(isPresented: $showEditor) {
                RoutineEditorView()
            }
            .fullScreenCover(isPresented: $showSleepMode) {
                SleepModeView {
                    showSleepMode = false
                    // Let the full-screen cover finish dismissing before presenting the session.
                    Task {
                        try? await Task.sleep(for: .milliseconds(500))
                        router.startUrgeSession()
                    }
                }
            }
            .errorAlert($error)
        }
    }

    private func header(now: Date, completed: Int, total: Int) -> some View {
        HStack(spacing: 18) {
            ZStack {
                ProgressRing(progress: total == 0 ? 0 : Double(completed) / Double(total), lineWidth: 10, tint: AnyShapeStyle(Theme.night))
                VStack(spacing: 0) {
                    Text("\(completed)/\(total)")
                        .font(.title3.weight(.semibold))
                        .fontDesign(.rounded)
                        .contentTransition(.numericText())
                    Text("steps").font(.caption2).foregroundStyle(.secondary)
                }
            }
            .frame(width: 88, height: 88)
            VStack(alignment: .leading, spacing: 6) {
                Text("Bedtime \(viewModel.bedtime(settings: settings, now: now).formatted(date: .omitted, time: .shortened))")
                    .font(.title3.weight(.semibold))
                Text(viewModel.statusLine(settings: settings, now: now))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .card()
        .accessibilityElement(children: .combine)
    }

    private func timeline(_ schedule: [ScheduledRoutineStep]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeader("Tonight")
                .padding(.bottom, 12)
            if schedule.isEmpty {
                Text("All steps are turned off. Tap Customize to choose your routine.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(Array(schedule.enumerated()), id: \.element.id) { index, item in
                RoutineStepRow(item: item, isLast: index == schedule.count - 1) {
                    toggle(item.step)
                }
            }
        }
        .card()
    }

    private var sleepModeCard: some View {
        Button {
            enterSleepMode()
        } label: {
            HStack(spacing: 16) {
                Image(systemName: "moon.zzz.fill")
                    .font(.title)
                    .foregroundStyle(Theme.night)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Calm sleep screen")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("A dim, quiet screen with slow breathing for bedtime.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.nightGradient, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous).strokeBorder(Theme.stroke, lineWidth: 1)
            }
            .environment(\.colorScheme, .dark)
        }
        .buttonStyle(PressableStyle())
    }

    private func weekCard(now: Date) -> some View {
        let nights = viewModel.recentNights(logs: logs, settings: settings, now: now)
        return VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Last 7 evenings")
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(nights) { night in
                    VStack(spacing: 6) {
                        ZStack(alignment: .bottom) {
                            Capsule().fill(Theme.surfaceRaised).frame(height: 60)
                            Capsule()
                                .fill(Theme.night.gradient)
                                .frame(height: max(6, 60 * night.fraction))
                        }
                        .frame(maxWidth: .infinity)
                        Text(night.night.formatted(.dateTime.weekday(.narrow)))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(night.night.formatted(.dateTime.weekday(.wide)))
                    .accessibilityValue("\(Int(night.fraction * 100)) percent of routine")
                }
            }
        }
        .card()
    }

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("Why evenings matter")
            Text("Tiredness, being alone, and a phone in bed are common ingredients for late-night urges. A consistent routine creates new cues for sleep instead.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            NavigationLink {
                if let article = LearnLibrary.article(id: "sleep") {
                    ArticleView(article: article)
                }
            } label: {
                Label("Sleep and self-regulation", systemImage: "book")
                    .font(.subheadline.weight(.semibold))
            }
        }
        .card()
    }

    private func toggle(_ step: RoutineStep) {
        do {
            try viewModel.toggle(step, context: modelContext, now: .now)
        } catch {
            self.error = AppError(error, action: "Updating your routine")
        }
    }

    private func enterSleepMode() {
        do {
            try viewModel.enterSleepMode(context: modelContext, settings: settings, now: .now)
        } catch {
            self.error = AppError(error, action: "Updating your routine")
        }
        showSleepMode = true
    }
}

struct RoutineStepRow: View {
    let item: ScheduledRoutineStep
    let isLast: Bool
    let toggle: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                Button(action: toggle) {
                    Image(systemName: item.status == .done ? "checkmark.circle.fill" : item.step.symbol)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(iconColor)
                        .frame(width: 40, height: 40)
                        .background(iconColor.opacity(0.15), in: Circle())
                        .overlay {
                            if item.status == .now {
                                Circle().strokeBorder(Theme.night, lineWidth: 2)
                            }
                        }
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.success, trigger: item.status == .done) { _, done in done }
                if !isLast {
                    Rectangle()
                        .fill(Theme.stroke)
                        .frame(width: 2)
                        .frame(minHeight: 28)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(item.step.title)
                        .font(.headline)
                        .strikethrough(item.status == .done, color: .secondary)
                    if item.status == .now {
                        Text("Now")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Theme.night.opacity(0.2), in: Capsule())
                            .foregroundStyle(Theme.night)
                    }
                }
                Text("\(item.time.formatted(date: .omitted, time: .shortened)) · \(item.step.minutesBefore == 0 ? "at bedtime" : "\(item.step.minutesBefore) min before")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !item.step.detail.isEmpty {
                    Text(item.step.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.bottom, isLast ? 0 : 14)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(item.status == .done ? "Done" : "Not done")
        .accessibilityAction(named: item.status == .done ? "Mark not done" : "Mark done", toggle)
    }

    private var iconColor: Color {
        switch item.status {
        case .done: Theme.accent
        case .now: Theme.night
        case .upcoming: .secondary
        case .missed: Theme.amber
        }
    }
}

#Preview {
    NightRoutineView()
        .previewEnvironment()
}
