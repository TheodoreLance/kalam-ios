import Foundation
import SwiftData

/// Manages shared App Group storage so both the main Kalam app and the
/// WidgetKit extension read/write the same SwiftData database, UserDefaults,
/// and recorded audio clips — including when re-signed via SideStore/AltStore.
enum AppGroup {
    static let defaultIdentifier = "group.com.kalam.arabicvault"
    static let currentWidgetWordIDKey = "kalam.widget.currentWordID"
    static let widgetHideMeaningKey = "kalam.widget.hideMeaning"
    static let hasSeededKey = "kalam.database.hasSeeded.v1"

    /// Resolves the active App Group identifier dynamically.
    /// SideStore and AltStore append a team suffix to App Group entitlements
    /// and inject `ALTAppGroups` into Info.plist; checking that first ensures
    /// the app and widget always share the exact same container.
    static var activeIdentifier: String {
        if let altGroups = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String],
           let first = altGroups.first,
           FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: first) != nil {
            return first
        }

        if let configured = Bundle.main.object(forInfoDictionaryKey: "KalamAppGroupID") as? String,
           !configured.isEmpty,
           FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: configured) != nil {
            return configured
        }

        return defaultIdentifier
    }

    /// Root directory for shared files (falls back to Application Support if
    /// running unsigned in a preview or simulator without entitlements).
    static var containerURL: URL {
        if let groupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: activeIdentifier
        ) {
            return groupURL
        }
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
    }

    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: activeIdentifier) ?? .standard
    }

    static var audioDirectoryURL: URL {
        let dir = containerURL.appendingPathComponent("Audio", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    static func audioFileURL(for fileName: String) -> URL {
        audioDirectoryURL.appendingPathComponent(fileName)
    }

    /// Creates the shared SwiftData `ModelContainer` backed by a SQLite store
    /// inside the App Group container.
    static func makeModelContainer() -> ModelContainer {
        let schema = Schema([VocabWord.self, MiniDialogue.self])
        let storeURL = containerURL.appendingPathComponent("KalamVault.store")

        let configuration = ModelConfiguration(
            "KalamVault",
            schema: schema,
            url: storeURL,
            allowsSave: true,
            cloudKitDatabase: .none
        )

        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            // Fallback to default in-container store if migration fails
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            do {
                return try ModelContainer(for: schema, configurations: [fallback])
            } catch {
                fatalError("Could not create SwiftData ModelContainer: \(error)")
            }
        }
    }
}
