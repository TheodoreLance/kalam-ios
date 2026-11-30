import Foundation
import SwiftData

/// Speaker/recipient gender applicability in Egyptian Arabic.
enum WordGender: String, CaseIterable, Identifiable, Codable {
    case neutral = "neutral"
    case masculine = "masculine"
    case feminine = "feminine"
    case both = "both"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .neutral: return ""
        case .masculine: return "♂"
        case .feminine: return "♀"
        case .both: return "♂/♀"
        }
    }

    var label: String {
        switch self {
        case .neutral: return "Neutral"
        case .masculine: return "To a Guy (♂)"
        case .feminine: return "To a Girl (♀)"
        case .both: return "Both Forms (♂/♀)"
        }
    }

    var shortLabel: String {
        switch self {
        case .neutral: return "Neutral"
        case .masculine: return "♂ Guy"
        case .feminine: return "♀ Girl"
        case .both: return "♂/♀ Pair"
        }
    }
}

/// Built-in categories matching Egyptian Arabic study topics,
/// while still allowing custom category names in `VocabWord.category`.
enum WordCategory: String, CaseIterable, Identifiable {
    case greetings = "Greetings & Common Phrases"
    case romance = "Compliments & Romance"
    case actions = "Actions & Directions"
    case bodyParts = "Body Parts"
    case food = "Food & Drink"
    case clothing = "Clothing & Items"
    case peoplePlaces = "People, Animals & Places"
    case grammar = "Grammar, Time & Connectors"

    var id: String { rawValue }

    var shortName: String {
        switch self {
        case .greetings: return "Greetings"
        case .romance: return "Romance"
        case .actions: return "Actions"
        case .bodyParts: return "Body"
        case .food: return "Food"
        case .clothing: return "Clothing"
        case .peoplePlaces: return "People & Places"
        case .grammar: return "Grammar"
        }
    }

    var systemImage: String {
        switch self {
        case .greetings: return "hand.wave.fill"
        case .romance: return "heart.fill"
        case .actions: return "figure.walk"
        case .bodyParts: return "eye.fill"
        case .food: return "fork.knife"
        case .clothing: return "tshirt.fill"
        case .peoplePlaces: return "globe.europe.africa.fill"
        case .grammar: return "text.book.closed.fill"
        }
    }

    static func icon(for categoryName: String) -> String {
        WordCategory(rawValue: categoryName)?.systemImage ?? "tag.fill"
    }

    static func shortLabel(for categoryName: String) -> String {
        WordCategory(rawValue: categoryName)?.shortName ?? categoryName
    }
}

@Model
final class VocabWord {
    var id: UUID
    var franco: String
    var pronunciation: String
    var arabicScript: String
    var meaning: String
    var notes: String
    var category: String
    var audioFileName: String?

    // Gender tag & paired opposite-gender form (defaults guarantee zero-data-loss SwiftData migration)
    var genderRaw: String = WordGender.neutral.rawValue
    var counterpartFranco: String = ""
    var counterpartPronunciation: String = ""
    var counterpartArabicScript: String = ""

    // v2.0 fields (all defaulted for zero-data-loss SwiftData lightweight migration)
    var vocalizedArabicScript: String = ""
    var needsExtraStudy: Bool = false
    var studyAgainClearStreak: Int = 0

    // Spaced repetition & mastery fields
    var isMastered: Bool
    var difficultyScore: Int
    var timesReviewed: Int
    var streak: Int
    var lastReviewed: Date?
    var nextReviewDate: Date
    var createdAt: Date

    init(
        id: UUID = UUID(),
        franco: String,
        pronunciation: String,
        arabicScript: String = "",
        meaning: String,
        notes: String = "",
        category: String = WordCategory.greetings.rawValue,
        gender: WordGender = .neutral,
        counterpartFranco: String = "",
        counterpartPronunciation: String = "",
        counterpartArabicScript: String = "",
        vocalizedArabicScript: String = "",
        needsExtraStudy: Bool = false,
        audioFileName: String? = nil,
        isMastered: Bool = false,
        difficultyScore: Int = 3,
        timesReviewed: Int = 0,
        streak: Int = 0,
        lastReviewed: Date? = nil,
        nextReviewDate: Date = .now,
        createdAt: Date = .now
    ) {
        self.id = id
        self.franco = franco
        self.pronunciation = pronunciation
        self.arabicScript = arabicScript
        self.meaning = meaning
        self.notes = notes
        self.category = category
        self.genderRaw = gender.rawValue
        self.counterpartFranco = counterpartFranco
        self.counterpartPronunciation = counterpartPronunciation
        self.counterpartArabicScript = counterpartArabicScript
        self.vocalizedArabicScript = vocalizedArabicScript
        self.needsExtraStudy = needsExtraStudy
        self.audioFileName = audioFileName
        self.isMastered = isMastered
        self.difficultyScore = difficultyScore
        self.timesReviewed = timesReviewed
        self.streak = streak
        self.lastReviewed = lastReviewed
        self.nextReviewDate = nextReviewDate
        self.createdAt = createdAt
    }

    var gender: WordGender {
        get { WordGender(rawValue: genderRaw) ?? .neutral }
        set { genderRaw = newValue.rawValue }
    }

    var hasCounterpart: Bool {
        !counterpartFranco.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var primaryGenderTag: String {
        switch gender {
        case .feminine: return "♀ Girl"
        case .masculine: return "♂ Guy"
        case .both: return "♂/♀"
        case .neutral: return ""
        }
    }

    var counterpartGenderTag: String {
        switch gender {
        case .feminine: return "♂ Guy"
        case .masculine: return "♀ Girl"
        case .both, .neutral: return "Alt"
        }
    }

    var hasAudio: Bool {
        guard let audioFileName, !audioFileName.isEmpty else { return false }
        return FileManager.default.fileExists(atPath: AppGroup.audioFileURL(for: audioFileName).path)
    }

    var isDueForReview: Bool {
        !isMastered && nextReviewDate <= Date()
    }

    /// Weighted sampling weight so "Study Again" & tougher ("Still Learning") words
    /// surface first in flashcards, quick quizzes, notifications, and Home/Lock Screen widgets.
    var selectionWeight: Int {
        if needsExtraStudy {
            return max(25, difficultyScore * 4 + 20)
        }
        if isMastered { return 0 }
        let dueBonus = isDueForReview ? 3 : 0
        return max(1, difficultyScore * 2 + dueBonus)
    }

    /// Flags a word into the "Study Again" priority list after a wrong answer or timeout.
    func markMissedInQuiz() {
        isMastered = false
        needsExtraStudy = true
        studyAgainClearStreak = 0
        streak = 0
        timesReviewed += 1
        difficultyScore = min(10, max(difficultyScore + 3, 7))
        lastReviewed = Date()
        nextReviewDate = Date()
    }

    /// Records a correct answer in a quiz sprint; 2 consecutive correct answers clears "Study Again".
    func markCorrectInQuiz() {
        timesReviewed += 1
        lastReviewed = Date()
        if needsExtraStudy {
            studyAgainClearStreak += 1
            if studyAgainClearStreak >= 2 {
                needsExtraStudy = false
                studyAgainClearStreak = 0
            }
        }
        difficultyScore = max(1, difficultyScore - 1)
    }

    /// Called when user taps or swipes "Still Learning" during flashcard practice.
    func markStillLearning() {
        isMastered = false
        streak = 0
        timesReviewed += 1
        difficultyScore = min(10, difficultyScore + 2)
        lastReviewed = Date()
        nextReviewDate = Calendar.current.date(byAdding: .minute, value: 10, to: Date()) ?? Date()
    }

    /// Called when user taps or swipes "Know It" during flashcard practice.
    func markKnowIt() {
        timesReviewed += 1
        streak += 1
        if needsExtraStudy {
            studyAgainClearStreak += 1
            if studyAgainClearStreak >= 2 {
                needsExtraStudy = false
                studyAgainClearStreak = 0
            }
        }
        difficultyScore = max(1, difficultyScore - 1)
        lastReviewed = Date()

        switch streak {
        case 1:
            nextReviewDate = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        case 2:
            nextReviewDate = Calendar.current.date(byAdding: .day, value: 3, to: Date()) ?? Date()
        case 3:
            nextReviewDate = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
        default:
            isMastered = true
            needsExtraStudy = false
            difficultyScore = 0
            nextReviewDate = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
        }
    }

    /// Explicit toggle from Vault detail or Widget "Mastered" button.
    func setMastered(_ mastered: Bool) {
        isMastered = mastered
        lastReviewed = Date()
        if mastered {
            difficultyScore = 0
            streak = max(streak, 4)
            nextReviewDate = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
        } else {
            difficultyScore = max(difficultyScore, 3)
            streak = 0
            nextReviewDate = Date()
        }
    }

    /// Weighted random selection favoring unmastered & higher-difficulty words.
    static func pickWeightedWord(from words: [VocabWord], excluding excludedID: UUID? = nil) -> VocabWord? {
        let learning = words.filter { !$0.isMastered }
        let basePool = learning.isEmpty ? words : learning
        guard !basePool.isEmpty else { return nil }

        let filtered = basePool.filter { $0.id != excludedID }
        let candidates = filtered.isEmpty ? basePool : filtered

        let totalWeight = candidates.reduce(0) { $0 + max(1, $1.selectionWeight) }
        guard totalWeight > 0 else { return candidates.randomElement() }

        var roll = Int.random(in: 0..<totalWeight)
        for word in candidates {
            let weight = max(1, word.selectionWeight)
            if roll < weight {
                return word
            }
            roll -= weight
        }
        return candidates.last
    }
}

/// Transferable JSON snapshot for backup/export.
struct VocabWordBackup: Codable {
    var franco: String
    var pronunciation: String
    var arabicScript: String
    var meaning: String
    var notes: String
    var category: String
    var gender: String?
    var isMastered: Bool
    var difficultyScore: Int
    var streak: Int
    var timesReviewed: Int
}
