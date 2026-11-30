import Foundation

// Immutable, Sendable copies of persisted records. The analytics layer works only with
// these, which keeps it independent of SwiftData and easy to unit-test.

struct UrgeSnapshot: Hashable, Sendable {
    var timestamp: Date
    var intensity: Int
    var endIntensity: Int?
    var trigger: UrgeTrigger
    var location: UrgeLocation?
    var usedUrgeSurfing: Bool
    var copingActions: [CopingAction]
    var outcome: UrgeOutcome

    init(
        timestamp: Date,
        intensity: Int,
        endIntensity: Int? = nil,
        trigger: UrgeTrigger,
        location: UrgeLocation? = nil,
        usedUrgeSurfing: Bool = false,
        copingActions: [CopingAction] = [],
        outcome: UrgeOutcome = .unsure
    ) {
        self.timestamp = timestamp
        self.intensity = intensity
        self.endIntensity = endIntensity
        self.trigger = trigger
        self.location = location
        self.usedUrgeSurfing = usedUrgeSurfing
        self.copingActions = copingActions
        self.outcome = outcome
    }

    /// Any coping skill was used during this urge.
    var usedCoping: Bool { usedUrgeSurfing || !copingActions.isEmpty }
}

struct CheckInSnapshot: Hashable, Sendable {
    /// Start of the calendar day this check-in describes.
    var day: Date
    /// Sleep the night before, in hours.
    var sleepHours: Double?
    var exerciseMinutes: Int?
    var stressLevel: Int?
    var exposure: ExposureLevel?
    var masturbationCount: Int?
    var copingActions: [CopingAction]

    init(
        day: Date,
        sleepHours: Double? = nil,
        exerciseMinutes: Int? = nil,
        stressLevel: Int? = nil,
        exposure: ExposureLevel? = nil,
        masturbationCount: Int? = nil,
        copingActions: [CopingAction] = []
    ) {
        self.day = day
        self.sleepHours = sleepHours
        self.exerciseMinutes = exerciseMinutes
        self.stressLevel = stressLevel
        self.exposure = exposure
        self.masturbationCount = masturbationCount
        self.copingActions = copingActions
    }
}

struct SetbackSnapshot: Hashable, Sendable {
    var date: Date
    var trigger: UrgeTrigger?
    var behavior: SetbackBehavior?

    init(date: Date, trigger: UrgeTrigger? = nil, behavior: SetbackBehavior? = nil) {
        self.date = date
        self.trigger = trigger
        self.behavior = behavior
    }
}

/// Helpers for building calendar-aligned date ranges.
enum DateRange {
    /// The last `days` calendar days, including all of `now`'s day.
    static func lastDays(_ days: Int, endingAt now: Date, calendar: Calendar) -> DateInterval {
        let todayStart = calendar.startOfDay(for: now)
        let start = calendar.date(byAdding: .day, value: -(max(days, 1) - 1), to: todayStart) ?? todayStart
        let end = calendar.date(byAdding: .day, value: 1, to: todayStart) ?? now
        return DateInterval(start: start, end: end)
    }

    /// Every start-of-day contained in `interval`.
    static func days(in interval: DateInterval, calendar: Calendar) -> [Date] {
        var result: [Date] = []
        var day = calendar.startOfDay(for: interval.start)
        while day < interval.end {
            result.append(day)
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return result
    }

    /// Half-open containment check (`DateInterval.contains` is closed at the end).
    static func contains(_ interval: DateInterval, _ date: Date) -> Bool {
        date >= interval.start && date < interval.end
    }
}
