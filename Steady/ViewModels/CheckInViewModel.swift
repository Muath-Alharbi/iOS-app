import Foundation
import Observation
import SwiftData

/// Form state for the daily check-in (the habit tracker). Every field is optional.
@MainActor
@Observable
final class CheckInViewModel {
    var date: Date
    var sleepHours: Double? = nil
    var exerciseMinutes: Int? = nil
    var stressLevel: Int? = nil
    var exposure: ExposureLevel? = nil
    var masturbationCount: Int? = nil
    var copingActions: Set<CopingAction> = []
    var note = ""

    private(set) var isExisting = false
    @ObservationIgnored private var calendar: Calendar = .current

    init(date: Date = .now) {
        self.date = date
    }

    /// Loads the stored check-in for the selected day, if any.
    func load(context: ModelContext) {
        let store = RecordStore(context: context, calendar: calendar)
        guard let existing = try? store.existingCheckIn(for: date) else {
            reset()
            return
        }
        isExisting = true
        sleepHours = existing.sleepHours
        exerciseMinutes = existing.exerciseMinutes
        stressLevel = existing.stressLevel
        exposure = existing.exposure
        masturbationCount = existing.masturbationCount
        copingActions = Set(existing.copingActions)
        note = existing.note
    }

    private func reset() {
        isExisting = false
        sleepHours = nil
        exerciseMinutes = nil
        stressLevel = nil
        exposure = nil
        masturbationCount = nil
        copingActions = []
        note = ""
    }

    func toggle(_ action: CopingAction) {
        if copingActions.contains(action) { copingActions.remove(action) } else { copingActions.insert(action) }
    }

    /// Saves the check-in. Returns true when the logged behavior doesn't match the person's
    /// goal, so the UI can gently offer a reflection.
    @discardableResult
    func save(context: ModelContext, goal: GoalConfiguration, privateLoggingEnabled: Bool) throws -> Bool {
        let store = RecordStore(context: context, calendar: calendar)
        let checkIn = try store.checkIn(for: date)
        checkIn.sleepHours = sleepHours
        checkIn.exerciseMinutes = exerciseMinutes
        checkIn.stressLevel = stressLevel
        checkIn.exposure = exposure
        if privateLoggingEnabled {
            checkIn.masturbationCount = masturbationCount
        }
        checkIn.copingActions = Array(copingActions).sorted { $0.rawValue < $1.rawValue }
        checkIn.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        checkIn.updatedAt = .now
        try store.save()

        let viewedAgainstGoal = goal.avoidPornography && exposure == .viewed
        let masturbationAgainstGoal = privateLoggingEnabled && goal.masturbationGoal == .pause && (masturbationCount ?? 0) > 0
        return viewedAgainstGoal || masturbationAgainstGoal
    }
}
