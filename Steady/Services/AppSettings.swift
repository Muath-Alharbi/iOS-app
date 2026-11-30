import Foundation
import Observation

/// User preferences, persisted locally in UserDefaults. Nothing here leaves the device.
@MainActor
@Observable
final class AppSettings {
    private enum Key {
        static let onboarded = "settings.onboarded"
        static let startDate = "settings.startDate"
        static let goal = "settings.goal"
        static let privateLogging = "settings.privateLogging"
        static let appLock = "settings.appLock"
        static let lockGrace = "settings.lockGrace"
        static let discreetHome = "settings.discreetHome"
        static let appearance = "settings.appearance"
        static let bedtime = "settings.bedtimeMinutes"
        static let routine = "settings.routineSteps"
        static let checklist = "settings.checklist"
        static let checkInReminder = "settings.checkInReminder"
        static let checkInReminderTime = "settings.checkInReminderMinutes"
        static let nightReminders = "settings.nightReminders"
        static let excludeFromBackup = "settings.excludeFromBackup"

        static let all = [onboarded, startDate, goal, privateLogging, appLock, lockGrace, discreetHome, appearance,
                          bedtime, routine, checklist, checkInReminder, checkInReminderTime, nightReminders, excludeFromBackup]
    }

    @ObservationIgnored private let defaults: UserDefaults

    var hasCompletedOnboarding: Bool { didSet { defaults.set(hasCompletedOnboarding, forKey: Key.onboarded) } }
    /// The day tracking started. Used as the beginning of streaks and aligned-day counts.
    var journeyStartDate: Date { didSet { defaults.set(journeyStartDate, forKey: Key.startDate) } }
    var goal: GoalConfiguration { didSet { store(goal, forKey: Key.goal) } }
    /// Whether the optional, private masturbation logging field is shown.
    var allowsPrivateLogging: Bool { didSet { defaults.set(allowsPrivateLogging, forKey: Key.privateLogging) } }
    var appLockEnabled: Bool { didSet { defaults.set(appLockEnabled, forKey: Key.appLock) } }
    var lockGrace: LockGracePeriod { didSet { defaults.set(lockGrace.rawValue, forKey: Key.lockGrace) } }
    /// Blurs numbers on the Home screen until tapped.
    var discreetHome: Bool { didSet { defaults.set(discreetHome, forKey: Key.discreetHome) } }
    var appearance: AppearancePreference { didSet { defaults.set(appearance.rawValue, forKey: Key.appearance) } }
    /// Bedtime in minutes from midnight.
    var bedtimeMinutes: Int { didSet { defaults.set(bedtimeMinutes, forKey: Key.bedtime) } }
    var routineSteps: [RoutineStep] { didSet { store(routineSteps, forKey: Key.routine) } }
    var checklistItems: [ChecklistItem] { didSet { store(checklistItems, forKey: Key.checklist) } }
    var checkInReminderEnabled: Bool { didSet { defaults.set(checkInReminderEnabled, forKey: Key.checkInReminder) } }
    var checkInReminderMinutes: Int { didSet { defaults.set(checkInReminderMinutes, forKey: Key.checkInReminderTime) } }
    var nightRemindersEnabled: Bool { didSet { defaults.set(nightRemindersEnabled, forKey: Key.nightReminders) } }
    var excludeFromBackup: Bool { didSet { defaults.set(excludeFromBackup, forKey: Key.excludeFromBackup) } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        hasCompletedOnboarding = defaults.bool(forKey: Key.onboarded)
        journeyStartDate = defaults.object(forKey: Key.startDate) as? Date ?? .now
        goal = Self.load(GoalConfiguration.self, from: defaults, key: Key.goal) ?? .default
        allowsPrivateLogging = defaults.object(forKey: Key.privateLogging) as? Bool ?? true
        appLockEnabled = defaults.bool(forKey: Key.appLock)
        lockGrace = LockGracePeriod(rawValue: defaults.integer(forKey: Key.lockGrace)) ?? .immediately
        discreetHome = defaults.bool(forKey: Key.discreetHome)
        appearance = defaults.string(forKey: Key.appearance).flatMap(AppearancePreference.init(rawValue:)) ?? .dark
        bedtimeMinutes = defaults.object(forKey: Key.bedtime) as? Int ?? 23 * 60
        routineSteps = Self.load([RoutineStep].self, from: defaults, key: Key.routine) ?? RoutineStep.defaults
        checklistItems = Self.load([ChecklistItem].self, from: defaults, key: Key.checklist) ?? ChecklistItem.defaults
        checkInReminderEnabled = defaults.bool(forKey: Key.checkInReminder)
        checkInReminderMinutes = defaults.object(forKey: Key.checkInReminderTime) as? Int ?? 21 * 60
        nightRemindersEnabled = defaults.bool(forKey: Key.nightReminders)
        excludeFromBackup = defaults.object(forKey: Key.excludeFromBackup) as? Bool ?? true
    }

    // MARK: - Derived

    var enabledChecklistItems: [ChecklistItem] { checklistItems.filter(\.isEnabled) }

    /// Enabled routine steps, earliest first.
    var activeRoutineSteps: [RoutineStep] {
        routineSteps.filter(\.isEnabled).sorted { $0.minutesBefore > $1.minutesBefore }
    }

    var reminderPlan: ReminderPlan {
        ReminderPlan(
            checkInEnabled: checkInReminderEnabled,
            checkInMinutes: checkInReminderMinutes,
            nightEnabled: nightRemindersEnabled,
            bedtimeMinutes: bedtimeMinutes,
            steps: activeRoutineSteps
        )
    }

    // MARK: - Reset

    /// Restores every preference to its default. Used by "Delete all data".
    func resetAll() {
        for key in Key.all { defaults.removeObject(forKey: key) }
        hasCompletedOnboarding = false
        journeyStartDate = .now
        goal = .default
        allowsPrivateLogging = true
        appLockEnabled = false
        lockGrace = .immediately
        discreetHome = false
        appearance = .dark
        bedtimeMinutes = 23 * 60
        routineSteps = RoutineStep.defaults
        checklistItems = ChecklistItem.defaults
        checkInReminderEnabled = false
        checkInReminderMinutes = 21 * 60
        nightRemindersEnabled = false
        excludeFromBackup = true
        // didSet observers re-wrote some keys with defaults; clear again for a truly clean slate.
        for key in Key.all { defaults.removeObject(forKey: key) }
    }

    // MARK: - Codable storage

    private func store<T: Encodable>(_ value: T, forKey key: String) {
        do {
            defaults.set(try JSONEncoder().encode(value), forKey: key)
        } catch {
            assertionFailure("Failed to encode setting \(key): \(error)")
        }
    }

    private static func load<T: Decodable>(_ type: T.Type, from defaults: UserDefaults, key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
