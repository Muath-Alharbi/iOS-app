import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// A complete, human-readable export of everything stored by the app.
struct ExportBundle: Codable {
    struct Settings: Codable {
        var journeyStartDate: Date
        var goal: GoalConfiguration
        var bedtimeMinutes: Int
        var routineSteps: [RoutineStep]
        var checklistItems: [ChecklistItem]
    }

    struct Urge: Codable {
        var timestamp: Date
        var intensity: Int
        var endIntensity: Int?
        var trigger: String
        var triggerNote: String
        var location: String?
        var usedUrgeSurfing: Bool
        var surfingSeconds: Int
        var copingActions: [String]
        var outcome: String
        var note: String
    }

    struct CheckIn: Codable {
        var day: Date
        var sleepHours: Double?
        var exerciseMinutes: Int?
        var stressLevel: Int?
        var pornographyExposure: String?
        var masturbationCount: Int?
        var copingActions: [String]
        var completedChecklist: [String]
        var note: String
    }

    struct Reflection: Codable {
        var createdAt: Date
        var eventDate: Date
        var kind: String
        var countsAsSetback: Bool
        var behavior: String?
        var trigger: String?
        var location: String?
        var prompt: String
        var whatHappenedBefore: String
        var thoughtsAndFeelings: String
        var whatCouldHelp: String
        var kindWords: String
        var body: String
    }

    struct Plan: Codable {
        var createdAt: Date
        var situation: String
        var response: String
        var trigger: String?
        var isActive: Bool
        var timesUsed: Int
    }

    struct NightLog: Codable {
        var night: Date
        var completedSteps: [String]
        var enteredSleepMode: Bool
    }

    var format = "steady-export"
    var version = 1
    var exportedAt: Date
    var settings: Settings
    var urges: [Urge]
    var checkIns: [CheckIn]
    var reflections: [Reflection]
    var plans: [Plan]
    var nightLogs: [NightLog]
}

@MainActor
enum DataExporter {
    static func makeExport(context: ModelContext, settings: AppSettings) throws -> Data {
        let urges = try context.fetch(FetchDescriptor<UrgeEvent>(sortBy: [SortDescriptor(\.timestamp)]))
        let checkIns = try context.fetch(FetchDescriptor<DailyCheckIn>(sortBy: [SortDescriptor(\.day)]))
        let reflections = try context.fetch(FetchDescriptor<ReflectionEntry>(sortBy: [SortDescriptor(\.createdAt)]))
        let plans = try context.fetch(FetchDescriptor<IfThenPlan>(sortBy: [SortDescriptor(\.createdAt)]))
        let nightLogs = try context.fetch(FetchDescriptor<NightRoutineLog>(sortBy: [SortDescriptor(\.night)]))

        let bundle = ExportBundle(
            exportedAt: .now,
            settings: .init(
                journeyStartDate: settings.journeyStartDate,
                goal: settings.goal,
                bedtimeMinutes: settings.bedtimeMinutes,
                routineSteps: settings.routineSteps,
                checklistItems: settings.checklistItems
            ),
            urges: urges.map {
                .init(timestamp: $0.timestamp, intensity: $0.intensity, endIntensity: $0.endIntensity,
                      trigger: $0.triggerRaw, triggerNote: $0.triggerNote, location: $0.locationRaw,
                      usedUrgeSurfing: $0.usedUrgeSurfing, surfingSeconds: $0.surfingSeconds,
                      copingActions: $0.copingActionsRaw, outcome: $0.outcomeRaw, note: $0.note)
            },
            checkIns: checkIns.map {
                .init(day: $0.day, sleepHours: $0.sleepHours, exerciseMinutes: $0.exerciseMinutes,
                      stressLevel: $0.stressLevel, pornographyExposure: $0.exposureRaw,
                      masturbationCount: $0.masturbationCount, copingActions: $0.copingActionsRaw,
                      completedChecklist: $0.completedChecklistIDs, note: $0.note)
            },
            reflections: reflections.map {
                .init(createdAt: $0.createdAt, eventDate: $0.eventDate, kind: $0.kindRaw,
                      countsAsSetback: $0.countsAsSetback, behavior: $0.behaviorRaw, trigger: $0.triggerRaw,
                      location: $0.locationRaw, prompt: $0.prompt, whatHappenedBefore: $0.whatHappenedBefore,
                      thoughtsAndFeelings: $0.thoughtsAndFeelings, whatCouldHelp: $0.whatCouldHelp,
                      kindWords: $0.kindWords, body: $0.body)
            },
            plans: plans.map {
                .init(createdAt: $0.createdAt, situation: $0.situation, response: $0.response,
                      trigger: $0.triggerRaw, isActive: $0.isActive, timesUsed: $0.timesUsed)
            },
            nightLogs: nightLogs.map {
                .init(night: $0.night, completedSteps: $0.completedStepIDs, enteredSleepMode: $0.enteredSleepMode)
            }
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(bundle)
    }

    static var defaultFilename: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return "steady-export-\(formatter.string(from: .now))"
    }
}

/// File wrapper used with `.fileExporter`.
struct JSONExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
