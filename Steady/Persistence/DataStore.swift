import Foundation
import SwiftData

/// Small data-access helpers on top of a `ModelContext`.
@MainActor
struct RecordStore {
    let context: ModelContext
    var calendar: Calendar = .current

    /// The check-in for `date`'s calendar day, created if it doesn't exist yet.
    func checkIn(for date: Date) throws -> DailyCheckIn {
        let day = calendar.startOfDay(for: date)
        if let existing = try existingCheckIn(for: day) { return existing }
        let checkIn = DailyCheckIn(day: day)
        context.insert(checkIn)
        return checkIn
    }

    func existingCheckIn(for date: Date) throws -> DailyCheckIn? {
        let day = calendar.startOfDay(for: date)
        var descriptor = FetchDescriptor<DailyCheckIn>(predicate: #Predicate { $0.day == day })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    /// The routine log for the evening that `night` belongs to, created if needed.
    func routineLog(for night: Date) throws -> NightRoutineLog {
        let day = calendar.startOfDay(for: night)
        var descriptor = FetchDescriptor<NightRoutineLog>(predicate: #Predicate { $0.night == day })
        descriptor.fetchLimit = 1
        if let existing = try context.fetch(descriptor).first { return existing }
        let log = NightRoutineLog(night: day)
        context.insert(log)
        return log
    }

    func plan(id: UUID) throws -> IfThenPlan? {
        var descriptor = FetchDescriptor<IfThenPlan>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    func save() throws {
        if context.hasChanges {
            try context.save()
        }
    }

    /// Permanently removes every record from the store.
    func deleteAllRecords() throws {
        try context.delete(model: UrgeEvent.self)
        try context.delete(model: DailyCheckIn.self)
        try context.delete(model: ReflectionEntry.self)
        try context.delete(model: IfThenPlan.self)
        try context.delete(model: NightRoutineLog.self)
        try context.save()
    }
}

/// Shared derivations from raw model arrays used by several view models.
enum Derived {
    static func setbackDays(
        checkIns: [DailyCheckIn],
        reflections: [ReflectionEntry],
        goal: GoalConfiguration,
        calendar: Calendar = .current
    ) -> Set<Date> {
        StreakCalculator.setbackDays(
            checkIns: checkIns.map(\.snapshot),
            setbacks: reflections.compactMap(\.setbackSnapshot),
            goal: goal,
            calendar: calendar
        )
    }

    /// The evening a moment belongs to: before 5 AM still counts as the previous night.
    static func eveningDay(for date: Date, calendar: Calendar = .current) -> Date {
        let hour = calendar.component(.hour, from: date)
        let day = calendar.startOfDay(for: date)
        if hour < 5 {
            return calendar.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return day
    }
}
