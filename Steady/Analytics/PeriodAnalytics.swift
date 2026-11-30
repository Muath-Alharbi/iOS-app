import Foundation

struct PeriodSummary: Equatable, Sendable {
    var urgeCount = 0
    var navigatedCount = 0
    var averageIntensity: Double?
    var averageSleepHours: Double?
    var exerciseDays = 0
    var averageStress: Double?
    var copingUses = 0
    var viewedDays = 0
    var incidentalDays = 0
    var setbackDays = 0
    var checkInDays = 0

    var navigatedRate: Double? {
        urgeCount > 0 ? Double(navigatedCount) / Double(urgeCount) : nil
    }
}

struct DailyUrgeStat: Identifiable, Hashable, Sendable {
    var day: Date
    var count: Int
    var navigated: Int
    var averageIntensity: Double?
    var id: Date { day }
}

struct TriggerCount: Identifiable, Hashable, Sendable {
    var trigger: UrgeTrigger
    var count: Int
    var id: UrgeTrigger { trigger }
}

struct TimeBucketCount: Identifiable, Hashable, Sendable {
    var bucket: TimeOfDayBucket
    var count: Int
    var id: TimeOfDayBucket { bucket }
}

struct SleepIntensityPoint: Identifiable, Hashable, Sendable {
    var day: Date
    var sleepHours: Double
    var averageIntensity: Double
    var id: Date { day }
}

struct DailyValue: Identifiable, Hashable, Sendable {
    var day: Date
    var value: Double
    var id: Date { day }
}

/// Weekly / monthly aggregation used by the Insights tab and the Home dashboard.
enum PeriodAnalytics {
    static func summary(
        interval: DateInterval,
        urges: [UrgeSnapshot],
        checkIns: [CheckInSnapshot],
        setbackDays: Set<Date>,
        calendar: Calendar
    ) -> PeriodSummary {
        let periodUrges = urges.filter { DateRange.contains(interval, $0.timestamp) }
        let periodCheckIns = checkIns.filter { DateRange.contains(interval, $0.day) }

        var summary = PeriodSummary()
        summary.urgeCount = periodUrges.count
        summary.navigatedCount = periodUrges.filter { $0.outcome == .navigated }.count
        summary.averageIntensity = Stats.mean(periodUrges.map(\.intensity))
        summary.averageSleepHours = Stats.mean(periodCheckIns.compactMap(\.sleepHours))
        summary.exerciseDays = periodCheckIns.filter { ($0.exerciseMinutes ?? 0) >= 10 }.count
        summary.averageStress = Stats.mean(periodCheckIns.compactMap(\.stressLevel))
        summary.copingUses = periodUrges.filter(\.usedCoping).count
            + periodCheckIns.reduce(0) { $0 + $1.copingActions.count }
        summary.viewedDays = periodCheckIns.filter { $0.exposure == .viewed }.count
        summary.incidentalDays = periodCheckIns.filter { $0.exposure == .incidental }.count
        summary.setbackDays = setbackDays.filter { DateRange.contains(interval, $0) }.count
        summary.checkInDays = Set(periodCheckIns.map { calendar.startOfDay(for: $0.day) }).count
        return summary
    }

    /// One entry per day in the interval, including days without urges.
    static func dailyStats(interval: DateInterval, urges: [UrgeSnapshot], calendar: Calendar) -> [DailyUrgeStat] {
        let grouped = Dictionary(grouping: urges.filter { DateRange.contains(interval, $0.timestamp) }) {
            calendar.startOfDay(for: $0.timestamp)
        }
        return DateRange.days(in: interval, calendar: calendar).map { day in
            let dayUrges = grouped[day] ?? []
            return DailyUrgeStat(
                day: day,
                count: dayUrges.count,
                navigated: dayUrges.filter { $0.outcome == .navigated }.count,
                averageIntensity: Stats.mean(dayUrges.map(\.intensity))
            )
        }
    }

    static func triggerCounts(_ urges: [UrgeSnapshot]) -> [TriggerCount] {
        let counts = Dictionary(grouping: urges, by: \.trigger).mapValues(\.count)
        return UrgeTrigger.allCases
            .compactMap { trigger in counts[trigger].map { TriggerCount(trigger: trigger, count: $0) } }
            .sorted { $0.count > $1.count }
    }

    static func timeOfDayCounts(_ urges: [UrgeSnapshot], calendar: Calendar) -> [TimeBucketCount] {
        let counts = Dictionary(grouping: urges) {
            TimeOfDayBucket(hour: calendar.component(.hour, from: $0.timestamp))
        }.mapValues(\.count)
        return TimeOfDayBucket.allCases.map { TimeBucketCount(bucket: $0, count: counts[$0] ?? 0) }
    }

    /// Pairs each check-in's reported sleep with that day's average urge intensity.
    static func sleepIntensityPoints(
        urges: [UrgeSnapshot],
        checkIns: [CheckInSnapshot],
        calendar: Calendar
    ) -> [SleepIntensityPoint] {
        let grouped = Dictionary(grouping: urges) { calendar.startOfDay(for: $0.timestamp) }
        return checkIns.compactMap { checkIn in
            guard let sleep = checkIn.sleepHours else { return nil }
            let day = calendar.startOfDay(for: checkIn.day)
            guard let intensity = Stats.mean((grouped[day] ?? []).map(\.intensity)) else { return nil }
            return SleepIntensityPoint(day: day, sleepHours: sleep, averageIntensity: intensity)
        }
        .sorted { $0.day < $1.day }
    }

    static func dailySleep(interval: DateInterval, checkIns: [CheckInSnapshot], calendar: Calendar) -> [DailyValue] {
        checkIns
            .filter { DateRange.contains(interval, $0.day) }
            .compactMap { checkIn in
                checkIn.sleepHours.map { DailyValue(day: calendar.startOfDay(for: checkIn.day), value: $0) }
            }
            .sorted { $0.day < $1.day }
    }
}
