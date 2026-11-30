import Foundation
import Testing
@testable import Steady

@Suite("Streak calculator")
struct StreakCalculatorTests {
    let calendar = TestCalendar.make()

    func day(_ offset: Int) -> Date { TestCalendar.day(offset, calendar: calendar) }

    @Test func freshStartCountsTodayAsDayOne() {
        let summary = StreakCalculator.summarize(startDate: day(0), setbackDays: [], today: day(0), calendar: calendar)
        #expect(summary.current == 1)
        #expect(summary.longest == 1)
        #expect(summary.alignedDays == 1)
        #expect(summary.setbackDays == 0)
    }

    @Test func setbackResetsCurrentButKeepsHistory() {
        // Started 10 days ago, setback 3 days ago.
        let summary = StreakCalculator.summarize(
            startDate: day(-9),
            setbackDays: [day(-3)],
            today: day(0),
            calendar: calendar
        )
        #expect(summary.trackedDays == 10)
        #expect(summary.current == 3)
        #expect(summary.longest == 6)
        #expect(summary.alignedDays == 9, "A setback must not erase other aligned days")
        #expect(summary.setbackDays == 1)
        #expect(summary.lastSetback == day(-3))
    }

    @Test func setbackTodayMeansZeroCurrent() {
        let summary = StreakCalculator.summarize(startDate: day(-4), setbackDays: [day(0)], today: day(0), calendar: calendar)
        #expect(summary.current == 0)
        #expect(summary.longest == 4)
    }

    @Test func futureStartIsEmpty() {
        let summary = StreakCalculator.summarize(startDate: day(2), setbackDays: [], today: day(0), calendar: calendar)
        #expect(summary == .empty)
    }

    @Test func viewedPornographyIsSetbackOnlyWhenGoalIncludesIt() {
        let checkIns = [CheckInSnapshot(day: day(-1), exposure: .viewed), CheckInSnapshot(day: day(-2), exposure: .incidental)]
        var goal = GoalConfiguration.default
        goal.avoidPornography = true
        let days = StreakCalculator.setbackDays(checkIns: checkIns, setbacks: [], goal: goal, calendar: calendar)
        #expect(days == [day(-1)], "Incidental exposure that was closed is not a setback")

        goal.avoidPornography = false
        #expect(StreakCalculator.setbackDays(checkIns: checkIns, setbacks: [], goal: goal, calendar: calendar).isEmpty)
    }

    @Test func masturbationNotTrackedNeverCreatesSetbacks() {
        let checkIns = [CheckInSnapshot(day: day(-1), masturbationCount: 3)]
        var goal = GoalConfiguration.default
        goal.masturbationGoal = .notTracked
        #expect(StreakCalculator.setbackDays(checkIns: checkIns, setbacks: [], goal: goal, calendar: calendar).isEmpty)
    }

    @Test func pauseGoalCountsAnyOccurrence() {
        let checkIns = [CheckInSnapshot(day: day(-1), masturbationCount: 1), CheckInSnapshot(day: day(-2), masturbationCount: 0)]
        var goal = GoalConfiguration.default
        goal.masturbationGoal = .pause
        #expect(StreakCalculator.setbackDays(checkIns: checkIns, setbacks: [], goal: goal, calendar: calendar) == [day(-1)])
    }

    @Test func reduceGoalOnlyCountsDaysOverWeeklyLimit() {
        // Week starting Sunday 2025-03-02 in the test calendar (firstWeekday = 1).
        let monday = TestCalendar.date(2025, 3, 3, calendar: calendar)
        let tuesday = TestCalendar.date(2025, 3, 4, calendar: calendar)
        let thursday = TestCalendar.date(2025, 3, 6, calendar: calendar)
        let nextMonday = TestCalendar.date(2025, 3, 10, calendar: calendar)
        let checkIns = [
            CheckInSnapshot(day: monday, masturbationCount: 1),
            CheckInSnapshot(day: tuesday, masturbationCount: 1),
            CheckInSnapshot(day: thursday, masturbationCount: 1),
            CheckInSnapshot(day: nextMonday, masturbationCount: 1),
        ]
        var goal = GoalConfiguration.default
        goal.avoidPornography = false
        goal.masturbationGoal = .reduce
        goal.weeklyLimit = 2
        let days = StreakCalculator.setbackDays(checkIns: checkIns, setbacks: [], goal: goal, calendar: calendar)
        #expect(days == [thursday], "Only the occurrence beyond the weekly limit is a setback; a new week starts fresh")
    }

    @Test func reflectionSetbacksAreNormalisedToStartOfDay() {
        let afternoon = calendar.date(byAdding: .hour, value: 15, to: day(-2))!
        let days = StreakCalculator.setbackDays(
            checkIns: [],
            setbacks: [SetbackSnapshot(date: afternoon)],
            goal: .default,
            calendar: calendar
        )
        #expect(days == [day(-2)])
    }

    @Test func rollingWindowRecoversGradually() {
        let result = StreakCalculator.alignedDays(
            inLast: 7,
            startDate: day(-30),
            setbackDays: [day(-1)],
            today: day(0),
            calendar: calendar
        )
        #expect(result.aligned == 6)
        #expect(result.total == 7)
    }

    @Test func rollingWindowIgnoresDaysBeforeStart() {
        let result = StreakCalculator.alignedDays(inLast: 7, startDate: day(-2), setbackDays: [], today: day(0), calendar: calendar)
        #expect(result.total == 3)
        #expect(result.aligned == 3)
    }
}
