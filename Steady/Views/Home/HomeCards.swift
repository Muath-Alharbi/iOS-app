import Charts
import SwiftUI

/// Current streak with a discreet ring toward the personal milestone, plus history that
/// never resets.
struct StreakHeroCard: View {
    let state: DashboardState
    let goal: GoalConfiguration
    let isDiscreet: Bool

    var body: some View {
        HStack(spacing: 20) {
            ZStack {
                ProgressRing(progress: state.goalProgress, lineWidth: 11)
                VStack(spacing: 0) {
                    Text("\(state.streak.current)")
                        .font(.system(size: 34, weight: .semibold, design: .rounded))
                        .contentTransition(.numericText(value: Double(state.streak.current)))
                    Text(state.streak.current == 1 ? "day" : "days")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .discreet(isDiscreet)
            }
            .frame(width: 112, height: 112)

            VStack(alignment: .leading, spacing: 10) {
                Text("Current run")
                    .font(.headline)
                Text(goal.summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                HStack(spacing: 16) {
                    metric("\(state.streak.alignedDays)", "aligned days")
                    metric("\(state.streak.longest)", "longest run")
                }
                .discreet(isDiscreet)
                Text("Milestone: \(state.targetDays) days")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Spacer(minLength: 0)
        }
        .card()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isDiscreet ? "Progress, hidden" : "Current run \(state.streak.current) days. \(state.streak.alignedDays) aligned days in total. Longest run \(state.streak.longest) days. Milestone \(state.targetDays) days.")
    }

    private func metric(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value)
                .font(.title3.weight(.semibold))
                .fontDesign(.rounded)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

/// Broader measures so the streak is never the only signal of progress.
struct ProgressBeyondStreakCard: View {
    let state: DashboardState
    let isDiscreet: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader("Progress beyond the streak", subtitle: "Last 7 days")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                StatTile(
                    value: "\(state.weekAligned.aligned)/\(max(state.weekAligned.total, 1))",
                    label: "days aligned with your goal",
                    symbol: "checkmark.seal",
                    tint: Theme.accent
                )
                StatTile(
                    value: state.weekSummary.urgeCount == 0 ? "–" : "\(state.weekSummary.navigatedCount)/\(state.weekSummary.urgeCount)",
                    label: "urges you let pass",
                    symbol: "water.waves",
                    tint: Theme.lavender
                )
                StatTile(
                    value: intensityValue,
                    label: intensityLabel,
                    symbol: "waveform",
                    tint: Theme.amber
                )
                StatTile(
                    value: "\(state.weekSummary.copingUses)",
                    label: "coping skills used · \(state.routineNightsThisWeek) wind-down nights",
                    symbol: "lifepreserver",
                    tint: Theme.night
                )
            }
            .discreet(isDiscreet)
        }
        .card()
    }

    private var intensityValue: String {
        guard let average = state.weekSummary.averageIntensity else { return "–" }
        return Stats.oneDecimal(average)
    }

    private var intensityLabel: String {
        guard let improvement = state.intensityImprovement else { return "average urge intensity" }
        if improvement >= 0.5 { return "avg intensity · \(Stats.oneDecimal(improvement)) lower than last week" }
        if improvement <= -0.5 { return "avg intensity · a bit higher than last week" }
        return "avg intensity · similar to last week"
    }
}

struct DailyChecklistCard: View {
    let items: [ChecklistItem]
    let completed: Set<String>
    let toggle: (String) -> Void
    let openCheckIn: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Today's checklist", subtitle: "\(completedCount) of \(items.count) done") {
                Button("Check in", action: openCheckIn)
                    .font(.subheadline.weight(.semibold))
            }
            if items.isEmpty {
                Text("Add checklist items in Settings.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(items) { item in
                let isDone = completed.contains(item.id)
                Button {
                    toggle(item.id)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(isDone ? Theme.accent : Color.secondary)
                            .contentTransition(.symbolEffect(.replace))
                        Image(systemName: item.symbol)
                            .foregroundStyle(.secondary)
                            .frame(width: 22)
                        Text(item.title)
                            .strikethrough(isDone, color: .secondary)
                            .foregroundStyle(isDone ? .secondary : .primary)
                            .multilineTextAlignment(.leading)
                        Spacer()
                    }
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.success, trigger: isDone) { _, newValue in newValue }
                .accessibilityLabel(item.title)
                .accessibilityValue(isDone ? "Done" : "Not done")
                .accessibilityAddTraits(.isToggle)
            }
        }
        .card()
    }

    private var completedCount: Int {
        items.filter { completed.contains($0.id) }.count
    }
}

struct RecentUrgesCard: View {
    let days: [DailyUrgeStat]
    let lastUrge: UrgeSnapshot?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Recent urge intensity", subtitle: subtitle)
            if days.allSatisfy({ $0.count == 0 }) {
                Text("No urges logged this week. When one shows up, \"Manage an urge\" will guide you through it.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Chart(days) { day in
                    if let intensity = day.averageIntensity {
                        BarMark(
                            x: .value("Day", day.day, unit: .day),
                            y: .value("Average intensity", intensity),
                            width: .ratio(0.5)
                        )
                        .foregroundStyle(Theme.intensityColor(Int(intensity.rounded())).gradient)
                        .cornerRadius(6)
                    }
                }
                .chartYScale(domain: 0...10)
                .chartYAxis {
                    AxisMarks(values: [0, 5, 10]) { _ in
                        AxisGridLine().foregroundStyle(Theme.stroke)
                        AxisValueLabel()
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day)) { _ in
                        AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                    }
                }
                .frame(height: 120)
                .accessibilityLabel("Average urge intensity per day for the last 7 days")
            }
        }
        .card()
    }

    private var subtitle: String {
        guard let lastUrge else { return "Last 7 days" }
        let relative = lastUrge.timestamp.formatted(.relative(presentation: .named))
        return "Last: \(lastUrge.intensity)/10 · \(relative)"
    }
}

struct SleepStatusCard: View {
    let state: DashboardState
    let openNight: () -> Void

    var body: some View {
        Button(action: openNight) {
            HStack(spacing: 16) {
                ZStack {
                    ProgressRing(
                        progress: state.tonightTotal == 0 ? 0 : Double(state.tonightCompleted) / Double(state.tonightTotal),
                        lineWidth: 6,
                        tint: AnyShapeStyle(Theme.night)
                    )
                    Image(systemName: "moon.stars.fill")
                        .foregroundStyle(Theme.night)
                }
                .frame(width: 52, height: 52)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Sleep routine")
                        .font(.headline)
                    Text("Tonight: \(state.tonightCompleted) of \(state.tonightTotal) steps · bed at \(state.bedtime.formatted(date: .omitted, time: .shortened))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(sleepLine)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .card()
        }
        .buttonStyle(PressableStyle())
        .accessibilityHint("Opens the night routine")
    }

    private var sleepLine: String {
        var parts: [String] = []
        if let sleep = state.lastNightSleep {
            parts.append("Last night: \(Stats.oneDecimal(sleep)) h")
        } else {
            parts.append("Log last night's sleep in your check-in")
        }
        parts.append("\(state.routineNightsThisWeek) routine nights this week")
        return parts.joined(separator: " · ")
    }
}

struct MessageCard: View {
    let message: MotivationLibrary.Message

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(message.theme.uppercased())
                .font(.caption2.weight(.semibold))
                .tracking(1.2)
                .foregroundStyle(Theme.accent)
            Text(message.text)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                    .fill(Theme.surface)
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                    .fill(Theme.accentGradient)
                    .opacity(0.12)
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                .strokeBorder(Theme.stroke, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }
}

struct QuickActionsGrid: View {
    @Binding var sheet: HomeView.HomeSheet?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Tools")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                Button { sheet = .checkIn } label: {
                    tile("Check in", "checklist", Theme.accent)
                }
                .buttonStyle(PressableStyle())

                NavigationLink { PlansListView() } label: {
                    tile("If–Then plans", "arrow.branch", Theme.lavender)
                }
                .buttonStyle(PressableStyle())

                NavigationLink { ReflectionListView() } label: {
                    tile("Reflections", "book.closed", Theme.amber)
                }
                .buttonStyle(PressableStyle())

                NavigationLink { LearnLibraryView() } label: {
                    tile("Learn", "graduationcap", Theme.night)
                }
                .buttonStyle(PressableStyle())
            }
        }
    }

    private func tile(_ title: String, _ symbol: String, _ tint: Color) -> some View {
        HStack(spacing: 12) {
            IconBadge(symbol: symbol, tint: tint, size: 36)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.stroke, lineWidth: 1)
        }
    }
}
