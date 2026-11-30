import Foundation
import Observation
import SwiftData

/// Guided, non-judgmental setback reflection based on relapse-prevention and CBT chain analysis.
@MainActor
@Observable
final class SetbackReflectionViewModel {
    enum Step: Int, CaseIterable {
        case pause
        case before
        case thoughts
        case adjust
        case restart

        var title: String {
            switch self {
            case .pause: "Take a breath"
            case .before: "What came before?"
            case .thoughts: "Thoughts and feelings"
            case .adjust: "Adjust your plan"
            case .restart: "Begin again"
            }
        }
    }

    var step: Step = .pause
    var eventDate: Date
    var isCloseCall = false
    var behavior: SetbackBehavior? = nil
    var trigger: UrgeTrigger? = nil
    var location: UrgeLocation? = nil
    var whatHappenedBefore = ""
    var thoughtsAndFeelings = ""
    var whatCouldHelp = ""
    var kindWords = ""
    var createPlan = true
    var planSituation = ""
    var planResponse = ""

    init(eventDate: Date = .now, trigger: UrgeTrigger? = nil) {
        self.eventDate = eventDate
        self.trigger = trigger
        if let trigger { applyTemplate(for: trigger) }
    }

    var progress: Double { Double(step.rawValue + 1) / Double(Step.allCases.count) }
    var isFirstStep: Bool { step == .pause }
    var isLastStep: Bool { step == .restart }

    func next() {
        guard let next = Step(rawValue: step.rawValue + 1) else { return }
        step = next
    }

    func back() {
        guard let previous = Step(rawValue: step.rawValue - 1) else { return }
        step = previous
    }

    func selectTrigger(_ trigger: UrgeTrigger) {
        self.trigger = trigger
        // Only prefill the plan if the person hasn't typed their own yet.
        if planSituation.isEmpty || planResponse.isEmpty || isTemplateText {
            applyTemplate(for: trigger)
        }
    }

    @ObservationIgnored private var lastTemplate: (situation: String, response: String)?

    private var isTemplateText: Bool {
        guard let lastTemplate else { return false }
        return planSituation == lastTemplate.situation && planResponse == lastTemplate.response
    }

    private func applyTemplate(for trigger: UrgeTrigger) {
        let template = trigger.planTemplate
        planSituation = template.situation
        planResponse = template.response
        lastTemplate = template
    }

    var canCreatePlan: Bool {
        !planSituation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !planResponse.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func save(context: ModelContext) throws {
        let entry = ReflectionEntry(kind: .setback, eventDate: min(eventDate, .now))
        entry.countsAsSetback = !isCloseCall
        entry.behavior = behavior
        entry.trigger = trigger
        entry.location = location
        entry.whatHappenedBefore = whatHappenedBefore.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.thoughtsAndFeelings = thoughtsAndFeelings.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.whatCouldHelp = whatCouldHelp.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.kindWords = kindWords.trimmingCharacters(in: .whitespacesAndNewlines)
        context.insert(entry)

        if createPlan && canCreatePlan {
            let plan = IfThenPlan(
                situation: planSituation.trimmingCharacters(in: .whitespacesAndNewlines),
                response: planResponse.trimmingCharacters(in: .whitespacesAndNewlines),
                trigger: trigger
            )
            context.insert(plan)
        }
        try context.save()
    }
}

/// Free-form journal entry with optional ACT/CBT prompts.
@MainActor
@Observable
final class JournalViewModel {
    static let prompts: [String] = [
        "What went well today, even if it was small?",
        "What matters most to me this week?",
        "When did I feel most like myself today?",
        "What was hard today, and how did I respond?",
        "What would I say to a friend going through what I'm going through?",
        "What do I want more of in my life right now?",
        "What's one thing I can make easier for tomorrow-me?",
    ]

    var prompt: String
    var text = ""

    init(prompt: String? = nil) {
        self.prompt = prompt ?? Self.prompts.randomElement() ?? Self.prompts[0]
    }

    var canSave: Bool { !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    func shufflePrompt() {
        let others = Self.prompts.filter { $0 != prompt }
        prompt = others.randomElement() ?? prompt
    }

    func save(context: ModelContext) throws {
        let entry = ReflectionEntry(kind: .journal)
        entry.prompt = prompt
        entry.body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        context.insert(entry)
        try context.save()
    }
}
