import Foundation
import SwiftData

/// Creates the local-only SwiftData store.
///
/// Privacy measures:
/// - CloudKit sync is explicitly disabled (`cloudKitDatabase: .none`).
/// - The store lives in its own directory with `completeUnlessOpen` file protection, so it is
///   encrypted at rest while the device is locked (unless the file is already open).
/// - The directory can be excluded from iCloud/computer backups (on by default).
enum PersistenceController {
    static var schema: Schema {
        Schema([
            UrgeEvent.self,
            DailyCheckIn.self,
            ReflectionEntry.self,
            IfThenPlan.self,
            NightRoutineLog.self,
        ])
    }

    static var storeDirectory: URL {
        URL.applicationSupportDirectory.appending(path: "PrivateStore", directoryHint: .isDirectory)
    }

    static var storeURL: URL {
        storeDirectory.appending(path: "steady.store", directoryHint: .notDirectory)
    }

    static func makeContainer(excludeFromBackup: Bool) throws -> ModelContainer {
        try prepareStoreDirectory(excludeFromBackup: excludeFromBackup)
        let configuration = ModelConfiguration(
            "Steady",
            schema: schema,
            url: storeURL,
            allowsSave: true,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    static func makeInMemoryContainer() throws -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    static func prepareStoreDirectory(excludeFromBackup: Bool) throws {
        let fileManager = FileManager.default
        let protection: [FileAttributeKey: Any] = [.protectionKey: FileProtectionType.completeUnlessOpen]
        try fileManager.createDirectory(at: storeDirectory, withIntermediateDirectories: true, attributes: protection)
        // Also apply to an already-existing directory (createDirectory ignores attributes then).
        try? fileManager.setAttributes(protection, ofItemAtPath: storeDirectory.path(percentEncoded: false))
        try setExcludedFromBackup(excludeFromBackup)
    }

    static func setExcludedFromBackup(_ excluded: Bool) throws {
        var url = storeDirectory
        var values = URLResourceValues()
        values.isExcludedFromBackup = excluded
        try url.setResourceValues(values)
    }

    /// Removes the store files from disk. Only used to recover from an unreadable store.
    static func destroyStoreFiles() throws {
        let fileManager = FileManager.default
        if fileManager.fileExists(atPath: storeDirectory.path(percentEncoded: false)) {
            try fileManager.removeItem(at: storeDirectory)
        }
    }
}

/// Builds the model container at launch and exposes failures to the UI instead of crashing.
@MainActor
@Observable
final class AppBootstrap {
    enum LoadState {
        case ready(ModelContainer)
        case failed(String)
    }

    private(set) var state: LoadState

    init(excludeFromBackup: Bool) {
        state = Self.load(excludeFromBackup: excludeFromBackup)
    }

    func retry(excludeFromBackup: Bool) {
        state = Self.load(excludeFromBackup: excludeFromBackup)
    }

    /// Last-resort recovery: deletes the unreadable local store and starts fresh.
    func resetStore(excludeFromBackup: Bool) {
        do {
            try PersistenceController.destroyStoreFiles()
            state = Self.load(excludeFromBackup: excludeFromBackup)
        } catch {
            state = .failed("The local store could not be removed: \(error.localizedDescription)")
        }
    }

    private static func load(excludeFromBackup: Bool) -> LoadState {
        do {
            return .ready(try PersistenceController.makeContainer(excludeFromBackup: excludeFromBackup))
        } catch {
            return .failed(error.localizedDescription)
        }
    }
}
