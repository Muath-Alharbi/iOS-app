import Foundation
import Testing
@testable import Steady

@Suite("Trigger analysis engine")
struct TriggerAnalysisEngineTests {
    let calendar = TestCalendar.make()

    var now: Date { TestCalendar.now(calendar: calendar) }

    func urge(day: Int, hour: Int, intensity: Int = 5, trigger: UrgeTrigger = .boredom,
              location: UrgeLocation? = nil, surfed: Bool = false,
              actions: [CopingAction] = [], outcome: UrgeOutcome = .navigated) -> UrgeSnapshot {
        UrgeSnapshot(
            timestamp: TestCalendar.time(day: day, hour: hour, calendar: calendar),
            intensity: intensity,
            trigger: trigger,
            location: location,
            usedUrgeSurfing: surfed,
            copingActions: actions,
            outcome: outcome
        )
    }

    func input(urges: [UrgeSnapshot], checkIns: [CheckInSnapshot] = [], setbacks: [SetbackSnapshot] = [], days: Int = 30) -> AnalysisInput {
        AnalysisInput(
            urges: urges,
            checkIns: checkIns,
            setbacks: setbacks,
            interval: DateRange.lastDays(days, endingAt: now, calendar: calendar),
            now: now,
            calendar: calendar
        )
    }

    @Test func asksForMoreDataWhenSparse() {
        let insights = TriggerAnalysisEngine.insights(from: input(urges: [urge(day: 0, hour: 10)]))
        #expect(insights.first?.kind == .dataNeeded)
        #expect(insights.first?.detail.contains("4 more urges") == true)
    }

    @Test func findsMostFrequentTrigger() {
        let urges = [
            urge(day: -1, hour: 23, trigger: .beforeSleep),
            urge(day: -2, hour: 23, trigger: .beforeSleep),
            urge(day: -3, hour: 22, trigger: .beforeSleep),
            urge(day: -4, hour: 14, trigger: .stress),
            urge(day: -5, hour: 15, trigger: .boredom),
        ]
        let insight = TriggerAnalysisEngine.mostFrequentTrigger(urges, periodDays: 30)
        #expect(insight?.title == "Most frequent trigger: before sleeping")
        #expect(insight?.detail.contains("3 of 5 urges (60%)") == true)
        #expect(insight?.suggestion == UrgeTrigger.beforeSleep.suggestion)
    }

    @Test func detectsBedtimeClustering() {
        let urges = (1...6).map { urge(day: -$0, hour: 23) } + [urge(day: -7, hour: 10)]
        let insight = TriggerAnalysisEngine.timeOfDayPattern(urges, calendar: calendar, periodDays: 30)
        #expect(insight?.title == "Urges cluster before bedtime")
        #expect(insight?.detail.hasPrefix("86%") == true)
    }

    @Test func noTimingInsightWhenSpreadEvenly() {
        let urges = [
            urge(day: -1, hour: 8), urge(day: -2, hour: 13), urge(day: -3, hour: 18),
            urge(day: -4, hour: 23), urge(day: -5, hour: 9), urge(day: -6, hour: 14),
        ]
        #expect(TriggerAnalysisEngine.timeOfDayPattern(urges, calendar: calendar, periodDays: 30) == nil)
    }

    @Test func findsMostDifficultWeekdayNormalisedByOccurrences() {
        // Now is Wednesday 2025-03-12. Sundays in the window get 2 urges each.
        let interval = DateRange.lastDays(28, endingAt: now, calendar: calendar)
        var urges: [UrgeSnapshot] = []
        for day in DateRange.days(in: interval, calendar: calendar) {
            let offset = calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: day).day!
            if calendar.component(.weekday, from: day) == 1 {
                urges.append(urge(day: offset, hour: 20, intensity: 7))
                urges.append(urge(day: offset, hour: 22, intensity: 8))
            } else if offset % 4 == 0 {
                urges.append(urge(day: offset, hour: 12, intensity: 4))
            }
        }
        let insight = TriggerAnalysisEngine.difficultWeekday(urges, interval: interval, calendar: calendar)
        #expect(insight?.title == "Most difficult day: Sunday")
    }

    @Test func sleepLinkIsReportedAsCorrelationWithCaveat() {
        var urges: [UrgeSnapshot] = []
        var checkIns: [CheckInSnapshot] = []
        for offset in 1...4 { // short-sleep days: 2 strong urges
            checkIns.append(CheckInSnapshot(day: TestCalendar.day(-offset, calendar: calendar), sleepHours: 5))
            urges.append(urge(day: -offset, hour: 22, intensity: 8))
            urges.append(urge(day: -offset, hour: 23, intensity: 7))
        }
        for offset in 5...8 { // rested days: 0–1 mild urge
            checkIns.append(CheckInSnapshot(day: TestCalendar.day(-offset, calendar: calendar), sleepHours: 8))
            if offset.isMultiple(of: 2) { urges.append(urge(day: -offset, hour: 22, intensity: 3)) }
        }
        let insight = TriggerAnalysisEngine.sleepRelationship(urges: urges, checkIns: checkIns, calendar: calendar)
        #expect(insight?.kind == .sleep)
        #expect(insight?.isCorrelational == true)
        #expect(insight?.title == "Shorter sleep tends to come before harder days")
        #expect(insight?.detail.contains("not proof") == true)
    }

    @Test func sleepRuleNeedsBothGroups() {
        let checkIns = (1...6).map { CheckInSnapshot(day: TestCalendar.day(-$0, calendar: calendar), sleepHours: 8) }
        #expect(TriggerAnalysisEngine.sleepRelationship(urges: [], checkIns: checkIns, calendar: calendar) == nil)
    }

    @Test func stressRelationship() {
        var urges: [UrgeSnapshot] = []
        var checkIns: [CheckInSnapshot] = []
        for offset in 1...3 {
            checkIns.append(CheckInSnapshot(day: TestCalendar.day(-offset, calendar: calendar), stressLevel: 8))
            urges.append(urge(day: -offset, hour: 18, trigger: .stress))
            urges.append(urge(day: -offset, hour: 19, trigger: .stress))
        }
        for offset in 4...6 {
            checkIns.append(CheckInSnapshot(day: TestCalendar.day(-offset, calendar: calendar), stressLevel: 2))
        }
        let insight = TriggerAnalysisEngine.stressRelationship(urges: urges, checkIns: checkIns, calendar: calendar)
        #expect(insight?.title == "High-stress days come with more urges")
        #expect(insight?.isCorrelational == true)
    }

    @Test func locationPatternNeedsMajority() {
        let urges = [
            urge(day: -1, hour: 23, location: .bedroom), urge(day: -2, hour: 23, location: .bedroom),
            urge(day: -3, hour: 23, location: .bedroom), urge(day: -4, hour: 12, location: .work),
        ]
        let insight = TriggerAnalysisEngine.locationPattern(urges)
        #expect(insight?.title == "Common setting: bedroom")
        #expect(insight?.detail.hasPrefix("75%") == true)
    }

    @Test func copingEffectivenessComparesSurfing() {
        let urges = [
            urge(day: -1, hour: 20, surfed: true, actions: [.walk], outcome: .navigated),
            urge(day: -2, hour: 20, surfed: true, actions: [.walk], outcome: .navigated),
            urge(day: -3, hour: 20, surfed: true, actions: [.walk], outcome: .navigated),
            urge(day: -4, hour: 20, surfed: false, outcome: .actedOnIt),
            urge(day: -5, hour: 20, surfed: false, outcome: .navigated),
            urge(day: -6, hour: 20, surfed: false, outcome: .actedOnIt),
        ]
        let insight = TriggerAnalysisEngine.copingEffectiveness(urges)
        #expect(insight?.title == "Urge surfing seems to help you")
        #expect(insight?.detail.contains("100%") == true)
        #expect(insight?.detail.contains("33%") == true)
        #expect(insight?.suggestion?.contains("go for a walk") == true)
    }

    @Test func setbackTriggerNeedsRepeats() {
        let one = [SetbackSnapshot(date: now, trigger: .loneliness)]
        #expect(TriggerAnalysisEngine.setbackTriggers(one) == nil)
        let two = one + [SetbackSnapshot(date: now, trigger: .loneliness), SetbackSnapshot(date: now, trigger: .stress)]
        #expect(TriggerAnalysisEngine.setbackTriggers(two)?.title == "Setbacks often followed loneliness")
    }

    @Test func weekOverWeekTrend() {
        let current = (0..<3).map { urge(day: -$0, hour: 20, intensity: 3) }
        let previous = (7..<10).map { urge(day: -$0, hour: 20, intensity: 7) }
        let insight = TriggerAnalysisEngine.intensityTrend(current + previous, now: now, calendar: calendar)
        #expect(insight?.title == "Urges have felt less intense this week")
    }

    @Test func fullRunOnlyUsesDataInsideInterval() {
        let old = (40..<50).map { urge(day: -$0, hour: 23, trigger: .beforeSleep) }
        let insights = TriggerAnalysisEngine.insights(from: input(urges: old, days: 30))
        #expect(insights.map(\.kind) == [.dataNeeded])
    }

    @Test func insightIdentifiersAreUnique() {
        let urges = (1...20).map { urge(day: -$0, hour: $0.isMultiple(of: 2) ? 23 : 12, intensity: $0 % 10,
                                         trigger: $0.isMultiple(of: 3) ? .stress : .beforeSleep,
                                         location: .bedroom, surfed: $0.isMultiple(of: 2),
                                         outcome: $0.isMultiple(of: 5) ? .actedOnIt : .navigated) }
        let insights = TriggerAnalysisEngine.insights(from: input(urges: urges))
        #expect(Set(insights.map(\.id)).count == insights.count)
        #expect(!insights.contains { $0.kind == .dataNeeded })
    }
}
