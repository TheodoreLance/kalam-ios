import AppIntents
import Foundation
import SwiftData
import WidgetKit

enum QuickAddLaunchKey {
    static let pendingAction = "kalam.launch.pendingAction"
}

/// Shared helper so widget flashcard reviews ("I Know" / "Keep Studying") count toward daily goal, streak, and XP.
private enum WidgetPracticeRecorder {
    static func recordReview(xp: Int) {
        let d = AppGroup.sharedDefaults
        let today = dayString(for: Date())
        let storedDay = d.string(forKey: ThemeStore.todayReviewsDayKey) ?? ""
        let currentTodayCount = (storedDay == today) ? d.integer(forKey: ThemeStore.todayReviewsKey) : 0
        let newTodayCount = currentTodayCount + 1

        d.set(today, forKey: ThemeStore.todayReviewsDayKey)
        d.set(newTodayCount, forKey: ThemeStore.todayReviewsKey)

        let currentXP = d.integer(forKey: ThemeStore.totalXPKey)
        d.set(currentXP + xp, forKey: ThemeStore.totalXPKey)

        let goal = d.object(forKey: ThemeStore.dailyStreakGoalKey) == nil ? 20 : max(1, d.integer(forKey: ThemeStore.dailyStreakGoalKey))
        let quizGoal = d.object(forKey: ThemeStore.dailyQuizGoalKey) == nil ? 8 : max(1, d.integer(forKey: ThemeStore.dailyQuizGoalKey))
        let storedQuizDay = d.string(forKey: ThemeStore.todayQuizzesDayKey) ?? ""
        let todayQuizzes = (storedQuizDay == today) ? d.integer(forKey: ThemeStore.todayQuizzesKey) : 0
        let lastStreakDay = d.string(forKey: ThemeStore.lastStreakDayKey) ?? ""
        if newTodayCount >= goal && todayQuizzes >= quizGoal && lastStreakDay != today {
            let newStreak = d.integer(forKey: ThemeStore.currentStreakKey) + 1
            let longest = max(d.integer(forKey: ThemeStore.longestStreakKey), newStreak)
            d.set(newStreak, forKey: ThemeStore.currentStreakKey)
            d.set(longest, forKey: ThemeStore.longestStreakKey)
            d.set(today, forKey: ThemeStore.lastStreakDayKey)
            d.set(currentXP + xp + 25, forKey: ThemeStore.totalXPKey)

            let currentHearts = d.object(forKey: ThemeStore.dailyHeartsKey) == nil ? 3 : d.integer(forKey: ThemeStore.dailyHeartsKey)
            if currentHearts < 3 {
                d.set(min(3, currentHearts + 1), forKey: ThemeStore.dailyHeartsKey)
            }
        }
    }

    private static func dayString(for date: Date) -> String {
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 0, comps.month ?? 0, comps.day ?? 0)
    }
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

/// Flashcard-style "I Know" action directly from the Home Screen widget (3/3 AR->EN + 3/3 EN->AR promotes to Mastered).
struct WidgetKnowItIntent: AppIntent {
    static var title: LocalizedStringResource = "I Know This Word"
    static var description = IntentDescription("Marks the displayed word as known in the current direction and advances to the next word.")

    @Parameter(title: "Word ID")
    var wordID: String

    @Parameter(title: "Direction")
    var directionRaw: String

    init() {
        self.wordID = ""
        self.directionRaw = StudyDirection.arToEn.rawValue
    }

    init(wordID: String, direction: StudyDirection = .arToEn) {
        self.wordID = wordID
        self.directionRaw = direction.rawValue
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        let container = AppGroup.makeModelContainer()
        let context = container.mainContext
        let defaults = AppGroup.sharedDefaults

        let words = (try? context.fetch(FetchDescriptor<VocabWord>())) ?? []
        let targetUUID = UUID(uuidString: wordID)
        let direction = StudyDirection(rawValue: directionRaw) ?? .arToEn
        var xp = 15

        if let targetUUID, let match = words.first(where: { $0.id == targetUUID }) {
            let justMastered = match.markKnowIt(direction: direction)
            if justMastered { xp = 25 }
            try? context.save()
        }

        WidgetPracticeRecorder.recordReview(xp: xp)

        if let nextWord = VocabWord.pickWeightedWord(from: words, excluding: targetUUID) {
            defaults.set(nextWord.id.uuidString, forKey: AppGroup.currentWidgetWordIDKey)
            defaults.set(nextWord.recommendedDirection.rawValue, forKey: "kalam.widget.currentDirection")
        } else {
            defaults.removeObject(forKey: AppGroup.currentWidgetWordIDKey)
        }
        defaults.set(true, forKey: AppGroup.widgetHideMeaningKey)

        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// Flashcard-style "Keep Studying" action directly from the Home Screen widget.
struct WidgetStillLearningIntent: AppIntent {
    static var title: LocalizedStringResource = "Keep Studying This Word"
    static var description = IntentDescription("Marks the displayed word for more practice and advances to the next word.")

    @Parameter(title: "Word ID")
    var wordID: String

    @Parameter(title: "Direction")
    var directionRaw: String

    init() {
        self.wordID = ""
        self.directionRaw = StudyDirection.arToEn.rawValue
    }

    init(wordID: String, direction: StudyDirection = .arToEn) {
        self.wordID = wordID
        self.directionRaw = direction.rawValue
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        let container = AppGroup.makeModelContainer()
        let context = container.mainContext
        let defaults = AppGroup.sharedDefaults

        let words = (try? context.fetch(FetchDescriptor<VocabWord>())) ?? []
        let targetUUID = UUID(uuidString: wordID)
        let direction = StudyDirection(rawValue: directionRaw) ?? .arToEn

        if let targetUUID, let match = words.first(where: { $0.id == targetUUID }) {
            match.markStillLearning(direction: direction)
            try? context.save()
        }

        WidgetPracticeRecorder.recordReview(xp: 10)

        if let nextWord = VocabWord.pickWeightedWord(from: words, excluding: targetUUID) {
            defaults.set(nextWord.id.uuidString, forKey: AppGroup.currentWidgetWordIDKey)
            defaults.set(nextWord.recommendedDirection.rawValue, forKey: "kalam.widget.currentDirection")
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
