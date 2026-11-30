import Foundation
import Observation

enum InsightsRange: String, CaseIterable, Identifiable {
    case week
    case month
    case quarter

    var id: String { rawValue }

    var days: Int {
        switch self {
        case .week: 7
        case .month: 30
        case .quarter: 90
        }
    }

    var title: String {
        switch self {
        case .week: "Week"
        case .month: "Month"
        case .quarter: "3 Months"
        }
    }

    /// Pattern detection needs more data than a single week holds.
    var patternDays: Int { max(days, 30) }
}

struct InsightsState {
    var range: InsightsRange
    var summary: PeriodSummary
    var daily: [DailyUrgeStat]
    var triggers: [TriggerCount]
    var timeOfDay: [TimeBucketCount]
    var sleepPoints: [SleepIntensityPoint]
    var sleepSeries: [DailyValue]
    var insights: [Insight]
    var hasAnyData: Bool
}

@MainActor
@Observable
final class InsightsViewModel {
    var range: InsightsRange = .week
    var calendar: Calendar = .current

    func makeState(
        urges: [UrgeEvent],
        checkIns: [DailyCheckIn],
        reflections: [ReflectionEntry],
        goal: GoalConfiguration,
        now: Date = .now
    ) -> InsightsState {
        let urgeSnapshots = urges.map(\.snapshot)
        let checkInSnapshots = checkIns.map(\.snapshot)
        let setbacks = reflections.compactMap(\.setbackSnapshot)
        let setbackDays = StreakCalculator.setbackDays(checkIns: checkInSnapshots, setbacks: setbacks, goal: goal, calendar: calendar)

        let interval = DateRange.lastDays(range.days, endingAt: now, calendar: calendar)
        let periodUrges = urgeSnapshots.filter { DateRange.contains(interval, $0.timestamp) }
        let periodCheckIns = checkInSnapshots.filter { DateRange.contains(interval, $0.day) }

        let patternInterval = DateRange.lastDays(range.patternDays, endingAt: now, calendar: calendar)
        let insights = TriggerAnalysisEngine.insights(from: AnalysisInput(
            urges: urgeSnapshots,
            checkIns: checkInSnapshots,
            setbacks: setbacks,
            interval: patternInterval,
            now: now,
            calendar: calendar
        ))

        return InsightsState(
            range: range,
            summary: PeriodAnalytics.summary(interval: interval, urges: urgeSnapshots, checkIns: checkInSnapshots, setbackDays: setbackDays, calendar: calendar),
            daily: PeriodAnalytics.dailyStats(interval: interval, urges: urgeSnapshots, calendar: calendar),
            triggers: PeriodAnalytics.triggerCounts(periodUrges),
            timeOfDay: PeriodAnalytics.timeOfDayCounts(periodUrges, calendar: calendar),
            sleepPoints: PeriodAnalytics.sleepIntensityPoints(urges: periodUrges, checkIns: periodCheckIns, calendar: calendar),
            sleepSeries: PeriodAnalytics.dailySleep(interval: interval, checkIns: checkInSnapshots, calendar: calendar),
            insights: insights,
            hasAnyData: !urges.isEmpty || !checkIns.isEmpty
        )
    }
}
