import AppIntents
import Foundation
import SwiftData
import WidgetKit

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
        // Reset peek/hide state if active
        defaults.set(false, forKey: AppGroup.widgetHideMeaningKey)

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
        let currentlyHidden = defaults.bool(forKey: AppGroup.widgetHideMeaningKey)
        defaults.set(!currentlyHidden, forKey: AppGroup.widgetHideMeaningKey)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
