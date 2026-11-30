import Foundation
import SwiftData
import WidgetKit

struct KalamWordEntry: TimelineEntry {
    let date: Date
    let wordID: String
    let franco: String
    let pronunciation: String
    let arabicScript: String
    let meaning: String
    let category: String
    let hideMeaning: Bool
    let learningRemaining: Int

    static let placeholder = KalamWordEntry(
        date: .now,
        wordID: UUID().uuidString,
        franco: "7amdellah 3al salama",
        pronunciation: "Ham-del-lah al sa-la-ma",
        arabicScript: "الحمد لله على السلامة",
        meaning: "Welcome back / safe travels",
        category: WordCategory.greetings.rawValue,
        hideMeaning: false,
        learningRemaining: 102
    )
}

struct KalamWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> KalamWordEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (KalamWordEntry) -> Void) {
        if context.isPreview {
            completion(.placeholder)
            return
        }
        Task { @MainActor in
            completion(loadCurrentEntry(at: Date()))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<KalamWordEntry>) -> Void) {
        Task { @MainActor in
            let now = Date()
            let current = loadCurrentEntry(at: now)
            let nextRefresh = Calendar.current.date(byAdding: .hour, value: 1, to: now) ?? now.addingTimeInterval(3600)
            let timeline = Timeline(entries: [current], policy: .after(nextRefresh))
            completion(timeline)
        }
    }

    @MainActor
    private func loadCurrentEntry(at date: Date) -> KalamWordEntry {
        let container = AppGroup.makeModelContainer()
        let context = container.mainContext
        let defaults = AppGroup.sharedDefaults

        // Ensure first-run widget shows seeded words even before user opens the app
        SeedData.seedIfNeeded(in: context)

        let words = (try? context.fetch(FetchDescriptor<VocabWord>())) ?? []
        let learningCount = words.filter { !$0.isMastered }.count
        let hideMeaning = defaults.bool(forKey: AppGroup.widgetHideMeaningKey)

        // Check if an interactive intent selected a specific word
        var chosen: VocabWord?
        if let savedID = defaults.string(forKey: AppGroup.currentWidgetWordIDKey),
           let uuid = UUID(uuidString: savedID),
           let match = words.first(where: { $0.id == uuid && (!$0.isMastered || learningCount == 0) }) {
            chosen = match
        }

        // Otherwise pick a weighted unmastered word and persist it
        if chosen == nil {
            chosen = VocabWord.pickWeightedWord(from: words)
            if let chosen {
                defaults.set(chosen.id.uuidString, forKey: AppGroup.currentWidgetWordIDKey)
            }
        }

        guard let word = chosen else {
            return .placeholder
        }

        return KalamWordEntry(
            date: date,
            wordID: word.id.uuidString,
            franco: word.franco,
            pronunciation: word.pronunciation,
            arabicScript: word.arabicScript,
            meaning: word.meaning,
            category: word.category,
            hideMeaning: hideMeaning,
            learningRemaining: learningCount
        )
    }
}
