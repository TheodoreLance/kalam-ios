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
    let notes: String
    let category: String
    let gender: WordGender
    let streak: Int
    let arToEnStreak: Int
    let enToArStreak: Int
    let direction: StudyDirection
    let isMastered: Bool
    let hideMeaning: Bool
    let learningRemaining: Int
    let masteredCount: Int
    let totalCount: Int
    let theme: KalamColorTheme
    let showArabic: Bool
    let showPronunciation: Bool

    static let placeholder = KalamWordEntry(
        date: .now,
        wordID: UUID().uuidString,
        franco: "7amdellah 3al salama",
        pronunciation: "Ham-del-lah al sa-la-ma",
        arabicScript: "الحمد لله على السلامة",
        meaning: "Welcome back / safe travels",
        notes: "Said when someone arrives safely from a trip",
        category: WordCategory.greetings.rawValue,
        gender: .neutral,
        streak: 1,
        arToEnStreak: 2,
        enToArStreak: 1,
        direction: .arToEn,
        isMastered: false,
        hideMeaning: true,
        learningRemaining: 102,
        masteredCount: 0,
        totalCount: 102,
        theme: .nileTeal,
        showArabic: true,
        showPronunciation: true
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

        SeedData.seedIfNeeded(in: context)

        let words = (try? context.fetch(FetchDescriptor<VocabWord>())) ?? []
        let masteredCount = words.filter(\.isMastered).count
        let learningCount = words.count - masteredCount
        // Auto-hide English by default unless explicitly revealed via eye toggle
        let hideMeaning = defaults.object(forKey: AppGroup.widgetHideMeaningKey) == nil
            ? true
            : defaults.bool(forKey: AppGroup.widgetHideMeaningKey)
        let theme = ThemeStore.currentTheme
        let showArabic = ThemeStore.widgetShowArabic
        let showPronunciation = ThemeStore.widgetShowPronunciation

        var chosen: VocabWord?
        if let savedID = defaults.string(forKey: AppGroup.currentWidgetWordIDKey),
           let uuid = UUID(uuidString: savedID),
           let match = words.first(where: { $0.id == uuid && (!$0.isMastered || learningCount == 0) }) {
            chosen = match
        }

        if chosen == nil {
            chosen = VocabWord.pickWeightedWord(from: words)
            if let chosen {
                defaults.set(chosen.id.uuidString, forKey: AppGroup.currentWidgetWordIDKey)
                defaults.set(chosen.recommendedDirection.rawValue, forKey: "kalam.widget.currentDirection")
            }
        }

        guard let word = chosen else {
            return .placeholder
        }

        let storedDir = defaults.string(forKey: "kalam.widget.currentDirection")
            .flatMap(StudyDirection.init(rawValue:)) ?? word.recommendedDirection

        return KalamWordEntry(
            date: date,
            wordID: word.id.uuidString,
            franco: word.franco,
            pronunciation: word.pronunciation,
            arabicScript: word.arabicScript,
            meaning: word.meaning,
            notes: word.notes,
            category: word.category,
            gender: word.gender,
            streak: word.streak,
            arToEnStreak: word.arToEnStreak,
            enToArStreak: word.enToArStreak,
            direction: storedDir,
            isMastered: word.isMastered,
            hideMeaning: hideMeaning,
            learningRemaining: learningCount,
            masteredCount: masteredCount,
            totalCount: words.count,
            theme: theme,
            showArabic: showArabic,
            showPronunciation: showPronunciation
        )
    }
}
