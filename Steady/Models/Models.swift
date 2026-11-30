import Foundation
import SwiftData

// SwiftData models. Enums are stored as raw strings so the schema stays simple and
// forward-compatible. Every property has a default value to make migrations painless.

@Model
final class UrgeEvent {
    var id: UUID = UUID()
    var timestamp: Date = Date.now
    var intensity: Int = 5
    var endIntensity: Int?
    var triggerRaw: String = UrgeTrigger.other.rawValue
    var triggerNote: String = ""
    var locationRaw: String?
    var usedUrgeSurfing: Bool = false
    var surfingSeconds: Int = 0
    var copingActionsRaw: [String] = []
    var outcomeRaw: String = UrgeOutcome.unsure.rawValue
    var note: String = ""
    var planID: UUID?

    init(
        timestamp: Date = .now,
        intensity: Int,
        endIntensity: Int? = nil,
        trigger: UrgeTrigger,
        triggerNote: String = "",
        location: UrgeLocation? = nil,
        usedUrgeSurfing: Bool = false,
        surfingSeconds: Int = 0,
        copingActions: [CopingAction] = [],
        outcome: UrgeOutcome = .unsure,
        note: String = "",
        planID: UUID? = nil
    ) {
        self.id = UUID()
        self.timestamp = timestamp
        self.intensity = intensity
        self.endIntensity = endIntensity
        self.triggerRaw = trigger.rawValue
        self.triggerNote = triggerNote
        self.locationRaw = location?.rawValue
        self.usedUrgeSurfing = usedUrgeSurfing
        self.surfingSeconds = surfingSeconds
        self.copingActionsRaw = copingActions.map(\.rawValue)
        self.outcomeRaw = outcome.rawValue
        self.note = note
        self.planID = planID
    }

    var trigger: UrgeTrigger {
        get { UrgeTrigger(rawValue: triggerRaw) ?? .other }
        set { triggerRaw = newValue.rawValue }
    }

    var location: UrgeLocation? {
        get { locationRaw.flatMap(UrgeLocation.init(rawValue:)) }
        set { locationRaw = newValue?.rawValue }
    }

    var outcome: UrgeOutcome {
        get { UrgeOutcome(rawValue: outcomeRaw) ?? .unsure }
        set { outcomeRaw = newValue.rawValue }
    }

    var copingActions: [CopingAction] {
        get { copingActionsRaw.compactMap(CopingAction.init(rawValue:)) }
        set { copingActionsRaw = newValue.map(\.rawValue) }
    }

    var snapshot: UrgeSnapshot {
        UrgeSnapshot(
            timestamp: timestamp,
            intensity: intensity,
            endIntensity: endIntensity,
            trigger: trigger,
            location: location,
            usedUrgeSurfing: usedUrgeSurfing,
            copingActions: copingActions,
            outcome: outcome
        )
    }
}

@Model
final class DailyCheckIn {
    /// Start of the calendar day this check-in describes. One check-in per day.
    @Attribute(.unique) var day: Date = Date.now
    var sleepHours: Double?
    var exerciseMinutes: Int?
    var stressLevel: Int?
    var exposureRaw: String?
    var masturbationCount: Int?
    var copingActionsRaw: [String] = []
    var completedChecklistIDs: [String] = []
    var note: String = ""
    var updatedAt: Date = Date.now

    init(day: Date) {
        self.day = day
    }

    var exposure: ExposureLevel? {
        get { exposureRaw.flatMap(ExposureLevel.init(rawValue:)) }
        set { exposureRaw = newValue?.rawValue }
    }

    var copingActions: [CopingAction] {
        get { copingActionsRaw.compactMap(CopingAction.init(rawValue:)) }
        set { copingActionsRaw = newValue.map(\.rawValue) }
    }

    /// True when any of the behavioral tracking fields have been filled in.
    var hasTrackingData: Bool {
        sleepHours != nil || exerciseMinutes != nil || stressLevel != nil || exposureRaw != nil
            || masturbationCount != nil || !copingActionsRaw.isEmpty || !note.isEmpty
    }

    var snapshot: CheckInSnapshot {
        CheckInSnapshot(
            day: day,
            sleepHours: sleepHours,
            exerciseMinutes: exerciseMinutes,
            stressLevel: stressLevel,
            exposure: exposure,
            masturbationCount: masturbationCount,
            copingActions: copingActions
        )
    }
}

@Model
final class ReflectionEntry {
    var id: UUID = UUID()
    var createdAt: Date = Date.now
    /// When the reflected-on event happened (may be earlier than `createdAt`).
    var eventDate: Date = Date.now
    var kindRaw: String = ReflectionKind.journal.rawValue
    /// Whether this setback counts against the goal (false for "close calls").
    var countsAsSetback: Bool = false
    var behaviorRaw: String?
    var triggerRaw: String?
    var locationRaw: String?
    var prompt: String = ""
    var whatHappenedBefore: String = ""
    var thoughtsAndFeelings: String = ""
    var whatCouldHelp: String = ""
    var kindWords: String = ""
    var body: String = ""

    init(kind: ReflectionKind, eventDate: Date = .now) {
        self.id = UUID()
        self.createdAt = .now
        self.eventDate = eventDate
        self.kindRaw = kind.rawValue
    }

    var kind: ReflectionKind {
        get { ReflectionKind(rawValue: kindRaw) ?? .journal }
        set { kindRaw = newValue.rawValue }
    }

    var behavior: SetbackBehavior? {
        get { behaviorRaw.flatMap(SetbackBehavior.init(rawValue:)) }
        set { behaviorRaw = newValue?.rawValue }
    }

    var trigger: UrgeTrigger? {
        get { triggerRaw.flatMap(UrgeTrigger.init(rawValue:)) }
        set { triggerRaw = newValue?.rawValue }
    }

    var location: UrgeLocation? {
        get { locationRaw.flatMap(UrgeLocation.init(rawValue:)) }
        set { locationRaw = newValue?.rawValue }
    }

    /// Snapshot for streak and analytics, or nil when this entry doesn't count as a setback.
    var setbackSnapshot: SetbackSnapshot? {
        guard kind == .setback, countsAsSetback else { return nil }
        return SetbackSnapshot(date: eventDate, trigger: trigger, behavior: behavior)
    }

    var previewText: String {
        let candidates = [body, whatHappenedBefore, thoughtsAndFeelings, whatCouldHelp]
        return candidates.first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ?? ""
    }
}

@Model
final class IfThenPlan {
    var id: UUID = UUID()
    var createdAt: Date = Date.now
    var situation: String = ""
    var response: String = ""
    var triggerRaw: String?
    var isActive: Bool = true
    var timesUsed: Int = 0
    var lastUsedAt: Date?

    init(situation: String, response: String, trigger: UrgeTrigger? = nil) {
        self.id = UUID()
        self.createdAt = .now
        self.situation = situation
        self.response = response
        self.triggerRaw = trigger?.rawValue
    }

    var trigger: UrgeTrigger? {
        get { triggerRaw.flatMap(UrgeTrigger.init(rawValue:)) }
        set { triggerRaw = newValue?.rawValue }
    }

    func markUsed(at date: Date = .now) {
        timesUsed += 1
        lastUsedAt = date
    }
}

@Model
final class NightRoutineLog {
    /// Start of the day on which the evening began.
    @Attribute(.unique) var night: Date = Date.now
    var completedStepIDs: [String] = []
    var enteredSleepMode: Bool = false
    var updatedAt: Date = Date.now

    init(night: Date) {
        self.night = night
    }
}
