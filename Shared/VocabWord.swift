import Foundation
import SwiftData

/// Study recall direction for bidirectional mastery (3/3 AR -> EN and 3/3 EN -> AR).
enum StudyDirection: String, CaseIterable, Identifiable, Codable {
    case arToEn = "arToEn"
    case enToAr = "enToAr"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .arToEn: return "AR -> EN"
        case .enToAr: return "EN -> AR"
        }
    }
}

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

    // v2.2 FSRS spaced repetition fields (defaulted for lightweight migration)
    var fsrsStability: Double = 0.0
    var fsrsDifficulty: Double = 5.0
    var fsrsLapses: Int = 0

    // v2.2.2 Bidirectional mastery streaks (3/3 AR -> EN AND 3/3 EN -> AR required for Mastery)
    var arToEnStreak: Int = 0
    var enToArStreak: Int = 0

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

    /// FSRS power-law forgetting curve: estimated probability (0.0...1.0) of recalling this word right now.
    var retrievability: Double {
        guard timesReviewed > 0 else { return isMastered ? 0.90 : 0.0 }
        let stability = fsrsStability > 0 ? fsrsStability : (isMastered ? 14.0 : max(0.5, Double(streak + 1)))
        let elapsedDays = max(0.0, Date().timeIntervalSince(lastReviewed ?? createdAt) / 86_400.0)
        return pow(1.0 + elapsedDays / (9.0 * max(stability, 0.1)), -1.0)
    }

    var retentionPercent: Int {
        Int((retrievability * 100.0).rounded())
    }

    /// Research-backed FSRS + Interleaving sampling weight:
    /// Prioritizes (1) Study Again / lapsed words, (2) FSRS due words closest to forgetting,
    /// (3) seen learning words, interleaved smoothly with (4) unseen new words.
    var selectionWeight: Int {
        if needsExtraStudy {
            return max(35, Int(fsrsDifficulty * 4.0) + 25)
        }
        if isMastered { return 0 }
        if timesReviewed > 0 && isDueForReview {
            let urgency = Int((1.0 - retrievability) * 30.0)
            return max(12, urgency + 12 + difficultyScore)
        }
        if timesReviewed == 0 {
            return 6
        }
        return max(2, difficultyScore)
    }

    /// Updates FSRS Stability, Difficulty, Lapses, and Next Review Date after a recall attempt.
    private func applyFSRSRating(recalled: Bool) {
        let now = Date()
        if recalled {
            if fsrsStability <= 0.0 {
                fsrsStability = 1.0
            } else {
                let r = retrievability
                let difficultyFactor = max(1.15, (11.0 - fsrsDifficulty) * 0.34)
                let desirableDifficultyBonus = 1.0 + (1.0 - r) * 1.6
                fsrsStability = min(365.0, fsrsStability * difficultyFactor * desirableDifficultyBonus)
            }
            fsrsDifficulty = max(1.0, fsrsDifficulty - 0.35)
            let intervalDays = max(1.0, fsrsStability)
            nextReviewDate = now.addingTimeInterval(intervalDays * 86_400.0)
        } else {
            fsrsLapses += 1
            fsrsDifficulty = min(10.0, fsrsDifficulty + 0.85)
            fsrsStability = max(0.25, fsrsStability * 0.35)
            nextReviewDate = Calendar.current.date(byAdding: .minute, value: 10, to: now) ?? now
        }
    }

    /// Suggests the best direction to practice next so the learner finishes 3/3 in both AR -> EN and EN -> AR.
    var recommendedDirection: StudyDirection {
        if arToEnStreak < 3 && enToArStreak < 3 {
            if arToEnStreak < enToArStreak { return .arToEn }
            if enToArStreak < arToEnStreak { return .enToAr }
            return Bool.random() ? .arToEn : .enToAr
        }
        if arToEnStreak < 3 { return .arToEn }
        if enToArStreak < 3 { return .enToAr }
        return Bool.random() ? .arToEn : .enToAr
    }

    var hasBidirectionalMastery: Bool {
        arToEnStreak >= 3 && enToArStreak >= 3
    }

    /// Flags a word into the "Study Again" priority list after a wrong answer or timeout.
    func markMissedInQuiz(direction: StudyDirection? = nil) {
        isMastered = false
        needsExtraStudy = true
        studyAgainClearStreak = 0
        streak = 0
        if let direction {
            if direction == .arToEn { arToEnStreak = 0 } else { enToArStreak = 0 }
        } else {
            arToEnStreak = 0
            enToArStreak = 0
        }
        timesReviewed += 1
        difficultyScore = min(10, max(difficultyScore + 3, 7))
        applyFSRSRating(recalled: false)
        lastReviewed = Date()
        nextReviewDate = Date()
    }

    /// Records a correct answer in a quiz sprint or speaking test; 2 consecutive clears "Study Again",
    /// and reaching 3/3 AR -> EN AND 3/3 EN -> AR promotes the word to Mastered under FSRS.
    @discardableResult
    func markCorrectInQuiz(direction: StudyDirection = .arToEn) -> Bool {
        let wasMastered = isMastered
        applyFSRSRating(recalled: true)
        timesReviewed += 1
        streak += 1
        if direction == .arToEn {
            arToEnStreak = min(3, arToEnStreak + 1)
        } else {
            enToArStreak = min(3, enToArStreak + 1)
        }
        lastReviewed = Date()
        if needsExtraStudy {
            studyAgainClearStreak += 1
            if studyAgainClearStreak >= 2 {
                needsExtraStudy = false
                studyAgainClearStreak = 0
            }
        }
        difficultyScore = max(1, difficultyScore - 1)
        if hasBidirectionalMastery && !isMastered {
            isMastered = true
            needsExtraStudy = false
            difficultyScore = 0
            fsrsStability = max(fsrsStability, 10.0)
            nextReviewDate = Date().addingTimeInterval(fsrsStability * 86_400.0)
            return true
        }
        return !wasMastered && isMastered
    }

    /// Called when user taps or swipes "Still Learning" during flashcard or widget practice.
    func markStillLearning(direction: StudyDirection? = nil) {
        isMastered = false
        streak = 0
        if let direction {
            if direction == .arToEn { arToEnStreak = 0 } else { enToArStreak = 0 }
        } else {
            arToEnStreak = 0
            enToArStreak = 0
        }
        timesReviewed += 1
        difficultyScore = min(10, difficultyScore + 2)
        applyFSRSRating(recalled: false)
        lastReviewed = Date()
    }

    /// Called when user taps or swipes "Know It" during flashcard or widget practice.
    /// Updates FSRS Stability/Difficulty and promotes to Mastered once both AR -> EN (3/3) and EN -> AR (3/3) are complete.
    @discardableResult
    func markKnowIt(direction: StudyDirection = .arToEn) -> Bool {
        let wasMastered = isMastered
        applyFSRSRating(recalled: true)
        timesReviewed += 1
        streak += 1
        if direction == .arToEn {
            arToEnStreak = min(3, arToEnStreak + 1)
        } else {
            enToArStreak = min(3, enToArStreak + 1)
        }
        if needsExtraStudy {
            studyAgainClearStreak += 1
            if studyAgainClearStreak >= 2 {
                needsExtraStudy = false
                studyAgainClearStreak = 0
            }
        }
        difficultyScore = max(1, difficultyScore - 1)
        lastReviewed = Date()

        if hasBidirectionalMastery {
            isMastered = true
            needsExtraStudy = false
            difficultyScore = 0
            fsrsStability = max(fsrsStability, 10.0)
            nextReviewDate = Date().addingTimeInterval(fsrsStability * 86_400.0)
        }
        return !wasMastered && isMastered
    }

    /// Explicit toggle from Vault detail or Widget.
    func setMastered(_ mastered: Bool) {
        isMastered = mastered
        lastReviewed = Date()
        if mastered {
            difficultyScore = 0
            streak = max(streak, 6)
            arToEnStreak = 3
            enToArStreak = 3
            needsExtraStudy = false
            fsrsStability = max(fsrsStability, 14.0)
            nextReviewDate = Date().addingTimeInterval(fsrsStability * 86_400.0)
        } else {
            difficultyScore = max(difficultyScore, 3)
            streak = 0
            arToEnStreak = 0
            enToArStreak = 0
            fsrsStability = max(0.5, fsrsStability * 0.4)
            nextReviewDate = Date()
        }
    }

    /// FSRS forgetting-curve decay: moves Mastered words back to Learning when live Retrievability
    /// drops below 85% or exceeds the configured `decayDays` window.
    @MainActor
    @discardableResult
    static func applyMasteryDecayIfNeeded(in context: ModelContext, decayDays: Int) -> Int {
        guard decayDays > 0 else { return 0 }
        let cutoff = Calendar.current.date(byAdding: .day, value: -decayDays, to: Date()) ?? Date()
        let words = (try? context.fetch(FetchDescriptor<VocabWord>())) ?? []
        var decayed = 0
        for word in words where word.isMastered {
            let referenceDate = word.lastReviewed ?? word.createdAt
            let belowFSRSThreshold = (word.fsrsStability > 0 && word.retrievability < 0.85)
            if belowFSRSThreshold || referenceDate < cutoff {
                word.isMastered = false
                word.streak = 2
                word.arToEnStreak = 2
                word.enToArStreak = 2
                word.difficultyScore = 4
                word.fsrsStability = max(1.5, word.fsrsStability * 0.5)
                word.nextReviewDate = Date()
                decayed += 1
            }
        }
        if decayed > 0 {
            try? context.save()
        }
        return decayed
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
