import Foundation

/// A single, human-readable observation about the person's own logs.
struct Insight: Identifiable, Hashable, Sendable {
    enum Kind: String, Sendable {
        case dataNeeded
        case trigger
        case timing
        case weekday
        case sleep
        case stress
        case exercise
        case location
        case coping
        case setback
        case trend
    }

    var kind: Kind
    var title: String
    var detail: String
    var suggestion: String?
    /// What the observation is based on, e.g. "Based on 18 urges in the last 30 days".
    var basis: String
    /// True when the insight compares two variables. The UI adds a "correlation, not causation" note.
    var isCorrelational: Bool

    var id: String { kind.rawValue }

    var symbol: String {
        switch kind {
        case .dataNeeded: "chart.bar.doc.horizontal"
        case .trigger: "scope"
        case .timing: "clock"
        case .weekday: "calendar"
        case .sleep: "bed.double"
        case .stress: "waveform.path.ecg"
        case .exercise: "figure.walk"
        case .location: "mappin.and.ellipse"
        case .coping: "lifepreserver"
        case .setback: "arrow.triangle.branch"
        case .trend: "chart.line.uptrend.xyaxis"
        }
    }
}

struct AnalysisInput: Sendable {
    var urges: [UrgeSnapshot]
    var checkIns: [CheckInSnapshot]
    var setbacks: [SetbackSnapshot]
    /// The window being analyzed.
    var interval: DateInterval
    /// "now", used for week-over-week comparisons.
    var now: Date
    var calendar: Calendar
}

/// Rule-based, fully on-device pattern detection. Every rule needs a minimum amount of data
/// before it says anything, and comparisons are described as associations, never as causes.
enum TriggerAnalysisEngine {
    static let minimumUrges = 5
    static let minimumGroupDays = 3

    static func insights(from input: AnalysisInput) -> [Insight] {
        let urges = input.urges.filter { DateRange.contains(input.interval, $0.timestamp) }
        let checkIns = input.checkIns.filter { DateRange.contains(input.interval, $0.day) }
        let setbacks = input.setbacks.filter { DateRange.contains(input.interval, $0.date) }
        let periodDays = DateRange.days(in: input.interval, calendar: input.calendar).count

        var results: [Insight] = []

        if urges.count < minimumUrges {
            results.append(dataNeeded(urgeCount: urges.count))
        }

        let rules: [Insight?] = [
            mostFrequentTrigger(urges, periodDays: periodDays),
            timeOfDayPattern(urges, calendar: input.calendar, periodDays: periodDays),
            difficultWeekday(urges, interval: input.interval, calendar: input.calendar),
            sleepRelationship(urges: urges, checkIns: checkIns, calendar: input.calendar),
            stressRelationship(urges: urges, checkIns: checkIns, calendar: input.calendar),
            exerciseRelationship(urges: urges, checkIns: checkIns, calendar: input.calendar),
            locationPattern(urges),
            copingEffectiveness(urges),
            setbackTriggers(setbacks),
            intensityTrend(input.urges, now: input.now, calendar: input.calendar),
        ]
        results.append(contentsOf: rules.compactMap { $0 })
        return results
    }

    // MARK: - Rules

    static func dataNeeded(urgeCount: Int) -> Insight {
        let remaining = minimumUrges - urgeCount
        return Insight(
            kind: .dataNeeded,
            title: "Patterns appear with a little more data",
            detail: "Log \(remaining) more urge\(remaining == 1 ? "" : "s") and a few daily check-ins, and this space will start showing patterns from your own entries.",
            suggestion: "Logging takes under a minute. Even brief entries help.",
            basis: "\(urgeCount) urge\(urgeCount == 1 ? "" : "s") logged in this period",
            isCorrelational: false
        )
    }

    static func mostFrequentTrigger(_ urges: [UrgeSnapshot], periodDays: Int) -> Insight? {
        guard urges.count >= 3, let top = PeriodAnalytics.triggerCounts(urges).first, top.count >= 2 else { return nil }
        let share = Double(top.count) / Double(urges.count)
        return Insight(
            kind: .trigger,
            title: "Most frequent trigger: \(top.trigger.title.lowercased())",
            detail: "\(top.count) of \(urges.count) urges (\(Stats.percent(share))) were linked to \(top.trigger.phrase).",
            suggestion: top.trigger.suggestion,
            basis: "Based on \(urges.count) urges over \(periodDays) days",
            isCorrelational: false
        )
    }

    static func timeOfDayPattern(_ urges: [UrgeSnapshot], calendar: Calendar, periodDays: Int) -> Insight? {
        guard urges.count >= minimumUrges else { return nil }
        let counts = PeriodAnalytics.timeOfDayCounts(urges, calendar: calendar)
        guard let top = counts.max(by: { $0.count < $1.count }), top.count >= 3 else { return nil }
        let share = Double(top.count) / Double(urges.count)
        guard share >= 0.4 else { return nil }

        let bedtimeRelated = top.bucket == .lateNight || top.bucket == .evening
        let suggestion = bedtimeRelated
            ? "Your Night Routine can help here. Starting the wind-down 15–30 minutes earlier is a small, testable change."
            : "Plan something engaging for the \(top.bucket.title.lowercased()), and keep an If–Then plan ready for that time."
        return Insight(
            kind: .timing,
            title: bedtimeRelated && top.bucket == .lateNight
                ? "Urges cluster before bedtime"
                : "Urges cluster in the \(top.bucket.title.lowercased())",
            detail: "\(Stats.percent(share)) of your urges were logged in the \(top.bucket.title.lowercased()) (\(top.bucket.rangeDescription)).",
            suggestion: suggestion,
            basis: "Based on \(urges.count) urges over \(periodDays) days",
            isCorrelational: false
        )
    }

    static func difficultWeekday(_ urges: [UrgeSnapshot], interval: DateInterval, calendar: Calendar) -> Insight? {
        let days = DateRange.days(in: interval, calendar: calendar)
        guard urges.count >= 8, days.count >= 14 else { return nil }

        // Normalise by how many of each weekday the period contains.
        let weekdayOccurrences = Dictionary(grouping: days) { calendar.component(.weekday, from: $0) }.mapValues(\.count)
        let byWeekday = Dictionary(grouping: urges) { calendar.component(.weekday, from: $0.timestamp) }

        var best: (weekday: Int, rate: Double, count: Int, intensity: Double)?
        for (weekday, occurrences) in weekdayOccurrences where occurrences > 0 {
            let dayUrges = byWeekday[weekday] ?? []
            let rate = Double(dayUrges.count) / Double(occurrences)
            let intensity = Stats.mean(dayUrges.map(\.intensity)) ?? 0
            // Tie-break on intensity, then weekday number, so results are deterministic.
            if let current = best {
                if rate > current.rate
                    || (rate == current.rate && intensity > current.intensity)
                    || (rate == current.rate && intensity == current.intensity && weekday < current.weekday) {
                    best = (weekday, rate, dayUrges.count, intensity)
                }
            } else {
                best = (weekday, rate, dayUrges.count, intensity)
            }
        }
        guard let best, best.count >= 3 else { return nil }

        let otherUrges = urges.count - best.count
        let otherDays = days.count - (weekdayOccurrences[best.weekday] ?? 0)
        guard otherDays > 0 else { return nil }
        let otherRate = Double(otherUrges) / Double(otherDays)
        guard best.rate >= otherRate * 1.3, best.rate - otherRate >= 0.3 else { return nil }

        let name = calendar.weekdaySymbols[best.weekday - 1]
        return Insight(
            kind: .weekday,
            title: "Most difficult day: \(name)",
            detail: "You logged about \(Stats.oneDecimal(best.rate)) urges per \(name), compared with \(Stats.oneDecimal(otherRate)) on other days. Average intensity on \(name)s was \(Stats.oneDecimal(best.intensity)).",
            suggestion: "Look at what \(name)s usually involve: less structure, more time alone, or later nights. Plan one anchor activity for that day.",
            basis: "Based on \(urges.count) urges over \(days.count) days",
            isCorrelational: false
        )
    }

    static func sleepRelationship(urges: [UrgeSnapshot], checkIns: [CheckInSnapshot], calendar: Calendar) -> Insight? {
        let byDay = Dictionary(grouping: urges) { calendar.startOfDay(for: $0.timestamp) }
        let days = checkIns.compactMap { checkIn -> (sleep: Double, count: Int, intensity: Double?)? in
            guard let sleep = checkIn.sleepHours else { return nil }
            let dayUrges = byDay[calendar.startOfDay(for: checkIn.day)] ?? []
            return (sleep, dayUrges.count, Stats.mean(dayUrges.map(\.intensity)))
        }
        let short = days.filter { $0.sleep < 6.5 }
        let rested = days.filter { $0.sleep >= 6.5 }
        guard short.count >= minimumGroupDays, rested.count >= minimumGroupDays else { return nil }

        let shortRate = Stats.mean(short.map { Double($0.count) }) ?? 0
        let restedRate = Stats.mean(rested.map { Double($0.count) }) ?? 0
        let shortIntensity = Stats.mean(short.compactMap(\.intensity))
        let restedIntensity = Stats.mean(rested.compactMap(\.intensity))

        let basis = "Based on \(days.count) days with sleep logged"
        let caveat = " This is an association in your own logs, not proof that sleep causes urges."

        let rateDifference = shortRate - restedRate
        let intensityDifference = (shortIntensity ?? 0) - (restedIntensity ?? 0)
        let hasIntensities = shortIntensity != nil && restedIntensity != nil

        if rateDifference >= 0.5 || (hasIntensities && intensityDifference >= 1.0) {
            var detail = "After nights under 6.5 hours, you logged \(Stats.oneDecimal(shortRate)) urges per day on average, versus \(Stats.oneDecimal(restedRate)) after longer sleep."
            if let s = shortIntensity, let r = restedIntensity {
                detail += " Average intensity: \(Stats.oneDecimal(s)) vs \(Stats.oneDecimal(r))."
            }
            let pairs = days.compactMap { day in day.intensity.map { (day.sleep, $0) } }
            if pairs.count >= 7, let r = Stats.pearson(pairs) {
                detail += " Overall, sleep and intensity show \(Stats.strengthDescription(r)) relationship (r = \(Stats.oneDecimal(r)))."
            }
            return Insight(
                kind: .sleep,
                title: "Shorter sleep tends to come before harder days",
                detail: detail + caveat,
                suggestion: "Protecting your sleep window may make urges easier to manage. Try a consistent bedtime for one week and compare.",
                basis: basis,
                isCorrelational: true
            )
        }
        if rateDifference <= -0.5 || (hasIntensities && intensityDifference <= -1.0) {
            return Insight(
                kind: .sleep,
                title: "No sign that short sleep makes urges worse",
                detail: "In your logs, days after shorter sleep didn't have more or stronger urges (\(Stats.oneDecimal(shortRate)) vs \(Stats.oneDecimal(restedRate)) urges per day). Other factors may matter more for you." + caveat,
                suggestion: nil,
                basis: basis,
                isCorrelational: true
            )
        }
        return Insight(
            kind: .sleep,
            title: "Sleep and urges: no clear link yet",
            detail: "Urges were similar after shorter and longer nights (\(Stats.oneDecimal(shortRate)) vs \(Stats.oneDecimal(restedRate)) per day). Keep logging sleep to see if a pattern emerges.",
            suggestion: nil,
            basis: basis,
            isCorrelational: true
        )
    }

    static func stressRelationship(urges: [UrgeSnapshot], checkIns: [CheckInSnapshot], calendar: Calendar) -> Insight? {
        let byDay = Dictionary(grouping: urges) { calendar.startOfDay(for: $0.timestamp) }
        let days = checkIns.compactMap { checkIn -> (stress: Int, count: Int)? in
            guard let stress = checkIn.stressLevel else { return nil }
            return (stress, (byDay[calendar.startOfDay(for: checkIn.day)] ?? []).count)
        }
        let high = days.filter { $0.stress >= 7 }
        let low = days.filter { $0.stress <= 4 }
        guard high.count >= minimumGroupDays, low.count >= minimumGroupDays else { return nil }

        let highRate = Stats.mean(high.map { Double($0.count) }) ?? 0
        let lowRate = Stats.mean(low.map { Double($0.count) }) ?? 0
        guard highRate - lowRate >= 0.5 else { return nil }

        return Insight(
            kind: .stress,
            title: "High-stress days come with more urges",
            detail: "On days you rated stress 7 or higher, you logged \(Stats.oneDecimal(highRate)) urges on average, versus \(Stats.oneDecimal(lowRate)) on calmer days. This is a pattern in your logs, not necessarily cause and effect.",
            suggestion: UrgeTrigger.stress.suggestion,
            basis: "Based on \(days.count) days with stress logged",
            isCorrelational: true
        )
    }

    static func exerciseRelationship(urges: [UrgeSnapshot], checkIns: [CheckInSnapshot], calendar: Calendar) -> Insight? {
        let byDay = Dictionary(grouping: urges) { calendar.startOfDay(for: $0.timestamp) }
        let days = checkIns.compactMap { checkIn -> (active: Bool, count: Int)? in
            guard let minutes = checkIn.exerciseMinutes else { return nil }
            return (minutes >= 20, (byDay[calendar.startOfDay(for: checkIn.day)] ?? []).count)
        }
        let active = days.filter(\.active)
        let inactive = days.filter { !$0.active }
        guard active.count >= minimumGroupDays, inactive.count >= minimumGroupDays else { return nil }

        let activeRate = Stats.mean(active.map { Double($0.count) }) ?? 0
        let inactiveRate = Stats.mean(inactive.map { Double($0.count) }) ?? 0
        guard inactiveRate - activeRate >= 0.4 else { return nil }

        return Insight(
            kind: .exercise,
            title: "Active days tend to be easier",
            detail: "On days with 20+ minutes of exercise you logged \(Stats.oneDecimal(activeRate)) urges on average, versus \(Stats.oneDecimal(inactiveRate)) on other days. Busy or active days may differ in other ways too.",
            suggestion: "If it works for you, schedule movement on days that are usually harder.",
            basis: "Based on \(days.count) days with exercise logged",
            isCorrelational: true
        )
    }

    static func locationPattern(_ urges: [UrgeSnapshot]) -> Insight? {
        let located = urges.compactMap(\.location)
        guard located.count >= 4 else { return nil }
        let counts = Dictionary(grouping: located, by: { $0 }).mapValues(\.count)
        guard let top = UrgeLocation.allCases.compactMap({ loc in counts[loc].map { (loc, $0) } }).max(by: { $0.1 < $1.1 }),
              top.1 >= 3 else { return nil }
        let share = Double(top.1) / Double(located.count)
        guard share >= 0.4 else { return nil }

        return Insight(
            kind: .location,
            title: "Common setting: \(top.0.title.lowercased())",
            detail: "\(Stats.percent(share)) of urges with a location logged happened in the \(top.0.title.lowercased()). Places act as strong cues for habits.",
            suggestion: top.0.suggestion,
            basis: "Based on \(located.count) urges with a location",
            isCorrelational: false
        )
    }

    static func copingEffectiveness(_ urges: [UrgeSnapshot]) -> Insight? {
        let resolved = urges.filter { $0.outcome != .unsure }
        guard resolved.count >= minimumUrges else { return nil }

        func navigatedRate(_ list: [UrgeSnapshot]) -> Double? {
            guard !list.isEmpty else { return nil }
            return Double(list.filter { $0.outcome == .navigated }.count) / Double(list.count)
        }

        // Best individual alternative action with enough uses.
        var bestAction: (action: CopingAction, rate: Double, uses: Int)?
        for action in CopingAction.allCases {
            let uses = resolved.filter { $0.copingActions.contains(action) }
            guard uses.count >= 3, let rate = navigatedRate(uses) else { continue }
            if bestAction == nil || rate > bestAction!.rate {
                bestAction = (action, rate, uses.count)
            }
        }

        let surfed = resolved.filter(\.usedUrgeSurfing)
        let notSurfed = resolved.filter { !$0.usedUrgeSurfing }
        var lines: [String] = []
        var title = "What's been helping"

        if surfed.count >= 3, notSurfed.count >= 3,
           let withRate = navigatedRate(surfed), let withoutRate = navigatedRate(notSurfed) {
            lines.append("You let \(Stats.percent(withRate)) of urges pass when you used urge surfing, and \(Stats.percent(withoutRate)) when you didn't.")
            if withRate - withoutRate >= 0.15 { title = "Urge surfing seems to help you" }
        }
        if let best = bestAction {
            lines.append("\"\(best.action.title)\" was part of \(best.uses) urges, and \(Stats.percent(best.rate)) of those passed.")
        }
        guard !lines.isEmpty else { return nil }

        return Insight(
            kind: .coping,
            title: title,
            detail: lines.joined(separator: " ") + " These are associations. Harder moments may also lead to choosing different tools.",
            suggestion: bestAction.map { "Keep \"\($0.action.title.lowercased())\" easy to reach, for example in an If–Then plan." },
            basis: "Based on \(resolved.count) urges with a recorded outcome",
            isCorrelational: true
        )
    }

    static func setbackTriggers(_ setbacks: [SetbackSnapshot]) -> Insight? {
        let triggers = setbacks.compactMap(\.trigger)
        guard triggers.count >= 2 else { return nil }
        let counts = Dictionary(grouping: triggers, by: { $0 }).mapValues(\.count)
        guard let top = UrgeTrigger.allCases.compactMap({ t in counts[t].map { (t, $0) } }).max(by: { $0.1 < $1.1 }),
              top.1 >= 2 else { return nil }

        return Insight(
            kind: .setback,
            title: "Setbacks often followed \(top.0.title.lowercased())",
            detail: "In \(top.1) of \(triggers.count) setback reflections, you noted \(top.0.phrase) beforehand. Knowing this lets you plan for that moment.",
            suggestion: "Create or update an If–Then plan for \(top.0.phrase).",
            basis: "Based on \(setbacks.count) setback reflection\(setbacks.count == 1 ? "" : "s")",
            isCorrelational: false
        )
    }

    /// Compares the last 7 days with the 7 days before.
    static func intensityTrend(_ urges: [UrgeSnapshot], now: Date, calendar: Calendar) -> Insight? {
        let thisWeek = DateRange.lastDays(7, endingAt: now, calendar: calendar)
        guard let previousStart = calendar.date(byAdding: .day, value: -7, to: thisWeek.start) else { return nil }
        let previousWeek = DateInterval(start: previousStart, end: thisWeek.start)

        let current = urges.filter { DateRange.contains(thisWeek, $0.timestamp) }
        let previous = urges.filter { DateRange.contains(previousWeek, $0.timestamp) }
        guard current.count >= 3, previous.count >= 3,
              let currentMean = Stats.mean(current.map(\.intensity)),
              let previousMean = Stats.mean(previous.map(\.intensity)) else { return nil }

        let delta = currentMean - previousMean
        guard abs(delta) >= 0.8 else { return nil }

        let easier = delta < 0
        return Insight(
            kind: .trend,
            title: easier ? "Urges have felt less intense this week" : "This week has felt more intense",
            detail: "Average intensity was \(Stats.oneDecimal(currentMean)) over the last 7 days, compared with \(Stats.oneDecimal(previousMean)) the week before.",
            suggestion: easier
                ? "Notice what has been different this week, so you can keep doing it."
                : "Harder weeks happen. Lean on your plans, sleep, and support, and be patient with yourself.",
            basis: "Based on \(current.count + previous.count) urges over 14 days",
            isCorrelational: false
        )
    }
}
