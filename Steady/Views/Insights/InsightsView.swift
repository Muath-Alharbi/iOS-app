import Charts
import SwiftData
import SwiftUI

struct InsightsView: View {
    @Environment(AppSettings.self) private var settings
    @Query(sort: \UrgeEvent.timestamp) private var urges: [UrgeEvent]
    @Query(sort: \DailyCheckIn.day) private var checkIns: [DailyCheckIn]
    @Query private var reflections: [ReflectionEntry]

    @State private var viewModel = InsightsViewModel()

    var body: some View {
        let state = viewModel.makeState(urges: urges, checkIns: checkIns, reflections: reflections, goal: settings.goal)

        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.spacing) {
                    Picker("Range", selection: $viewModel.range) {
                        ForEach(InsightsRange.allCases) { range in
                            Text(range.title).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)

                    if !state.hasAnyData {
                        ContentUnavailableView(
                            "Insights grow with your logs",
                            systemImage: "chart.xyaxis.line",
                            description: Text("Log urges and daily check-ins. After about a week, patterns from your own data will appear here.")
                        )
                        .padding(.top, 40)
                    } else {
                        SummaryGrid(summary: state.summary, range: state.range)
                        UrgesChartCard(daily: state.daily, range: state.range)
                        IntensityChartCard(daily: state.daily, range: state.range)
                        TriggersChartCard(triggers: state.triggers)
                        TimeOfDayChartCard(buckets: state.timeOfDay)
                        SleepChartCard(points: state.sleepPoints, series: state.sleepSeries, range: state.range)
                        PatternsSection(insights: state.insights, patternDays: state.range.patternDays)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
                .animation(.smooth, value: viewModel.range)
            }
            .screenBackground()
            .navigationTitle("Insights")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink {
                        LogHistoryView()
                    } label: {
                        Label("History", systemImage: "list.bullet.rectangle")
                    }
                }
            }
        }
    }
}

// MARK: - Summary

struct SummaryGrid: View {
    let summary: PeriodSummary
    let range: InsightsRange

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Summary", subtitle: "Last \(range.days) days")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                StatTile(value: "\(summary.urgeCount)", label: "urges logged", tint: Theme.accent)
                StatTile(value: summary.navigatedRate.map(Stats.percent) ?? "–", label: "let pass", tint: Theme.lavender)
                StatTile(value: summary.averageIntensity.map(Stats.oneDecimal) ?? "–", label: "avg intensity", tint: Theme.amber)
                StatTile(value: summary.averageSleepHours.map { "\(Stats.oneDecimal($0))h" } ?? "–", label: "avg sleep", tint: Theme.night)
                StatTile(value: "\(summary.exerciseDays)", label: "active days", tint: Theme.accent)
                StatTile(value: summary.averageStress.map(Stats.oneDecimal) ?? "–", label: "avg stress", tint: Theme.rose)
                StatTile(value: "\(summary.copingUses)", label: "coping skills used", tint: Theme.lavender)
                StatTile(value: "\(summary.checkInDays)", label: "check-in days", tint: Theme.night)
                StatTile(value: "\(summary.setbackDays)", label: "setback days", tint: Theme.amber)
            }
            if summary.incidentalDays > 0 {
                Label("You closed explicit content on \(summary.incidentalDays) day\(summary.incidentalDays == 1 ? "" : "s"). That's a skill in action.", systemImage: "eye.slash")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .card()
    }
}

// MARK: - Charts

private func dayLabelFormat(for range: InsightsRange) -> Date.FormatStyle {
    range == .week
        ? Date.FormatStyle().weekday(.abbreviated)
        : Date.FormatStyle().month(.abbreviated).day()
}

private func dayAxisStride(for range: InsightsRange) -> Int {
    switch range {
    case .week: 1
    case .month: 7
    case .quarter: 21
    }
}

struct UrgesChartCard: View {
    let daily: [DailyUrgeStat]
    let range: InsightsRange

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Urges per day", subtitle: "Let pass vs. other outcomes")
            Chart(daily) { day in
                BarMark(x: .value("Day", day.day, unit: .day), y: .value("Count", day.navigated))
                    .foregroundStyle(by: .value("Outcome", "Let pass"))
                BarMark(x: .value("Day", day.day, unit: .day), y: .value("Count", day.count - day.navigated))
                    .foregroundStyle(by: .value("Outcome", "Other"))
            }
            .chartForegroundStyleScale(["Let pass": Theme.accent, "Other": Theme.lavender.opacity(0.55)])
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: dayAxisStride(for: range))) { _ in
                    AxisGridLine().foregroundStyle(Theme.stroke)
                    AxisValueLabel(format: dayLabelFormat(for: range))
                }
            }
            .chartYAxis {
                AxisMarks { _ in
                    AxisGridLine().foregroundStyle(Theme.stroke)
                    AxisValueLabel()
                }
            }
            .chartLegend(position: .bottom, alignment: .leading)
            .frame(height: 180)
            .accessibilityLabel("Urges per day, split by outcome")
        }
        .card()
    }
}

struct IntensityChartCard: View {
    let daily: [DailyUrgeStat]
    let range: InsightsRange

    var body: some View {
        let points = daily.compactMap { day in day.averageIntensity.map { DailyValue(day: day.day, value: $0) } }
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Average intensity", subtitle: "On days with urges")
            if points.count < 2 {
                Text("Log a few more urges to see the trend.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Chart {
                    ForEach(points) { point in
                        AreaMark(x: .value("Day", point.day, unit: .day), y: .value("Intensity", point.value))
                            .foregroundStyle(LinearGradient(colors: [Theme.lavender.opacity(0.35), .clear], startPoint: .top, endPoint: .bottom))
                            .interpolationMethod(.catmullRom)
                        LineMark(x: .value("Day", point.day, unit: .day), y: .value("Intensity", point.value))
                            .foregroundStyle(Theme.lavender)
                            .interpolationMethod(.catmullRom)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        PointMark(x: .value("Day", point.day, unit: .day), y: .value("Intensity", point.value))
                            .foregroundStyle(Theme.intensityColor(Int(point.value.rounded())))
                            .symbolSize(30)
                    }
                }
                .chartYScale(domain: 0...10)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: dayAxisStride(for: range))) { _ in
                        AxisGridLine().foregroundStyle(Theme.stroke)
                        AxisValueLabel(format: dayLabelFormat(for: range))
                    }
                }
                .chartYAxis {
                    AxisMarks(values: [0, 5, 10]) { _ in
                        AxisGridLine().foregroundStyle(Theme.stroke)
                        AxisValueLabel()
                    }
                }
                .frame(height: 170)
                .accessibilityLabel("Average urge intensity over time")
            }
        }
        .card()
    }
}

struct TriggersChartCard: View {
    let triggers: [TriggerCount]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Triggers")
            if triggers.isEmpty {
                Text("No urges in this period.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Chart(triggers) { item in
                    BarMark(x: .value("Count", item.count), y: .value("Trigger", item.trigger.title))
                        .foregroundStyle(Theme.accent.gradient)
                        .cornerRadius(5)
                        .annotation(position: .trailing) {
                            Text("\(item.count)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                }
                .chartXAxis(.hidden)
                .frame(height: CGFloat(triggers.count) * 34 + 10)
                .accessibilityLabel("Urges by trigger")
            }
        }
        .card()
    }
}

struct TimeOfDayChartCard: View {
    let buckets: [TimeBucketCount]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Time of day")
            if buckets.allSatisfy({ $0.count == 0 }) {
                Text("No urges in this period.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Chart(buckets) { bucket in
                    BarMark(x: .value("Time", bucket.bucket.title), y: .value("Count", bucket.count))
                        .foregroundStyle(bucket.bucket == .lateNight || bucket.bucket == .evening ? Theme.night.gradient : Theme.amber.gradient)
                        .cornerRadius(6)
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine().foregroundStyle(Theme.stroke)
                        AxisValueLabel()
                    }
                }
                .frame(height: 150)
                .accessibilityLabel("Urges by time of day")
            }
        }
        .card()
    }
}

struct SleepChartCard: View {
    let points: [SleepIntensityPoint]
    let series: [DailyValue]
    let range: InsightsRange

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Sleep", subtitle: "Hours logged in check-ins")
            if series.isEmpty {
                Text("Add last night's sleep to your daily check-in to see this chart.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Chart {
                    RuleMark(y: .value("Recommended", 7))
                        .foregroundStyle(Theme.accent.opacity(0.5))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        .annotation(position: .top, alignment: .leading) {
                            Text("7 h").font(.caption2).foregroundStyle(.secondary)
                        }
                    ForEach(series) { item in
                        BarMark(x: .value("Day", item.day, unit: .day), y: .value("Hours", item.value))
                            .foregroundStyle(Theme.night.gradient)
                            .cornerRadius(4)
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: dayAxisStride(for: range))) { _ in
                        AxisValueLabel(format: dayLabelFormat(for: range))
                    }
                }
                .frame(height: 140)
                .accessibilityLabel("Hours of sleep per night")
            }

            if points.count >= 3 {
                Divider()
                Text("Sleep vs. urge intensity")
                    .font(.subheadline.weight(.semibold))
                Chart(points) { point in
                    PointMark(x: .value("Sleep (h)", point.sleepHours), y: .value("Avg intensity", point.averageIntensity))
                        .foregroundStyle(Theme.lavender)
                        .symbolSize(60)
                }
                .chartXScale(domain: .automatic(includesZero: false))
                .chartYScale(domain: 0...10)
                .chartXAxisLabel("Hours slept")
                .chartYAxisLabel("Intensity")
                .frame(height: 170)
                .accessibilityLabel("Scatter plot of sleep hours against average urge intensity")
                Text("Each dot is a day. Patterns here show association, not cause and effect.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .card()
    }
}

// MARK: - Patterns

struct PatternsSection: View {
    let insights: [Insight]
    let patternDays: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Patterns", subtitle: "From your logs, last \(patternDays) days")
            ForEach(insights) { insight in
                InsightCard(insight: insight)
            }
            Label("These are patterns in your own entries. Correlations don't prove that one thing causes another, and your experience matters more than any number.", systemImage: "info.circle")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
        }
    }
}

struct InsightCard: View {
    let insight: Insight

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                IconBadge(symbol: insight.symbol, tint: Theme.lavender, size: 34)
                Text(insight.title)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(insight.detail)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            if let suggestion = insight.suggestion {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "lightbulb")
                        .foregroundStyle(Theme.amber)
                        .accessibilityHidden(true)
                    Text(suggestion)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .background(Theme.surfaceRaised.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            HStack(spacing: 6) {
                Text(insight.basis)
                if insight.isCorrelational {
                    Text("· Correlation")
                }
            }
            .font(.caption2)
            .foregroundStyle(.tertiary)
        }
        .card()
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    InsightsView()
        .previewEnvironment()
}
