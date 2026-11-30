import Foundation
import Observation
import SwiftData

struct NightProgress: Identifiable {
    var night: Date
    var fraction: Double
    var usedSleepMode: Bool
    var id: Date { night }
}

struct ScheduledRoutineStep: Identifiable {
    enum Status {
        case done
        case now
        case upcoming
        case missed
    }

    var step: RoutineStep
    var time: Date
    var status: Status
    var id: String { step.id }
}

@MainActor
@Observable
final class NightRoutineViewModel {
    var calendar: Calendar = .current

    /// The evening a moment belongs to (after midnight still counts as the previous evening).
    func evening(for now: Date) -> Date {
        Derived.eveningDay(for: now, calendar: calendar)
    }

    func bedtime(settings: AppSettings, now: Date) -> Date {
        ClockTime.date(fromMinutes: settings.bedtimeMinutes, on: evening(for: now), calendar: calendar)
    }

    func schedule(settings: AppSettings, log: NightRoutineLog?, now: Date) -> [ScheduledRoutineStep] {
        let bedtime = bedtime(settings: settings, now: now)
        let completed = Set(log?.completedStepIDs ?? [])
        let steps = settings.activeRoutineSteps
        return steps.enumerated().map { index, step in
            let time = bedtime.addingTimeInterval(TimeInterval(-step.minutesBefore * 60))
            let nextTime = index + 1 < steps.count
                ? bedtime.addingTimeInterval(TimeInterval(-steps[index + 1].minutesBefore * 60))
                : bedtime.addingTimeInterval(3 * 3600)
            let status: ScheduledRoutineStep.Status
            if completed.contains(step.id) {
                status = .done
            } else if now >= time && now < nextTime {
                status = .now
            } else if now < time {
                status = .upcoming
            } else {
                status = .missed
            }
            return ScheduledRoutineStep(step: step, time: time, status: status)
        }
    }

    func statusLine(settings: AppSettings, now: Date) -> String {
        let bedtime = bedtime(settings: settings, now: now)
        let interval = bedtime.timeIntervalSince(now)
        if interval > 0 {
            let formatter = DateComponentsFormatter()
            formatter.allowedUnits = interval >= 3600 ? [.hour, .minute] : [.minute]
            formatter.unitsStyle = .abbreviated
            return "Bedtime in \(formatter.string(from: interval) ?? "")"
        }
        return interval > -3 * 3600 ? "It's past bedtime. Rest is the next step." : "Tonight's routine starts later."
    }

    func toggle(_ step: RoutineStep, context: ModelContext, now: Date) throws {
        let store = RecordStore(context: context, calendar: calendar)
        let log = try store.routineLog(for: evening(for: now))
        if let index = log.completedStepIDs.firstIndex(of: step.id) {
            log.completedStepIDs.remove(at: index)
        } else {
            log.completedStepIDs.append(step.id)
        }
        log.updatedAt = .now
        try store.save()
    }

    func enterSleepMode(context: ModelContext, settings: AppSettings, now: Date) throws {
        let store = RecordStore(context: context, calendar: calendar)
        let log = try store.routineLog(for: evening(for: now))
        log.enteredSleepMode = true
        // Opening the sleep screen completes the "at bedtime" step(s).
        for step in settings.activeRoutineSteps where step.minutesBefore == 0 && !log.completedStepIDs.contains(step.id) {
            log.completedStepIDs.append(step.id)
        }
        log.updatedAt = .now
        try store.save()
    }

    /// Routine completion for each of the last 7 evenings.
    func recentNights(logs: [NightRoutineLog], settings: AppSettings, now: Date) -> [NightProgress] {
        let total = max(1, settings.activeRoutineSteps.count)
        let active = Set(settings.activeRoutineSteps.map(\.id))
        let tonight = evening(for: now)
        return (0..<7).reversed().compactMap { offset in
            guard let night = calendar.date(byAdding: .day, value: -offset, to: tonight) else { return nil }
            let log = logs.first { calendar.isDate($0.night, inSameDayAs: night) }
            let done = Set(log?.completedStepIDs ?? []).intersection(active).count
            return NightProgress(night: night, fraction: Double(done) / Double(total), usedSleepMode: log?.enteredSleepMode ?? false)
        }
    }
}
