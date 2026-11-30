import AppIntents
import Foundation
import SwiftData
import WidgetKit

enum QuickAddLaunchKey {
    static let pendingAction = "kalam.launch.pendingAction"
}

/// Picks a new weighted-random unmastered word and updates all widgets.
struct NextWordIntent: AppIntent {
    static var title: LocalizedStringResource = "Next Arabic Word"
    static var description = IntentDescription("Cycles the Kalam widget to another word you are still learning.")

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        let container = AppGroup.makeModelContainer()
        let context = container.mainContext
        let defaults = AppGroup.sharedDefaults

        let descriptor = FetchDescriptor<VocabWord>()
        let words = (try? context.fetch(descriptor)) ?? []

        let currentID = defaults.string(forKey: AppGroup.currentWidgetWordIDKey)
            .flatMap(UUID.init(uuidString:))

        if let nextWord = VocabWord.pickWeightedWord(from: words, excluding: currentID) {
            defaults.set(nextWord.id.uuidString, forKey: AppGroup.currentWidgetWordIDKey)
        }
        // Always auto-hide English when advancing to a new word
        defaults.set(true, forKey: AppGroup.widgetHideMeaningKey)

        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// Marks the currently shown widget word as Mastered and advances to the next word.
struct MarkMasteredIntent: AppIntent {
    static var title: LocalizedStringResource = "Mark Word Mastered"
    static var description = IntentDescription("Marks the displayed Arabic word as mastered and shows a new word.")

    @Parameter(title: "Word ID")
    var wordID: String

    init() {
        self.wordID = ""
    }

    init(wordID: String) {
        self.wordID = wordID
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        let container = AppGroup.makeModelContainer()
        let context = container.mainContext
        let defaults = AppGroup.sharedDefaults

        let descriptor = FetchDescriptor<VocabWord>()
        let words = (try? context.fetch(descriptor)) ?? []

        let targetUUID = UUID(uuidString: wordID)
        if let targetUUID, let match = words.first(where: { $0.id == targetUUID }) {
            match.setMastered(true)
            try? context.save()
        }

        if let nextWord = VocabWord.pickWeightedWord(from: words, excluding: targetUUID) {
            defaults.set(nextWord.id.uuidString, forKey: AppGroup.currentWidgetWordIDKey)
        } else {
            defaults.removeObject(forKey: AppGroup.currentWidgetWordIDKey)
        }
        defaults.set(true, forKey: AppGroup.widgetHideMeaningKey)

        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// Toggles showing/hiding the English meaning directly inside the Home Screen widget for quick self-quizzing.
struct ToggleMeaningIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Meaning Visibility"
    static var description = IntentDescription("Shows or hides the English meaning on the widget.")

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        let defaults = AppGroup.sharedDefaults
        let currentlyHidden = defaults.object(forKey: AppGroup.widgetHideMeaningKey) == nil
            ? true
            : defaults.bool(forKey: AppGroup.widgetHideMeaningKey)
        defaults.set(!currentlyHidden, forKey: AppGroup.widgetHideMeaningKey)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// Opens Kalam directly to the big-text Quick-Add sheet (for Action Button, Control Center, & Siri).
struct QuickAddWordIntent: AppIntent {
    static var title: LocalizedStringResource = "Quick Add Arabic Word"
    static var description = IntentDescription("Opens Kalam straight to the Quick Add flashcard screen.")
    static var openAppWhenRun: Bool = true

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        AppGroup.sharedDefaults.set("add", forKey: QuickAddLaunchKey.pendingAction)
        return .result()
    }
}

/// Opens Kalam straight into Quick-Add with the microphone recording immediately.
struct RecordWordIntent: AppIntent {
    static var title: LocalizedStringResource = "Record Arabic Word"
    static var description = IntentDescription("Opens Kalam and starts recording a spoken pronunciation right away.")
    static var openAppWhenRun: Bool = true

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        AppGroup.sharedDefaults.set("record", forKey: QuickAddLaunchKey.pendingAction)
        return .result()
    }
}

/// Runs silently in the background inside an iOS Shortcuts "When App Is Opened" automation.
/// Returns `true` if the app is locked and needs a quiz, or `false` if still within its unlock timer.
struct AppLockCheckIntent: AppIntent {
    static var title: LocalizedStringResource = "Check App Lock & Quiz"
    static var description = IntentDescription("Checks silently in the background whether an app is locked. Returns True if a quiz is needed, or False if still unlocked.")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "App Name", default: "Instagram")
    var appName: String

    init() {
        self.appName = "Instagram"
    }

    init(appName: String) {
        self.appName = appName
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Bool> {
        let locked = AppLockStore.needsQuiz(for: appName)
        if locked {
            AppGroup.sharedDefaults.set(appName, forKey: AppLockStore.pendingAppKey)
        } else {
            AppGroup.sharedDefaults.removeObject(forKey: AppLockStore.pendingAppKey)
        }
        return .result(value: locked)
    }
}

/// Exposes 1-tap Kalam shortcuts automatically in iOS Shortcuts, Action Button, and Siri.
struct KalamShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: QuickAddWordIntent(),
            phrases: [
                "Add a word in \(.applicationName)",
                "Quick add Arabic word in \(.applicationName)"
            ],
            shortTitle: "Quick Add Word",
            systemImageName: "plus.circle.fill"
        )
        AppShortcut(
            intent: RecordWordIntent(),
            phrases: [
                "Record a word in \(.applicationName)",
                "Record Arabic in \(.applicationName)"
            ],
            shortTitle: "Record Arabic Word",
            systemImageName: "mic.circle.fill"
        )
        AppShortcut(
            intent: AppLockCheckIntent(),
            phrases: [
                "Unlock app with \(.applicationName)",
                "Check app lock in \(.applicationName)"
            ],
            shortTitle: "App Lock Quiz",
            systemImageName: "lock.shield.fill"
        )
    }
}
