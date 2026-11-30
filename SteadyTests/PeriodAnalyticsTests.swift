import Foundation
import Testing
@testable import Steady

@Suite("Period analytics")
struct PeriodAnalyticsTests {
    let calendar = TestCalendar.make()
    var now: Date { TestCalendar.now(calendar: calendar) }

    @Test func lastDaysIntervalCoversWholeDays() {
        let interval = DateRange.lastDays(7, endingAt: now, calendar: calendar)
        #expect(interval.start == TestCalendar.day(-6, calendar: calendar))
        #expect(interval.end == TestCalendar.day(1, calendar: calendar))
        #expect(DateRange.days(in: interval, calendar: calendar).count == 7)
        #expect(!DateRange.contains(interval, interval.end))
    }

    @Test func summaryAggregatesPeriod() {
        let urges = [
            UrgeSnapshot(timestamp: TestCalendar.time(day: 0, hour: 9, calendar: calendar), intensity: 4, trigger: .stress, outcome: .navigated),
            UrgeSnapshot(timestamp: TestCalendar.time(day: -1, hour: 22, calendar: calendar), intensity: 8, trigger: .beforeSleep,
                         usedUrgeSurfing: true, outcome: .actedOnIt),
            UrgeSnapshot(timestamp: TestCalendar.time(day: -20, hour: 22, calendar: calendar), intensity: 9, trigger: .beforeSleep),
        ]
        let checkIns = [
            CheckInSnapshot(day: TestCalendar.day(0, calendar: calendar), sleepHours: 7, exerciseMinutes: 30, stressLevel: 4,
                            exposure: .incidental, copingActions: [.walk]),
            CheckInSnapshot(day: TestCalendar.day(-1, calendar: calendar), sleepHours: 5, exerciseMinutes: 0, stressLevel: 8, exposure: .viewed),
        ]
        let interval = DateRange.lastDays(7, endingAt: now, calendar: calendar)
        let summary = PeriodAnalytics.summary(
            interval: interval, urges: urges, checkIns: checkIns,
            setbackDays: [TestCalendar.day(-1, calendar: calendar), TestCalendar.day(-20, calendar: calendar)],
            calendar: calendar
        )
        #expect(summary.urgeCount == 2)
        #expect(summary.navigatedCount == 1)
        #expect(summary.navigatedRate == 0.5)
        #expect(summary.averageIntensity == 6)
        #expect(summary.averageSleepHours == 6)
        #expect(summary.exerciseDays == 1)
        #expect(summary.averageStress == 6)
        #expect(summary.copingUses == 2)
        #expect(summary.viewedDays == 1)
        #expect(summary.incidentalDays == 1)
        #expect(summary.setbackDays == 1)
        #expect(summary.checkInDays == 2)
    }

    @Test func dailyStatsIncludeEmptyDays() {
        let urges = [UrgeSnapshot(timestamp: TestCalendar.time(day: -2, hour: 10, calendar: calendar), intensity: 6, trigger: .boredom, outcome: .navigated)]
        let stats = PeriodAnalytics.dailyStats(interval: DateRange.lastDays(7, endingAt: now, calendar: calendar), urges: urges, calendar: calendar)
        #expect(stats.count == 7)
        #expect(stats.filter { $0.count > 0 }.count == 1)
        #expect(stats[4].count == 1)
        #expect(stats[4].navigated == 1)
        #expect(stats[4].averageIntensity == 6)
    }

    @Test func triggerCountsAreSortedDescending() {
        let urges: [UrgeSnapshot] = [.stress, .boredom, .stress, .loneliness, .stress, .boredom].map {
            UrgeSnapshot(timestamp: now, intensity: 5, trigger: $0)
        }
        let counts = PeriodAnalytics.triggerCounts(urges)
        #expect(counts.map(\.trigger) == [.stress, .boredom, .loneliness])
        #expect(counts.map(\.count) == [3, 2, 1])
    }

    @Test func timeBuckets() {
        #expect(TimeOfDayBucket(hour: 4) == .lateNight)
        #expect(TimeOfDayBucket(hour: 5) == .morning)
        #expect(TimeOfDayBucket(hour: 12) == .afternoon)
        #expect(TimeOfDayBucket(hour: 17) == .evening)
        #expect(TimeOfDayBucket(hour: 21) == .lateNight)
    }

    @Test func pearsonCorrelation() {
        let perfect = [(1.0, 2.0), (2.0, 4.0), (3.0, 6.0), (4.0, 8.0)]
        #expect(abs((Stats.pearson(perfect) ?? 0) - 1) < 0.0001)
        let inverse = perfect.map { ($0.0, -$0.1) }
        #expect(abs((Stats.pearson(inverse) ?? 0) + 1) < 0.0001)
        #expect(Stats.pearson([(1, 1), (1, 2), (1, 3)]) == nil, "Zero variance is undefined")
    }
}
