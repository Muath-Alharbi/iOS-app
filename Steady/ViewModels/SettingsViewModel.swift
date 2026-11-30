import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class SettingsViewModel {
    var exportDocument: JSONExportDocument? = nil
    var isExporterPresented = false
    var error: AppError? = nil
    var notificationStatus: NotificationScheduler.Status = .notDetermined
    var statusMessage: String? = nil
    // MARK: Export

    func prepareExport(context: ModelContext, settings: AppSettings) {
        do {
            exportDocument = JSONExportDocument(data: try DataExporter.makeExport(context: context, settings: settings))
            isExporterPresented = true
        } catch {
            self.error = AppError(error, action: "Preparing the export")
        }
    }

    func handleExportResult(_ result: Result<URL, Error>) {
        switch result {
        case .success:
            statusMessage = "Export saved. The file isn't encrypted, so store it somewhere safe."
        case .failure(let error):
            if (error as NSError).code != NSUserCancelledError {
                self.error = AppError(error, action: "Saving the export")
            }
        }
        exportDocument = nil
    }

    // MARK: Delete

    /// Permanently deletes every record, resets preferences, and cancels reminders.
    func deleteAllData(context: ModelContext, settings: AppSettings, lockManager: AppLockManager) {
        do {
            try RecordStore(context: context).deleteAllRecords()
            NotificationScheduler.removeAll()
            lockManager.disableLock()
            settings.resetAll()
            try? PersistenceController.setExcludedFromBackup(settings.excludeFromBackup)
        } catch {
            self.error = AppError(error, action: "Deleting data")
        }
    }

    // MARK: Notifications

    func refreshNotificationStatus() async {
        notificationStatus = await NotificationScheduler.status()
    }

    enum Reminder {
        case checkIn
        case nightRoutine
    }

    /// Turns a reminder on (asking for permission first if needed) or off, then reschedules.
    func setReminder(_ reminder: Reminder, enabled: Bool, settings: AppSettings) async {
        if enabled {
            let granted = await NotificationScheduler.requestAuthorization()
            await refreshNotificationStatus()
            guard granted else {
                set(reminder, false, settings: settings)
                statusMessage = "Notifications are turned off for Steady. You can allow them in iOS Settings."
                return
            }
        }
        set(reminder, enabled, settings: settings)
        await reschedule(settings: settings)
    }

    private func set(_ reminder: Reminder, _ enabled: Bool, settings: AppSettings) {
        switch reminder {
        case .checkIn: settings.checkInReminderEnabled = enabled
        case .nightRoutine: settings.nightRemindersEnabled = enabled
        }
    }

    func reschedule(settings: AppSettings) async {
        do {
            try await NotificationScheduler.apply(settings.reminderPlan)
        } catch {
            self.error = AppError(error, action: "Scheduling reminders")
        }
    }

    // MARK: Backups

    func setExcludeFromBackup(_ excluded: Bool, settings: AppSettings) {
        do {
            try PersistenceController.setExcludedFromBackup(excluded)
            settings.excludeFromBackup = excluded
        } catch {
            self.error = AppError(error, action: "Updating backup settings")
        }
    }
}
