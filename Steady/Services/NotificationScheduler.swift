import Foundation
import UserNotifications

/// Local notifications only. Content is deliberately generic so nothing sensitive appears on
/// the lock screen, and a hidden-preview placeholder is registered for extra discretion.
enum NotificationScheduler {
    static let categoryIdentifier = "steady.discreet"
    private static let threadIdentifier = "steady.reminders"
    private static let checkInIdentifier = "steady.checkin"
    private static let routinePrefix = "steady.routine."

    enum Status: Sendable {
        case notDetermined
        case denied
        case allowed
    }

    static func registerCategories() {
        let category = UNNotificationCategory(
            identifier: categoryIdentifier,
            actions: [],
            intentIdentifiers: [],
            hiddenPreviewsBodyPlaceholder: "Reminder",
            options: []
        )
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    static func status() async -> Status {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined: return .notDetermined
        case .denied: return .denied
        default: return .allowed
        }
    }

    /// Asks for permission if needed. Returns whether notifications may be delivered.
    static func requestAuthorization() async -> Bool {
        switch await status() {
        case .allowed:
            return true
        case .denied:
            return false
        case .notDetermined:
            do {
                return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
            } catch {
                return false
            }
        }
    }

    /// Replaces all pending reminders with ones matching `plan`.
    static func apply(_ plan: ReminderPlan) async throws {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard plan.checkInEnabled || plan.nightEnabled else { return }
        guard await status() == .allowed else { return }

        if plan.checkInEnabled {
            try await center.add(request(
                identifier: checkInIdentifier,
                body: "A quiet moment to check in with yourself.",
                minutes: plan.checkInMinutes
            ))
        }

        if plan.nightEnabled {
            for step in plan.steps {
                // Generic wording on purpose: step titles are user-editable and could be personal.
                let body = step.minutesBefore == 0
                    ? "It's bedtime. Time to rest."
                    : "Your evening routine: the next step starts now (\(step.minutesBefore) min before bed)."
                try await center.add(request(
                    identifier: routinePrefix + step.id,
                    body: body,
                    minutes: plan.bedtimeMinutes - step.minutesBefore
                ))
            }
        }
    }

    static func removeAll() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }

    private static func request(identifier: String, body: String, minutes: Int) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = "Steady"
        content.body = body
        content.sound = .default
        content.categoryIdentifier = categoryIdentifier
        content.threadIdentifier = threadIdentifier
        let trigger = UNCalendarNotificationTrigger(dateMatching: ClockTime.components(fromMinutes: minutes), repeats: true)
        return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
    }
}
