import Foundation

// Pure value types shared by the persistence layer, the analytics engine and the UI.
// This file intentionally imports only Foundation so the analytics layer stays testable
// without SwiftUI or SwiftData.

/// What the person believes set off an urge.
enum UrgeTrigger: String, CaseIterable, Codable, Identifiable, Sendable {
    case boredom
    case stress
    case loneliness
    case beforeSleep
    case sexualContent
    case automatic
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .boredom: "Boredom"
        case .stress: "Stress"
        case .loneliness: "Loneliness"
        case .beforeSleep: "Before sleeping"
        case .sexualContent: "Sexual content"
        case .automatic: "Automatic habit"
        case .other: "Other"
        }
    }

    /// Lower-case phrase usable inside a sentence ("linked to boredom").
    var phrase: String {
        switch self {
        case .boredom: "boredom"
        case .stress: "stress"
        case .loneliness: "loneliness"
        case .beforeSleep: "the time before sleep"
        case .sexualContent: "encountering sexual content"
        case .automatic: "automatic, habitual behavior"
        case .other: "other situations"
        }
    }

    var symbol: String {
        switch self {
        case .boredom: "hourglass"
        case .stress: "waveform.path.ecg"
        case .loneliness: "person"
        case .beforeSleep: "moon.zzz"
        case .sexualContent: "eye.slash"
        case .automatic: "arrow.triangle.2.circlepath"
        case .other: "ellipsis.circle"
        }
    }

    /// A practical, stimulus-control or coping suggestion tailored to the trigger.
    var suggestion: String {
        switch self {
        case .boredom:
            "Prepare a short \"boredom menu\": three engaging things you can start in under a minute, like a walk, a call, or a hobby."
        case .stress:
            "When stress starts building, try a two-minute slow-breathing break or a short walk before it peaks."
        case .loneliness:
            "Plan a small moment of connection, like a message, a call, or time in a shared space, for the hours when loneliness tends to show up."
        case .beforeSleep:
            "Start your wind-down earlier and charge your phone outside the bedroom. The Night Routine tab can remind you."
        case .sexualContent:
            "Reduce cues: mute or unfollow accounts that lead there, consider content filters, and keep an If–Then plan for closing content quickly."
        case .automatic:
            "Add friction to the automatic path: move apps off the home screen, set screen-time limits, and change the routine that usually comes first."
        case .other:
            "Review your notes for these moments and write an If–Then plan for the most common situation."
        }
    }

    /// A default If–Then plan template for this trigger.
    var planTemplate: (situation: String, response: String) {
        switch self {
        case .boredom: ("I feel bored and restless", "I will go for a 10-minute walk or start something on my boredom menu")
        case .stress: ("I notice stress building up", "I will do two minutes of slow breathing, then a short walk")
        case .loneliness: ("I feel lonely", "I will message or call someone I trust")
        case .beforeSleep: ("I feel an urge before sleeping", "I will leave my bedroom and read for 10 minutes")
        case .sexualContent: ("I encounter explicit content", "I will close it immediately and leave the app")
        case .automatic: ("I catch myself reaching for my phone on autopilot", "I will put the phone down and stand up")
        case .other: ("I notice an urge", "I will pause, take five slow breaths, and change rooms")
        }
    }
}

/// Where the person was when the urge showed up (environmental cue).
enum UrgeLocation: String, CaseIterable, Codable, Identifiable, Sendable {
    case bedroom
    case bathroom
    case livingSpace
    case work
    case outside
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bedroom: "Bedroom"
        case .bathroom: "Bathroom"
        case .livingSpace: "Living space"
        case .work: "Work or study"
        case .outside: "Out and about"
        case .other: "Somewhere else"
        }
    }

    var symbol: String {
        switch self {
        case .bedroom: "bed.double"
        case .bathroom: "drop"
        case .livingSpace: "sofa"
        case .work: "briefcase"
        case .outside: "figure.walk"
        case .other: "mappin"
        }
    }

    var suggestion: String {
        switch self {
        case .bedroom:
            "Consider keeping the bedroom mainly for sleep: devices charge elsewhere, and you leave the room when an urge shows up."
        case .bathroom:
            "Leave your phone outside the bathroom so it's tied less to private browsing."
        case .livingSpace:
            "Set up your living space so screens face shared areas, and keep a book or hobby within reach."
        case .work:
            "Schedule short movement breaks during work or study. Long, unbroken screen sessions often come before automatic behavior."
        case .outside:
            "When you're out, an If–Then plan tied to that place can help you respond on purpose."
        case .other:
            "Note what these places have in common. Changing even one cue can make the next choice easier."
        }
    }
}

/// How an urge episode ended. Wording in the UI is deliberately non-judgmental.
enum UrgeOutcome: String, CaseIterable, Codable, Identifiable, Sendable {
    case navigated
    case actedOnIt
    case unsure

    var id: String { rawValue }

    var title: String {
        switch self {
        case .navigated: "I let it pass"
        case .actedOnIt: "I acted on it"
        case .unsure: "Still here / not sure"
        }
    }

    var shortTitle: String {
        switch self {
        case .navigated: "Navigated"
        case .actedOnIt: "Acted on it"
        case .unsure: "In progress"
        }
    }

    var symbol: String {
        switch self {
        case .navigated: "water.waves"
        case .actedOnIt: "arrow.uturn.backward.circle"
        case .unsure: "circle.dotted"
        }
    }
}

/// Alternative actions and coping skills.
enum CopingAction: String, CaseIterable, Codable, Identifiable, Sendable {
    case leaveRoom
    case walk
    case read
    case journal
    case physicalActivity
    case coldWater
    case reachOut
    case breathing
    case urgeSurfing

    var id: String { rawValue }

    var title: String {
        switch self {
        case .leaveRoom: "Leave the room"
        case .walk: "Go for a walk"
        case .read: "Read"
        case .journal: "Journal"
        case .physicalActivity: "Short workout"
        case .coldWater: "Splash cold water"
        case .reachOut: "Reach out to someone"
        case .breathing: "Slow breathing"
        case .urgeSurfing: "Urge surfing"
        }
    }

    var symbol: String {
        switch self {
        case .leaveRoom: "door.left.hand.open"
        case .walk: "figure.walk"
        case .read: "book"
        case .journal: "square.and.pencil"
        case .physicalActivity: "figure.strengthtraining.traditional"
        case .coldWater: "drop.halffull"
        case .reachOut: "message"
        case .breathing: "wind"
        case .urgeSurfing: "water.waves"
        }
    }

    var howTo: String {
        switch self {
        case .leaveRoom: "Changing rooms changes the cues around you. Go somewhere with more light or other people."
        case .walk: "Even 10 minutes outside or around your home gives the urge time to pass."
        case .read: "Pick up a paper book or something absorbing. Keep it within reach for moments like this."
        case .journal: "Write what you notice: the trigger, the feeling, what you want right now, and what you value."
        case .physicalActivity: "Try 20 squats, push-ups, or a minute of jumping jacks. Brief exercise can ease cravings for some people."
        case .coldWater: "Splash cool water on your face and take a few slow breaths."
        case .reachOut: "Send a message or call someone. You don't have to explain why."
        case .breathing: "Breathe in for 4, out for 6. A longer exhale often feels calming."
        case .urgeSurfing: "Observe the urge with curiosity as it rises, peaks, and falls."
        }
    }

    /// Alternatives offered after urge surfing. Surfing and breathing are recorded separately.
    static let alternatives: [CopingAction] = [.leaveRoom, .walk, .read, .journal, .physicalActivity, .coldWater, .reachOut]
}

/// Pornography exposure for a day. "Incidental" means content was encountered and closed,
/// which counts as a skill used, not a setback.
enum ExposureLevel: String, CaseIterable, Codable, Identifiable, Sendable {
    case none
    case incidental
    case viewed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: "None"
        case .incidental: "Encountered & closed"
        case .viewed: "Viewed"
        }
    }
}

/// The person's own goal for masturbation. "Not tracked" is a fully valid choice.
enum MasturbationGoal: String, CaseIterable, Codable, Identifiable, Sendable {
    case notTracked
    case pause
    case reduce

    var id: String { rawValue }

    var title: String {
        switch self {
        case .notTracked: "Not part of my goal"
        case .pause: "Take a break"
        case .reduce: "Reduce frequency"
        }
    }

    var explanation: String {
        switch self {
        case .notTracked: "Only pornography-related goals will be tracked."
        case .pause: "Track days without it, for as long as you choose."
        case .reduce: "Set a weekly limit that feels right for you. Days within the limit count as aligned."
        }
    }
}

/// What a setback reflection refers to.
enum SetbackBehavior: String, CaseIterable, Codable, Identifiable, Sendable {
    case pornography
    case masturbation
    case both
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pornography: "Pornography"
        case .masturbation: "Masturbation"
        case .both: "Both"
        case .other: "Something else"
        }
    }
}

enum ReflectionKind: String, Codable, Sendable {
    case setback
    case journal
}

/// Coarse time-of-day buckets used by the analytics engine.
enum TimeOfDayBucket: String, CaseIterable, Identifiable, Sendable {
    case morning
    case afternoon
    case evening
    case lateNight

    var id: String { rawValue }

    init(hour: Int) {
        switch hour {
        case 5..<12: self = .morning
        case 12..<17: self = .afternoon
        case 17..<21: self = .evening
        default: self = .lateNight
        }
    }

    var title: String {
        switch self {
        case .morning: "Morning"
        case .afternoon: "Afternoon"
        case .evening: "Evening"
        case .lateNight: "Late night"
        }
    }

    var rangeDescription: String {
        switch self {
        case .morning: "5 AM–12 PM"
        case .afternoon: "12–5 PM"
        case .evening: "5–9 PM"
        case .lateNight: "9 PM–5 AM"
        }
    }
}

/// The person's chosen goals. Stored in settings, used by the streak calculator.
struct GoalConfiguration: Codable, Equatable, Sendable {
    var avoidPornography: Bool
    var masturbationGoal: MasturbationGoal
    /// Weekly limit used when `masturbationGoal == .reduce`.
    var weeklyLimit: Int
    /// Personal target length for goal progress, in days.
    var targetDays: Int

    static let `default` = GoalConfiguration(
        avoidPornography: true,
        masturbationGoal: .notTracked,
        weeklyLimit: 2,
        targetDays: 30
    )

    var summary: String {
        var parts: [String] = []
        if avoidPornography { parts.append("Avoid pornography") }
        switch masturbationGoal {
        case .notTracked: break
        case .pause: parts.append("Take a break from masturbation")
        case .reduce: parts.append("Masturbation at most \(weeklyLimit)× per week")
        }
        return parts.isEmpty ? "Build healthier routines" : parts.joined(separator: " · ")
    }
}
