import Foundation
import Observation
import SwiftData

/// Everything the Home dashboard shows, computed from raw records.
struct DashboardState {
    var streak: StreakSummary
    var targetDays: Int
    var weekAligned: (aligned: Int, total: Int)
    var monthAligned: (aligned: Int, total: Int)
    var weekSummary: PeriodSummary
    var previousWeekIntensity: Double?
    var recentDays: [DailyUrgeStat]
    var lastUrge: UrgeSnapshot?
    var lastNightSleep: Double?
    var routineNightsThisWeek: Int
    var tonightCompleted: Int
    var tonightTotal: Int
    var bedtime: Date
    var completedChecklistIDs: Set<String>
    var message: MotivationLibrary.Message

    var goalProgress: Double {
        guard targetDays > 0 else { return 0 }
        return min(1, Double(streak.current) / Double(targetDays))
    }

    /// Positive when this week felt easier than the week before.
    var intensityImprovement: Double? {
        guard let current = weekSummary.averageIntensity, let previous = previousWeekIntensity else { return nil }
        return previous - current
    }
}

@MainActor
@Observable
final class HomeViewModel {
    var calendar: Calendar = .current

    func greeting(now: Date = .now) -> String {
        switch calendar.component(.hour, from: now) {
        case 5..<12: "Good morning"
        case 12..<17: "Good afternoon"
        case 17..<22: "Good evening"
        default: "Hello"
        }
    }

    func makeState(
        urges: [UrgeEvent],
        checkIns: [DailyCheckIn],
        reflections: [ReflectionEntry],
        nightLogs: [NightRoutineLog],
        settings: AppSettings,
        now: Date = .now
    ) -> DashboardState {
        let urgeSnapshots = urges.map(\.snapshot)
        let checkInSnapshots = checkIns.map(\.snapshot)
        let setbackDays = Derived.setbackDays(checkIns: checkIns, reflections: reflections, goal: settings.goal, calendar: calendar)

        let streak = StreakCalculator.summarize(
            startDate: settings.journeyStartDate,
            setbackDays: setbackDays,
            today: now,
            calendar: calendar
        )
        let week = DateRange.lastDays(7, endingAt: now, calendar: calendar)
        let previousWeekStart = calendar.date(byAdding: .day, value: -7, to: week.start) ?? week.start
        let previousWeek = DateInterval(start: previousWeekStart, end: week.start)

        let weekSummary = PeriodAnalytics.summary(
            interval: week,
            urges: urgeSnapshots,
            checkIns: checkInSnapshots,
            setbackDays: setbackDays,
            calendar: calendar
        )
        let previousIntensity = Stats.mean(
            urgeSnapshots.filter { DateRange.contains(previousWeek, $0.timestamp) }.map(\.intensity)
        )

        let today = calendar.startOfDay(for: now)
        let todayCheckIn = checkIns.first { calendar.isDate($0.day, inSameDayAs: today) }
        let tonight = Derived.eveningDay(for: now, calendar: calendar)
        let tonightLog = nightLogs.first { calendar.isDate($0.night, inSameDayAs: tonight) }
        let activeSteps = settings.activeRoutineSteps
        let activeStepIDs = Set(activeSteps.map(\.id))
        let routineNights = nightLogs.filter { log in
            DateRange.contains(week, log.night) && (log.enteredSleepMode || log.completedStepIDs.count >= max(1, activeSteps.count / 2))
        }.count

        return DashboardState(
            streak: streak,
            targetDays: settings.goal.targetDays,
            weekAligned: StreakCalculator.alignedDays(inLast: 7, startDate: settings.journeyStartDate, setbackDays: setbackDays, today: now, calendar: calendar),
            monthAligned: StreakCalculator.alignedDays(inLast: 30, startDate: settings.journeyStartDate, setbackDays: setbackDays, today: now, calendar: calendar),
            weekSummary: weekSummary,
            previousWeekIntensity: previousIntensity,
            recentDays: PeriodAnalytics.dailyStats(interval: week, urges: urgeSnapshots, calendar: calendar),
            lastUrge: urgeSnapshots.max { $0.timestamp < $1.timestamp },
            lastNightSleep: todayCheckIn?.sleepHours,
            routineNightsThisWeek: routineNights,
            tonightCompleted: tonightLog.map { Set($0.completedStepIDs).intersection(activeStepIDs).count } ?? 0,
            tonightTotal: activeSteps.count,
            bedtime: ClockTime.date(fromMinutes: settings.bedtimeMinutes, on: tonight, calendar: calendar),
            completedChecklistIDs: Set(todayCheckIn?.completedChecklistIDs ?? []),
            message: MotivationLibrary.message(for: now, calendar: calendar)
        )
    }

    func toggleChecklistItem(_ id: String, context: ModelContext, now: Date = .now) throws {
        let store = RecordStore(context: context, calendar: calendar)
        let checkIn = try store.checkIn(for: now)
        if let index = checkIn.completedChecklistIDs.firstIndex(of: id) {
            checkIn.completedChecklistIDs.remove(at: index)
        } else {
            checkIn.completedChecklistIDs.append(id)
        }
        checkIn.updatedAt = .now
        try store.save()
    }
}
