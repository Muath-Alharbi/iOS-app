#if DEBUG
import Foundation
import SwiftData

/// Deterministic random numbers so sample data looks the same on every run.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        // SplitMix64
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Realistic development data: about six weeks of check-ins, urges clustered in the evening
/// and worse after short sleep, a couple of setbacks with reflections, and some plans.
/// Only compiled into Debug builds.
@MainActor
enum SampleData {
    static func populate(_ context: ModelContext, settings: AppSettings? = nil, days: Int = 42, now: Date = .now) {
        var rng = SeededGenerator(seed: 42)
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        guard let start = calendar.date(byAdding: .day, value: -(days - 1), to: today) else { return }

        settings?.journeyStartDate = start

        let plans = [
            IfThenPlan(situation: "I feel an urge before sleeping", response: "I will leave my bedroom and read for 10 minutes", trigger: .beforeSleep),
            IfThenPlan(situation: "I feel bored", response: "I will go for a walk", trigger: .boredom),
            IfThenPlan(situation: "I encounter explicit content", response: "I will close it and leave the app", trigger: .sexualContent),
        ]
        plans[0].timesUsed = 6
        plans[1].timesUsed = 3
        for plan in plans { context.insert(plan) }

        let setbackOffsets: Set<Int> = [days - 30, days - 12]

        for offset in 0..<days {
            guard let day = calendar.date(byAdding: .day, value: offset, to: start) else { continue }
            let isToday = calendar.isDate(day, inSameDayAs: today)
            let weekday = calendar.component(.weekday, from: day)
            let weekend = weekday == 1 || weekday == 7

            let sleep = (Double(Int.random(in: 10...17, using: &rng)) / 2.0) - (weekend ? 0.5 : 0)
            let shortSleep = sleep < 6.5
            let stress = min(10, max(0, Int.random(in: 2...6, using: &rng) + (shortSleep ? 2 : 0) + (weekday == 2 ? 1 : 0)))
            let exercise = Bool.random(using: &rng) ? Int.random(in: 2...9, using: &rng) * 5 : 0

            // Today's check-in is left empty so the dashboard shows an actionable checklist.
            if !isToday {
                let checkIn = DailyCheckIn(day: day)
                checkIn.sleepHours = sleep
                checkIn.stressLevel = stress
                checkIn.exerciseMinutes = exercise
                checkIn.exposure = setbackOffsets.contains(offset) ? .viewed : (Int.random(in: 0..<8, using: &rng) == 0 ? .incidental : ExposureLevel.none)
                if settings?.goal.masturbationGoal != .notTracked {
                    checkIn.masturbationCount = setbackOffsets.contains(offset) ? 1 : 0
                }
                checkIn.copingActions = Int.random(in: 0..<3, using: &rng) == 0 ? [.walk] : []
                checkIn.completedChecklistIDs = ChecklistItem.defaults.map(\.id).filter { _ in Bool.random(using: &rng) }
                context.insert(checkIn)

                let log = NightRoutineLog(night: day)
                log.completedStepIDs = RoutineStep.defaults.map(\.id).filter { _ in Int.random(in: 0..<10, using: &rng) < 7 }
                log.enteredSleepMode = log.completedStepIDs.count >= 3
                context.insert(log)
            }

            // Urges: more likely in the evening and after short sleep.
            var urgeCount = Int.random(in: 0...1, using: &rng)
            if shortSleep { urgeCount += Int.random(in: 1...2, using: &rng) }
            if weekend { urgeCount += Int.random(in: 0...1, using: &rng) }
            if isToday { urgeCount = min(urgeCount, 1) }

            for index in 0..<urgeCount {
                let evening = Int.random(in: 0..<10, using: &rng) < 6
                let hour = evening ? Int.random(in: 21...23, using: &rng) : Int.random(in: 10...18, using: &rng)
                guard let timestamp = calendar.date(bySettingHour: hour, minute: Int.random(in: 0...59, using: &rng), second: 0, of: day),
                      timestamp <= now else { continue }

                let trigger: UrgeTrigger = evening
                    ? (Bool.random(using: &rng) ? .beforeSleep : .loneliness)
                    : [UrgeTrigger.boredom, .stress, .automatic, .sexualContent].randomElement(using: &rng) ?? .boredom
                let intensity = min(10, Int.random(in: 3...7, using: &rng) + (shortSleep ? 2 : 0))
                let surfed = Int.random(in: 0..<10, using: &rng) < 5
                let isSetback = setbackOffsets.contains(offset) && index == 0
                let outcome: UrgeOutcome = isSetback ? .actedOnIt : (surfed || Int.random(in: 0..<10, using: &rng) < 7 ? .navigated : .unsure)
                let actions: [CopingAction] = surfed
                    ? ([[.leaveRoom], [.read], [.walk], [.journal, .leaveRoom]] as [[CopingAction]]).randomElement(using: &rng) ?? []
                    : (Bool.random(using: &rng) ? [.physicalActivity] : [])

                let urge = UrgeEvent(
                    timestamp: timestamp,
                    intensity: intensity,
                    endIntensity: surfed ? max(0, intensity - Int.random(in: 2...4, using: &rng)) : nil,
                    trigger: trigger,
                    location: evening ? UrgeLocation.bedroom : ([UrgeLocation.livingSpace, .work, .outside].randomElement(using: &rng) ?? .livingSpace),
                    usedUrgeSurfing: surfed,
                    surfingSeconds: surfed ? Int.random(in: 240...600, using: &rng) : 0,
                    copingActions: actions,
                    outcome: outcome,
                    planID: trigger == .beforeSleep && surfed ? plans[0].id : nil
                )
                context.insert(urge)
            }

            if setbackOffsets.contains(offset) {
                let reflection = ReflectionEntry(kind: .setback, eventDate: calendar.date(bySettingHour: 23, minute: 40, second: 0, of: day) ?? day)
                reflection.countsAsSetback = true
                reflection.behavior = .pornography
                reflection.trigger = offset == days - 30 ? .loneliness : .beforeSleep
                reflection.location = .bedroom
                reflection.whatHappenedBefore = "Stayed up late scrolling in bed after a long, quiet day."
                reflection.thoughtsAndFeelings = "Tired and a bit lonely. Thought: \"I can't sleep anyway, so it doesn't matter.\""
                reflection.whatCouldHelp = "Phone charges in the kitchen. If I can't sleep, I read in the living room."
                reflection.kindWords = "One night doesn't undo weeks of practice."
                context.insert(reflection)
            }
        }

        let journal = ReflectionEntry(kind: .journal, eventDate: calendar.date(byAdding: .day, value: -3, to: now) ?? now)
        journal.prompt = "What went well this week?"
        journal.body = "Used the walk plan twice when bored after work. The evenings are easier when I start winding down by 10."
        context.insert(journal)

        try? context.save()
    }
}
#endif
