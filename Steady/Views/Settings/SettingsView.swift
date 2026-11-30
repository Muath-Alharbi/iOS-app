import SwiftData
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @Environment(AppSettings.self) private var settings
    @Environment(AppLockManager.self) private var lockManager

    @State private var viewModel = SettingsViewModel()
    @State private var confirmDelete = false
    @State private var confirmDeleteFinal = false
    @State private var lockBusy = false
    private let availability = BiometricAuthenticator.availability()

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            Form {
                Section("Your plan") {
                    NavigationLink {
                        GoalSettingsView()
                    } label: {
                        LabeledContent {
                            Text(settings.goal.summary).lineLimit(1)
                        } label: {
                            Label("Goals", systemImage: "scope")
                        }
                    }
                    NavigationLink {
                        ChecklistEditorView()
                    } label: {
                        Label("Daily checklist", systemImage: "checklist")
                    }
                    NavigationLink {
                        RoutineEditorView()
                    } label: {
                        Label("Night routine", systemImage: "moon.stars")
                    }
                    NavigationLink {
                        PlansListView()
                    } label: {
                        Label("If–Then plans", systemImage: "arrow.branch")
                    }
                }
                .listRowBackground(Theme.surface)

                Section {
                    Toggle(isOn: Binding(
                        get: { settings.checkInReminderEnabled },
                        set: { enabled in Task { await viewModel.setReminder(.checkIn, enabled: enabled, settings: settings) } }
                    )) {
                        Label("Daily check-in reminder", systemImage: "bell")
                    }
                    if settings.checkInReminderEnabled {
                        DatePicker(
                            "Time",
                            selection: Binding(
                                get: { ClockTime.date(fromMinutes: settings.checkInReminderMinutes, on: .now) },
                                set: { settings.checkInReminderMinutes = ClockTime.minutes(from: $0) }
                            ),
                            displayedComponents: .hourAndMinute
                        )
                        .onChange(of: settings.checkInReminderMinutes) {
                            Task { await viewModel.reschedule(settings: settings) }
                        }
                    }
                    Toggle(isOn: Binding(
                        get: { settings.nightRemindersEnabled },
                        set: { enabled in Task { await viewModel.setReminder(.nightRoutine, enabled: enabled, settings: settings) } }
                    )) {
                        Label("Night routine reminders", systemImage: "moon")
                    }
                    if viewModel.notificationStatus == .denied {
                        Button("Allow notifications in iOS Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }
                    }
                } header: {
                    Text("Reminders")
                } footer: {
                    Text("Local notifications only. They use neutral wording like \"A quiet moment to check in\" and never mention what the app is for.")
                }
                .listRowBackground(Theme.surface)

                Section {
                    Toggle(isOn: Binding(
                        get: { settings.appLockEnabled },
                        set: { enabled in toggleLock(enabled) }
                    )) {
                        Label("Lock with \(availability.methodName)", systemImage: availability.symbol)
                    }
                    .disabled(lockBusy || !availability.isAvailable)
                    if settings.appLockEnabled {
                        Picker("Require unlock", selection: $settings.lockGrace) {
                            ForEach(LockGracePeriod.allCases) { Text($0.title).tag($0) }
                        }
                        Button("Lock now") { lockManager.lockNow() }
                    }
                    Toggle(isOn: $settings.discreetHome) {
                        Label("Hide numbers on Home", systemImage: "eye.slash")
                    }
                    Toggle(isOn: Binding(
                        get: { settings.excludeFromBackup },
                        set: { viewModel.setExcludeFromBackup($0, settings: settings) }
                    )) {
                        Label("Exclude from device backups", systemImage: "externaldrive.badge.xmark")
                    }
                } header: {
                    Text("Privacy & security")
                } footer: {
                    Text(privacyFooter)
                }
                .listRowBackground(Theme.surface)

                Section("Appearance") {
                    Picker("Theme", selection: $settings.appearance) {
                        ForEach(AppearancePreference.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                .listRowBackground(Theme.surface)

                Section {
                    Button {
                        viewModel.prepareExport(context: modelContext, settings: settings)
                    } label: {
                        Label("Export my data (JSON)", systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) {
                        confirmDelete = true
                    } label: {
                        Label("Delete all data", systemImage: "trash")
                            .foregroundStyle(Theme.rose)
                    }
                } header: {
                    Text("Your data")
                } footer: {
                    if let message = viewModel.statusMessage {
                        Text(message)
                    } else {
                        Text("Exports are unencrypted. Store them somewhere safe. Deleting removes everything from this device permanently.")
                    }
                }
                .listRowBackground(Theme.surface)

                Section {
                    NavigationLink {
                        LearnLibraryView()
                    } label: {
                        Label("Learn", systemImage: "graduationcap")
                    }
                    NavigationLink {
                        AboutView()
                    } label: {
                        Label("About Steady & getting help", systemImage: "info.circle")
                    }
                }
                .listRowBackground(Theme.surface)

                #if DEBUG
                DeveloperSection()
                #endif
            }
            .listScreenStyle()
            .navigationTitle("Settings")
            .task { await viewModel.refreshNotificationStatus() }
            .fileExporter(
                isPresented: $viewModel.isExporterPresented,
                document: viewModel.exportDocument,
                contentType: .json,
                defaultFilename: DataExporter.defaultFilename
            ) { result in
                viewModel.handleExportResult(result)
            }
            .confirmationDialog("Delete all data?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Continue", role: .destructive) { confirmDeleteFinal = true }
            } message: {
                Text("This permanently deletes all urges, check-ins, reflections, plans, routines, and settings from this device.")
            }
            .alert("This can't be undone", isPresented: $confirmDeleteFinal) {
                Button("Delete everything", role: .destructive) {
                    viewModel.deleteAllData(context: modelContext, settings: settings, lockManager: lockManager)
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Consider exporting first if you might want this data later.")
            }
            .alert("App Lock", isPresented: Binding(
                get: { lockManager.errorMessage != nil && !lockManager.isLocked },
                set: { if !$0 { lockManager.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(lockManager.errorMessage ?? "")
            }
            .errorAlert($viewModel.error)
        }
    }

    private var privacyFooter: String {
        let backup = settings.excludeFromBackup
            ? "Your data is excluded from iCloud and computer backups, so it won't move to a new device unless you export it."
            : "Your data is included in encrypted device backups."
        return "Steady has no account, no analytics, no ads, and makes no network requests. The database is stored on-device with file protection. \(backup)"
    }

    private func toggleLock(_ enabled: Bool) {
        if enabled {
            lockBusy = true
            Task {
                _ = await lockManager.enableLock()
                lockBusy = false
            }
        } else {
            lockManager.disableLock()
        }
    }
}

#if DEBUG
/// Development-only tools. Not compiled into Release builds.
private struct DeveloperSection: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Section {
            Button("Load sample data") {
                SampleData.populate(modelContext, settings: settings)
            }
        } header: {
            Text("Developer")
        } footer: {
            Text("Debug builds only. Adds about six weeks of realistic sample entries.")
        }
        .listRowBackground(Theme.surface)
    }
}
#endif

#Preview {
    SettingsView()
        .previewEnvironment()
}
