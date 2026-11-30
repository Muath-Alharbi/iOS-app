import Foundation

struct StreakSummary: Equatable, Sendable {
    /// Consecutive aligned days ending today (today counts while it is in progress).
    var current: Int
    var longest: Int
    /// All days since the journey started that were aligned with the goal. This number
    /// never resets after a setback.
    var alignedDays: Int
    var trackedDays: Int
    var setbackDays: Int
    var lastSetback: Date?

    static let empty = StreakSummary(current: 0, longest: 0, alignedDays: 0, trackedDays: 0, setbackDays: 0, lastSetback: nil)

    var alignedRate: Double? {
        trackedDays > 0 ? Double(alignedDays) / Double(trackedDays) : nil
    }
}

/// Derives streaks from setbacks and check-ins. A day only counts against the goal when the
/// person's own logs say so; missing logs never break a streak.
enum StreakCalculator {
    /// Start-of-day dates that the person's logs mark as not aligned with their goal.
    static func setbackDays(
        checkIns: [CheckInSnapshot],
        setbacks: [SetbackSnapshot],
        goal: GoalConfiguration,
        calendar: Calendar
    ) -> Set<Date> {
        var days = Set(setbacks.map { calendar.startOfDay(for: $0.date) })

        if goal.avoidPornography {
            for checkIn in checkIns where checkIn.exposure == .viewed {
                days.insert(calendar.startOfDay(for: checkIn.day))
            }
        }

        switch goal.masturbationGoal {
        case .notTracked:
            break
        case .pause:
            for checkIn in checkIns where (checkIn.masturbationCount ?? 0) > 0 {
                days.insert(calendar.startOfDay(for: checkIn.day))
            }
        case .reduce:
            // A day only counts as a setback once the weekly total goes over the limit.
            let logged = checkIns
                .filter { ($0.masturbationCount ?? 0) > 0 }
                .sorted { $0.day < $1.day }
            var weeklyTotals: [Date: Int] = [:]
            for checkIn in logged {
                guard let weekStart = calendar.dateInterval(of: .weekOfYear, for: checkIn.day)?.start else { continue }
                let total = weeklyTotals[weekStart, default: 0] + (checkIn.masturbationCount ?? 0)
                weeklyTotals[weekStart] = total
                if total > goal.weeklyLimit {
                    days.insert(calendar.startOfDay(for: checkIn.day))
                }
            }
        }
        return days
    }

    static func summarize(
        startDate: Date,
        setbackDays: Set<Date>,
        today: Date,
        calendar: Calendar
    ) -> StreakSummary {
        let start = calendar.startOfDay(for: startDate)
        let end = calendar.startOfDay(for: today)
        guard start <= end else { return .empty }

        var day = start
        var current = 0
        var longest = 0
        var aligned = 0
        var tracked = 0
        var setbacks = 0
        var lastSetback: Date?

        while day <= end {
            tracked += 1
            if setbackDays.contains(day) {
                setbacks += 1
                current = 0
                lastSetback = day
            } else {
                aligned += 1
                current += 1
                longest = max(longest, current)
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }

        return StreakSummary(
            current: current,
            longest: longest,
            alignedDays: aligned,
            trackedDays: tracked,
            setbackDays: setbacks,
            lastSetback: lastSetback
        )
    }

    /// Aligned days within a rolling window, e.g. "6 of the last 7 days". Unlike a streak,
    /// this recovers gradually after a setback instead of dropping to zero.
    static func alignedDays(
        inLast days: Int,
        startDate: Date,
        setbackDays: Set<Date>,
        today: Date,
        calendar: Calendar
    ) -> (aligned: Int, total: Int) {
        let window = DateRange.lastDays(days, endingAt: today, calendar: calendar)
        let start = calendar.startOfDay(for: startDate)
        let eligible = DateRange.days(in: window, calendar: calendar).filter { $0 >= start }
        let aligned = eligible.filter { !setbackDays.contains($0) }.count
        return (aligned, eligible.count)
    }
}
