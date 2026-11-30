import Foundation

/// Short, responsible encouragement. No claims about hormones, "dopamine resets" or guaranteed
/// outcomes, and no shame. Messages describe skills and evidence-informed ideas.
enum MotivationLibrary {
    struct Message: Hashable, Sendable {
        let text: String
        let theme: String
    }

    static let messages: [Message] = [
        Message(text: "Urges rise, peak, and pass, like waves. You don't have to obey a wave to let it move through.", theme: "Urge surfing"),
        Message(text: "A hard day doesn't erase what you've practiced. Every skill you've built is still yours.", theme: "Relapse prevention"),
        Message(text: "Noticing a trigger is a skill, and you're practicing it every time you check in.", theme: "Awareness"),
        Message(text: "Habits are often cued by place and time. A small change to your environment can make the next choice easier.", theme: "Stimulus control"),
        Message(text: "You can have a thought without following it. \"I'm noticing the urge to…\" creates a little space.", theme: "ACT"),
        Message(text: "Progress here is rarely a straight line. Look at the trend, not one day.", theme: "Perspective"),
        Message(text: "A plan made in a calm moment is a gift to your future self in a harder one.", theme: "If–Then planning"),
        Message(text: "Rest, movement, and connection support self-regulation for many people. Small amounts count.", theme: "Foundations"),
        Message(text: "Being kind to yourself after a setback is linked with more motivation to improve, not less.", theme: "Self-compassion"),
        Message(text: "What matters to you this week? Let that guide one small choice today.", theme: "Values"),
        Message(text: "Curiosity beats criticism. \"What happened right before?\" teaches you more than \"What's wrong with me?\"", theme: "CBT"),
        Message(text: "Fighting a thought can make it louder. Making room for it, while choosing your actions, often works better.", theme: "Acceptance"),
        Message(text: "The first few minutes of an urge are usually the strongest. Time is on your side.", theme: "Urge surfing"),
        Message(text: "Changing rooms changes cues. Sometimes the most effective step is a literal one.", theme: "Stimulus control"),
        Message(text: "Your worth isn't measured in streaks. Consistency over months matters more than perfection.", theme: "Perspective"),
        Message(text: "Tonight's wind-down is part of tomorrow's resilience.", theme: "Sleep"),
        Message(text: "If this feels heavier than you can carry alone, talking to a professional is a strong, practical step.", theme: "Support"),
        Message(text: "Each time you pause before acting, you weaken the automatic link between cue and habit.", theme: "Habit change"),
    ]

    /// Stable message of the day: the same all day, changing daily.
    static func message(for date: Date, calendar: Calendar = .current) -> Message {
        let dayNumber = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        return messages[abs(dayNumber) % messages.count]
    }
}

/// Text for the guided 10-minute urge-surfing exercise, adapted from mindfulness-based
/// relapse prevention (Bowen, Chawla & Marlatt).
enum UrgeSurfingScript {
    struct Phase: Hashable, Sendable {
        let start: TimeInterval
        let title: String
        let guidance: String
        /// When true, the UI offers a quick intensity re-rating during this phase.
        let asksForRating: Bool
    }

    static let duration: TimeInterval = 600

    static let phases: [Phase] = [
        Phase(start: 0, title: "Arrive",
              guidance: "Find a comfortable position. You don't need to do anything about this urge right now. Just let yourself be here for a few minutes.",
              asksForRating: false),
        Phase(start: 45, title: "Breathe",
              guidance: "Breathe in gently for a count of four, and out slowly for six. Let the exhale be a little longer than the inhale. No need to force anything.",
              asksForRating: false),
        Phase(start: 120, title: "Locate the urge",
              guidance: "Where do you notice the urge in your body? Your chest, stomach, face, hands, or pelvis? Simply notice where it feels strongest.",
              asksForRating: false),
        Phase(start: 210, title: "Describe, don't judge",
              guidance: "Is the sensation warm, tight, buzzing, restless? Is it steady or pulsing? Label it silently: \"There's tension. There's restlessness.\"",
              asksForRating: false),
        Phase(start: 300, title: "Check in",
              guidance: "How strong is the urge right now, from 0 to 10? There's no right answer. You're just observing.",
              asksForRating: true),
        Phase(start: 345, title: "Ride the wave",
              guidance: "Urges tend to rise, crest, and fall. Use your breath like a surfboard. You're riding this wave, neither fighting it nor obeying it.",
              asksForRating: false),
        Phase(start: 450, title: "Notice thoughts",
              guidance: "Thoughts like \"just this once\" may show up. Notice them as thoughts: \"I'm having the thought that…\" You don't have to argue with them or follow them.",
              asksForRating: false),
        Phase(start: 525, title: "Notice change",
              guidance: "Has the sensation shifted at all, in where it is, how big it is, or how strong? Any change, even a small one, is worth noticing.",
              asksForRating: false),
        Phase(start: 570, title: "Choose your next step",
              guidance: "When you're ready, choose something that takes you somewhere else: another room, a walk, a page of a book. You've been riding this wave on purpose.",
              asksForRating: false),
    ]

    static func phaseIndex(at elapsed: TimeInterval) -> Int {
        phases.lastIndex { $0.start <= elapsed } ?? 0
    }

    static func phase(at elapsed: TimeInterval) -> Phase {
        phases[phaseIndex(at: elapsed)]
    }
}
