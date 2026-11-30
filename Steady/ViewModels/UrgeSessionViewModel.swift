import Foundation
import Observation
import SwiftData

/// State machine for the "Manage an urge" flow:
/// intensity → trigger → choose a tool → (urge surfing | breathing) → alternatives → outcome → summary.
@MainActor
@Observable
final class UrgeSessionViewModel {
    enum Step: Int, CaseIterable, Comparable {
        case intensity
        case trigger
        case choose
        case surfing
        case breathing
        case alternatives
        case outcome
        case summary

        static func < (lhs: Step, rhs: Step) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    // MARK: Collected data

    var step: Step = .intensity
    var intensity = 5
    var trigger: UrgeTrigger? = nil
    var triggerNote = ""
    var location: UrgeLocation? = nil
    var selectedActions: Set<CopingAction> = []
    var outcome: UrgeOutcome? = nil
    var endIntensity: Int? = nil
    var note = ""
    private(set) var selectedPlanID: UUID? = nil
    private(set) var usedBreathing = false
    private(set) var savedUrgeID: UUID? = nil
    // MARK: Urge surfing timer

    let surfDuration = UrgeSurfingScript.duration
    private(set) var surfElapsed: TimeInterval = 0
    private(set) var isSurfing = false
    private(set) var isPaused = false
    private(set) var usedSurfing = false
    var midIntensity: Int? = nil
    @ObservationIgnored private var history: [Step] = []
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    @ObservationIgnored private var lastTick: Date? = nil
    let startedAt: Date

    init(startedAt: Date = .now) {
        self.startedAt = startedAt
    }

    // MARK: Navigation

    /// Progress through the core steps for the header indicator (0...1).
    var progress: Double {
        switch step {
        case .intensity: 0.1
        case .trigger: 0.25
        case .choose: 0.4
        case .surfing, .breathing: 0.6
        case .alternatives: 0.75
        case .outcome: 0.9
        case .summary: 1
        }
    }

    var canGoBack: Bool { !history.isEmpty && step != .summary }

    /// True once the person has entered anything worth saving.
    var hasMeaningfulInput: Bool { step > .intensity || trigger != nil }

    func go(to next: Step) {
        guard next != step else { return }
        history.append(step)
        step = next
    }

    func goBack() {
        guard let previous = history.popLast() else { return }
        if step == .surfing { pauseSurfing() }
        step = previous
    }

    func selectTrigger(_ trigger: UrgeTrigger) {
        self.trigger = trigger
    }

    func toggleAction(_ action: CopingAction) {
        if selectedActions.contains(action) {
            selectedActions.remove(action)
        } else {
            selectedActions.insert(action)
        }
    }

    func usePlan(_ plan: IfThenPlan) {
        selectedPlanID = plan.id
        go(to: .alternatives)
    }

    func startBreathing() {
        usedBreathing = true
        go(to: .breathing)
    }

    // MARK: Surfing

    var surfRemaining: TimeInterval { max(0, surfDuration - surfElapsed) }
    var surfProgress: Double { min(1, surfElapsed / surfDuration) }
    var currentPhaseIndex: Int { UrgeSurfingScript.phaseIndex(at: surfElapsed) }
    var currentPhase: UrgeSurfingScript.Phase { UrgeSurfingScript.phases[currentPhaseIndex] }
    var surfingFinished: Bool { surfElapsed >= surfDuration }

    func startSurfing() {
        usedSurfing = true
        surfElapsed = 0
        isPaused = false
        isSurfing = true
        go(to: .surfing)
        runTimer()
    }

    func togglePause() {
        if isPaused {
            isPaused = false
            runTimer()
        } else {
            pauseSurfing()
        }
    }

    func pauseSurfing() {
        isPaused = true
        stopTimer()
    }

    /// Ends the guided exercise (early or on completion) and moves to alternatives.
    func finishSurfing() {
        stopTimer()
        isSurfing = false
        if endIntensity == nil { endIntensity = midIntensity ?? intensity }
        go(to: .alternatives)
    }

    private func runTimer() {
        stopTimer()
        lastTick = .now
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(500))
                guard let self, !Task.isCancelled else { return }
                self.tick()
            }
        }
    }

    private func tick() {
        let now = Date.now
        if let lastTick { surfElapsed = min(surfDuration, surfElapsed + now.timeIntervalSince(lastTick)) }
        lastTick = now
        if surfElapsed >= surfDuration { stopTimer() }
    }

    private func stopTimer() {
        tickTask?.cancel()
        tickTask = nil
        lastTick = nil
    }

    /// Call when the session view disappears.
    func tearDown() {
        stopTimer()
    }

    // MARK: Outcome & persistence

    func chooseOutcome(_ outcome: UrgeOutcome, context: ModelContext) throws {
        self.outcome = outcome
        try save(context: context)
        go(to: .summary)
    }

    /// Saves (or updates) the urge record. Safe to call more than once.
    func save(context: ModelContext) throws {
        var actions = Array(selectedActions).sorted { $0.rawValue < $1.rawValue }
        if usedBreathing && !actions.contains(.breathing) { actions.append(.breathing) }

        let store = RecordStore(context: context)
        if let savedUrgeID {
            var descriptor = FetchDescriptor<UrgeEvent>(predicate: #Predicate { $0.id == savedUrgeID })
            descriptor.fetchLimit = 1
            if let existing = try context.fetch(descriptor).first {
                apply(to: existing, actions: actions)
                try store.save()
                return
            }
        }

        let event = UrgeEvent(timestamp: startedAt, intensity: intensity, trigger: trigger ?? .other)
        apply(to: event, actions: actions)
        context.insert(event)

        if let selectedPlanID, let plan = try store.plan(id: selectedPlanID) {
            plan.markUsed()
        }
        try store.save()
        savedUrgeID = event.id
    }

    private func apply(to event: UrgeEvent, actions: [CopingAction]) {
        event.intensity = intensity
        event.endIntensity = endIntensity
        event.trigger = trigger ?? .other
        event.triggerNote = triggerNote.trimmingCharacters(in: .whitespacesAndNewlines)
        event.location = location
        event.usedUrgeSurfing = usedSurfing
        event.surfingSeconds = Int(surfElapsed)
        event.copingActions = actions
        event.outcome = outcome ?? .unsure
        event.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        event.planID = selectedPlanID
    }

    // MARK: Copy

    var summaryTitle: String {
        switch outcome ?? .unsure {
        case .navigated: "You rode the wave"
        case .actedOnIt: "Thank you for logging this"
        case .unsure: "You can come back anytime"
        }
    }

    var summaryMessage: String {
        switch outcome ?? .unsure {
        case .navigated:
            "You noticed an urge, stayed with it, and chose your response. That's the core skill, and it tends to get easier with practice."
        case .actedOnIt:
            "That's okay. This is information, not a verdict, and everything you've practiced still counts. If you'd like, take two minutes to look at what happened just before. It's how plans get better."
        case .unsure:
            "Urges usually fade with time. You can return to breathing or an alternative action whenever you need, and your entry has been saved."
        }
    }

    var intensityChangeDescription: String? {
        guard let endIntensity, usedSurfing || usedBreathing else { return nil }
        if endIntensity < intensity { return "Intensity went from \(intensity) to \(endIntensity)." }
        if endIntensity == intensity { return "Intensity stayed at \(intensity). Riding it out still counts." }
        return "Intensity rose from \(intensity) to \(endIntensity). Some waves build before they break."
    }
}
