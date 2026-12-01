import Foundation
import Observation
import SwiftUI
import UIKit
import WidgetKit

/// Reactive settings, streak, and prize-unlock store persisted to the shared App Group UserDefaults
/// so both the app and widgets update immediately when customized.
@MainActor
@Observable
final class AppSettings {
    var colorTheme: KalamColorTheme {
        didSet {
            AppGroup.sharedDefaults.set(colorTheme.rawValue, forKey: ThemeStore.themeKey)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    var appearanceMode: AppAppearanceMode {
        didSet {
            AppGroup.sharedDefaults.set(appearanceMode.rawValue, forKey: ThemeStore.appearanceKey)
        }
    }

    var textScale: TextScalePreference {
        didSet {
            AppGroup.sharedDefaults.set(textScale.rawValue, forKey: ThemeStore.textScaleKey)
        }
    }

    var showArabicOnFront: Bool {
        didSet {
            AppGroup.sharedDefaults.set(showArabicOnFront, forKey: ThemeStore.showArabicOnFrontKey)
        }
    }

    var showPronunciationOnFront: Bool {
        didSet {
            AppGroup.sharedDefaults.set(showPronunciationOnFront, forKey: ThemeStore.showPronunciationOnFrontKey)
        }
    }

    var hapticsEnabled: Bool {
        didSet {
            AppGroup.sharedDefaults.set(hapticsEnabled, forKey: ThemeStore.hapticsEnabledKey)
        }
    }

    var widgetShowArabic: Bool {
        didSet {
            AppGroup.sharedDefaults.set(widgetShowArabic, forKey: ThemeStore.widgetShowArabicKey)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    var widgetShowPronunciation: Bool {
        didSet {
            AppGroup.sharedDefaults.set(widgetShowPronunciation, forKey: ThemeStore.widgetShowPronunciationKey)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    var dailyQuizEnabled: Bool {
        didSet {
            AppGroup.sharedDefaults.set(dailyQuizEnabled, forKey: ThemeStore.dailyQuizEnabledKey)
        }
    }

    var dailyQuizPerDay: Int {
        didSet {
            AppGroup.sharedDefaults.set(dailyQuizPerDay, forKey: ThemeStore.dailyQuizPerDayKey)
        }
    }

    var dailyQuizHour: Int {
        didSet {
            AppGroup.sharedDefaults.set(dailyQuizHour, forKey: ThemeStore.dailyQuizHourKey)
        }
    }

    var dailyQuizMinute: Int {
        didSet {
            AppGroup.sharedDefaults.set(dailyQuizMinute, forKey: ThemeStore.dailyQuizMinuteKey)
        }
    }

    var dailyQuizEndHour: Int {
        didSet {
            AppGroup.sharedDefaults.set(dailyQuizEndHour, forKey: ThemeStore.dailyQuizEndHourKey)
        }
    }

    var dailyQuizEndMinute: Int {
        didSet {
            AppGroup.sharedDefaults.set(dailyQuizEndMinute, forKey: ThemeStore.dailyQuizEndMinuteKey)
        }
    }

    var quizSprintMode: QuizSprintMode {
        didSet {
            AppGroup.sharedDefaults.set(quizSprintMode.rawValue, forKey: ThemeStore.quizSprintModeKey)
        }
    }

    var quizTimerSeconds: Int {
        didSet {
            AppGroup.sharedDefaults.set(quizTimerSeconds, forKey: ThemeStore.quizTimerSecondsKey)
        }
    }

    var geminiEnabled: Bool {
        didSet {
            AppGroup.sharedDefaults.set(geminiEnabled, forKey: ThemeStore.geminiEnabledKey)
        }
    }

    var geminiTTSEnabled: Bool {
        didSet {
            AppGroup.sharedDefaults.set(geminiTTSEnabled, forKey: ThemeStore.geminiTTSEnabledKey)
        }
    }

    var geminiTTSVoice: String {
        didSet {
            AppGroup.sharedDefaults.set(geminiTTSVoice, forKey: ThemeStore.geminiTTSVoiceKey)
        }
    }

    var speakingTestBetaEnabled: Bool {
        didSet {
            AppGroup.sharedDefaults.set(speakingTestBetaEnabled, forKey: ThemeStore.speakingTestBetaEnabledKey)
        }
    }

    var masteryDecayDays: Int {
        didSet {
            AppGroup.sharedDefaults.set(masteryDecayDays, forKey: ThemeStore.masteryDecayDaysKey)
        }
    }

    /// Daily Quiz Hearts (max 3). Missing daily goal loses 1 Heart; hitting 0 loses 1 random collected Animal Card.
    var dailyHearts: Int {
        didSet {
            AppGroup.sharedDefaults.set(dailyHearts, forKey: ThemeStore.dailyHeartsKey)
        }
    }

    /// Transient alert message if the user lost a Heart or an Animal Card after missing daily quizzes.
    var lostCardBanner: String?

    // MARK: - Egyptian Animal Mystery Packs & Collection

    var animalCollection: [String: OwnedAnimalCardState] {
        didSet {
            AnimalCardStore.saveCollection(animalCollection)
        }
    }

    var equippedMascotID: String? {
        didSet {
            if let equippedMascotID {
                AppGroup.sharedDefaults.set(equippedMascotID, forKey: AnimalCardStore.equippedMascotKey)
            } else {
                AppGroup.sharedDefaults.removeObject(forKey: AnimalCardStore.equippedMascotKey)
            }
            WidgetCenter.shared.reloadTimelines(ofKind: "KalamStreakWidget")
        }
    }

    var packsOpenedCount: Int {
        didSet {
            AppGroup.sharedDefaults.set(packsOpenedCount, forKey: AnimalCardStore.packsOpenedKey)
        }
    }

    var uniqueAnimalsOwnedCount: Int {
        animalCollection.values.filter { $0.count > 0 }.count
    }

    var equippedMascot: AnimalCard? {
        guard let equippedMascotID else { return nil }
        return AnimalCardCatalog.all.first(where: { $0.id == equippedMascotID })
    }

    // MARK: - Streak & Prize Unlocks

    var dailyStreakGoal: Int {
        didSet {
            AppGroup.sharedDefaults.set(dailyStreakGoal, forKey: ThemeStore.dailyStreakGoalKey)
            WidgetCenter.shared.reloadTimelines(ofKind: "KalamStreakWidget")
        }
    }

    var dailyQuizGoal: Int {
        didSet {
            AppGroup.sharedDefaults.set(dailyQuizGoal, forKey: ThemeStore.dailyQuizGoalKey)
            WidgetCenter.shared.reloadTimelines(ofKind: "KalamStreakWidget")
        }
    }

    var todayQuizzesCount: Int {
        didSet {
            AppGroup.sharedDefaults.set(todayQuizzesCount, forKey: ThemeStore.todayQuizzesKey)
        }
    }

    var currentStreak: Int {
        didSet {
            AppGroup.sharedDefaults.set(currentStreak, forKey: ThemeStore.currentStreakKey)
        }
    }

    var longestStreak: Int {
        didSet {
            AppGroup.sharedDefaults.set(longestStreak, forKey: ThemeStore.longestStreakKey)
        }
    }

    var todayReviewsCount: Int {
        didSet {
            AppGroup.sharedDefaults.set(todayReviewsCount, forKey: ThemeStore.todayReviewsKey)
        }
    }

    var totalXP: Int {
        didSet {
            AppGroup.sharedDefaults.set(totalXP, forKey: ThemeStore.totalXPKey)
        }
    }

    var streakFreezeCount: Int {
        didSet {
            AppGroup.sharedDefaults.set(streakFreezeCount, forKey: ThemeStore.streakFreezeCountKey)
        }
    }

    var streakReminderEnabled: Bool {
        didSet {
            AppGroup.sharedDefaults.set(streakReminderEnabled, forKey: ThemeStore.streakReminderEnabledKey)
        }
    }

    var streakReminderHour: Int {
        didSet {
            AppGroup.sharedDefaults.set(streakReminderHour, forKey: ThemeStore.streakReminderHourKey)
        }
    }

    var streakReminderMinute: Int {
        didSet {
            AppGroup.sharedDefaults.set(streakReminderMinute, forKey: ThemeStore.streakReminderMinuteKey)
        }
    }

    var selectedAppIcon: KalamAppIcon {
        didSet {
            AppGroup.sharedDefaults.set(selectedAppIcon.rawValue, forKey: ThemeStore.selectedAppIconKey)
        }
    }

    // MARK: - Screen Time App Lock Settings

    var appLockEnabled: Bool {
        didSet {
            AppGroup.sharedDefaults.set(appLockEnabled, forKey: AppLockStore.enabledKey)
        }
    }

    var lockedApps: [LockedAppRule] {
        didSet {
            AppLockStore.saveApps(lockedApps)
        }
    }

    var appLockQuestionsCount: Int {
        didSet {
            AppGroup.sharedDefaults.set(appLockQuestionsCount, forKey: AppLockStore.questionsCountKey)
        }
    }

    var appLockUnlockMinutes: Int {
        didSet {
            AppGroup.sharedDefaults.set(appLockUnlockMinutes, forKey: AppLockStore.unlockMinutesKey)
        }
    }

    var appLockQuizMode: AppLockQuizMode {
        didSet {
            AppGroup.sharedDefaults.set(appLockQuizMode.rawValue, forKey: AppLockStore.quizModeKey)
        }
    }

    var appLockScheduleEnabled: Bool {
        didSet {
            AppGroup.sharedDefaults.set(appLockScheduleEnabled, forKey: AppLockStore.scheduleEnabledKey)
        }
    }

    var appLockScheduleStartHour: Int {
        didSet {
            AppGroup.sharedDefaults.set(appLockScheduleStartHour, forKey: AppLockStore.scheduleStartHourKey)
        }
    }

    var appLockScheduleEndHour: Int {
        didSet {
            AppGroup.sharedDefaults.set(appLockScheduleEndHour, forKey: AppLockStore.scheduleEndHourKey)
        }
    }

    var appLockDailyFreePasses: Int {
        didSet {
            AppGroup.sharedDefaults.set(appLockDailyFreePasses, forKey: AppLockStore.dailyFreePassesKey)
        }
    }

    var appLockUnlocksToday: Int {
        didSet {
            AppGroup.sharedDefaults.set(appLockUnlocksToday, forKey: AppLockStore.unlocksTodayKey)
        }
    }

    var appLockTotalUnlocks: Int {
        didSet {
            AppGroup.sharedDefaults.set(appLockTotalUnlocks, forKey: AppLockStore.totalUnlocksKey)
        }
    }

    var remainingFreePassesToday: Int {
        let today = Self.dayString(for: Date())
        let storedDay = AppGroup.sharedDefaults.string(forKey: AppLockStore.freePassesDayKey) ?? ""
        let used = (storedDay == today) ? AppGroup.sharedDefaults.integer(forKey: AppLockStore.freePassesUsedKey) : 0
        return max(0, appLockDailyFreePasses - used)
    }

    /// Transient celebration banner when the user completes their daily goal or unlocks a new prize.
    var latestPrizeBanner: String?

    private var lastCompletedDayString: String {
        get { AppGroup.sharedDefaults.string(forKey: ThemeStore.lastStreakDayKey) ?? "" }
        set { AppGroup.sharedDefaults.set(newValue, forKey: ThemeStore.lastStreakDayKey) }
    }

    private var todayReviewsDayString: String {
        get { AppGroup.sharedDefaults.string(forKey: ThemeStore.todayReviewsDayKey) ?? "" }
        set { AppGroup.sharedDefaults.set(newValue, forKey: ThemeStore.todayReviewsDayKey) }
    }

    private var todayQuizzesDayString: String {
        get { AppGroup.sharedDefaults.string(forKey: ThemeStore.todayQuizzesDayKey) ?? "" }
        set { AppGroup.sharedDefaults.set(newValue, forKey: ThemeStore.todayQuizzesDayKey) }
    }

    var isGoalMetToday: Bool {
        refreshDayBoundaryIfNeeded()
        return lastCompletedDayString == Self.dayString(for: Date())
    }

    var hasCompletedDualGoalToday: Bool {
        todayReviewsCount >= dailyStreakGoal && todayQuizzesCount >= dailyQuizGoal
    }

    var remainingForDailyGoal: Int {
        max(0, dailyStreakGoal - todayReviewsCount)
    }

    var remainingQuizzesForGoal: Int {
        max(0, dailyQuizGoal - todayQuizzesCount)
    }

    var wordGoalProgress: Double {
        guard dailyStreakGoal > 0 else { return 1 }
        return min(1.0, Double(todayReviewsCount) / Double(dailyStreakGoal))
    }

    var quizGoalProgress: Double {
        guard dailyQuizGoal > 0 else { return 1 }
        return min(1.0, Double(todayQuizzesCount) / Double(dailyQuizGoal))
    }

    var dailyGoalProgress: Double {
        (wordGoalProgress + quizGoalProgress) / 2.0
    }

    var learnerTitle: String {
        switch max(longestStreak, totalXP / 35) {
        case 30...: return "Egyptian Legend"
        case 14...: return "Cairo Local"
        case 7...: return "7abibi Pro"
        case 3...: return "Rising Speaker"
        default: return "Yalla Beginner"
        }
    }

    init() {
        let d = AppGroup.sharedDefaults
        self.colorTheme = KalamColorTheme(rawValue: d.string(forKey: ThemeStore.themeKey) ?? "") ?? .nileTeal
        self.appearanceMode = AppAppearanceMode(rawValue: d.string(forKey: ThemeStore.appearanceKey) ?? "") ?? .system
        self.textScale = TextScalePreference(rawValue: d.string(forKey: ThemeStore.textScaleKey) ?? "") ?? .large
        self.showArabicOnFront = d.object(forKey: ThemeStore.showArabicOnFrontKey) == nil ? true : d.bool(forKey: ThemeStore.showArabicOnFrontKey)
        self.showPronunciationOnFront = d.object(forKey: ThemeStore.showPronunciationOnFrontKey) == nil ? false : d.bool(forKey: ThemeStore.showPronunciationOnFrontKey)
        self.hapticsEnabled = d.object(forKey: ThemeStore.hapticsEnabledKey) == nil ? true : d.bool(forKey: ThemeStore.hapticsEnabledKey)
        self.widgetShowArabic = d.object(forKey: ThemeStore.widgetShowArabicKey) == nil ? true : d.bool(forKey: ThemeStore.widgetShowArabicKey)
        self.widgetShowPronunciation = d.object(forKey: ThemeStore.widgetShowPronunciationKey) == nil ? true : d.bool(forKey: ThemeStore.widgetShowPronunciationKey)
        self.dailyQuizEnabled = d.bool(forKey: ThemeStore.dailyQuizEnabledKey)
        self.dailyQuizPerDay = d.object(forKey: ThemeStore.dailyQuizPerDayKey) == nil ? 3 : max(1, d.integer(forKey: ThemeStore.dailyQuizPerDayKey))
        self.dailyQuizHour = d.object(forKey: ThemeStore.dailyQuizHourKey) == nil ? 9 : d.integer(forKey: ThemeStore.dailyQuizHourKey)
        self.dailyQuizMinute = d.object(forKey: ThemeStore.dailyQuizMinuteKey) == nil ? 0 : d.integer(forKey: ThemeStore.dailyQuizMinuteKey)
        self.dailyQuizEndHour = d.object(forKey: ThemeStore.dailyQuizEndHourKey) == nil ? 21 : d.integer(forKey: ThemeStore.dailyQuizEndHourKey)
        self.dailyQuizEndMinute = d.object(forKey: ThemeStore.dailyQuizEndMinuteKey) == nil ? 0 : d.integer(forKey: ThemeStore.dailyQuizEndMinuteKey)
        self.quizSprintMode = QuizSprintMode(rawValue: d.string(forKey: ThemeStore.quizSprintModeKey) ?? "") ?? .mixAll
        self.quizTimerSeconds = d.object(forKey: ThemeStore.quizTimerSecondsKey) == nil ? 60 : max(20, d.integer(forKey: ThemeStore.quizTimerSecondsKey))
        self.geminiEnabled = d.object(forKey: ThemeStore.geminiEnabledKey) == nil ? true : d.bool(forKey: ThemeStore.geminiEnabledKey)
        self.geminiTTSEnabled = d.object(forKey: ThemeStore.geminiTTSEnabledKey) == nil ? true : d.bool(forKey: ThemeStore.geminiTTSEnabledKey)
        self.geminiTTSVoice = d.string(forKey: ThemeStore.geminiTTSVoiceKey) ?? "Kore"
        self.speakingTestBetaEnabled = d.bool(forKey: ThemeStore.speakingTestBetaEnabledKey)
        self.masteryDecayDays = d.object(forKey: ThemeStore.masteryDecayDaysKey) == nil ? 14 : max(3, d.integer(forKey: ThemeStore.masteryDecayDaysKey))
        self.dailyHearts = d.object(forKey: ThemeStore.dailyHeartsKey) == nil ? 3 : max(1, min(3, d.integer(forKey: ThemeStore.dailyHeartsKey)))
        self.animalCollection = AnimalCardStore.loadCollection()
        self.equippedMascotID = d.string(forKey: AnimalCardStore.equippedMascotKey)
        self.packsOpenedCount = d.integer(forKey: AnimalCardStore.packsOpenedKey)

        // One-time v2.2 migration to 20 words + 8 quizzes daily streak requirement
        if !d.bool(forKey: ThemeStore.v22DualGoalMigratedKey) {
            d.set(true, forKey: ThemeStore.v22DualGoalMigratedKey)
            d.set(20, forKey: ThemeStore.dailyStreakGoalKey)
            d.set(8, forKey: ThemeStore.dailyQuizGoalKey)
        }

        // Streak & Rewards defaults (20 words + 8 quizzes/day)
        self.dailyStreakGoal = d.object(forKey: ThemeStore.dailyStreakGoalKey) == nil ? 20 : max(1, d.integer(forKey: ThemeStore.dailyStreakGoalKey))
        self.dailyQuizGoal = d.object(forKey: ThemeStore.dailyQuizGoalKey) == nil ? 8 : max(1, d.integer(forKey: ThemeStore.dailyQuizGoalKey))
        self.currentStreak = d.integer(forKey: ThemeStore.currentStreakKey)
        self.longestStreak = d.integer(forKey: ThemeStore.longestStreakKey)
        self.todayReviewsCount = d.integer(forKey: ThemeStore.todayReviewsKey)
        self.todayQuizzesCount = d.integer(forKey: ThemeStore.todayQuizzesKey)
        self.totalXP = d.integer(forKey: ThemeStore.totalXPKey)
        self.streakFreezeCount = d.object(forKey: ThemeStore.streakFreezeCountKey) == nil ? 1 : d.integer(forKey: ThemeStore.streakFreezeCountKey)
        self.streakReminderEnabled = d.object(forKey: ThemeStore.streakReminderEnabledKey) == nil ? true : d.bool(forKey: ThemeStore.streakReminderEnabledKey)
        self.streakReminderHour = d.object(forKey: ThemeStore.streakReminderHourKey) == nil ? 20 : d.integer(forKey: ThemeStore.streakReminderHourKey)
        self.streakReminderMinute = d.object(forKey: ThemeStore.streakReminderMinuteKey) == nil ? 30 : d.integer(forKey: ThemeStore.streakReminderMinuteKey)
        self.selectedAppIcon = KalamAppIcon(rawValue: d.string(forKey: ThemeStore.selectedAppIconKey) ?? "") ?? .classic

        // App Lock defaults
        self.appLockEnabled = d.object(forKey: AppLockStore.enabledKey) == nil ? true : d.bool(forKey: AppLockStore.enabledKey)
        self.lockedApps = AppLockStore.loadApps()
        self.appLockQuestionsCount = d.object(forKey: AppLockStore.questionsCountKey) == nil ? 3 : max(1, d.integer(forKey: AppLockStore.questionsCountKey))
        self.appLockUnlockMinutes = d.object(forKey: AppLockStore.unlockMinutesKey) == nil ? 15 : max(1, d.integer(forKey: AppLockStore.unlockMinutesKey))
        self.appLockQuizMode = AppLockQuizMode(rawValue: d.string(forKey: AppLockStore.quizModeKey) ?? "") ?? .arabicToEnglish
        self.appLockScheduleEnabled = d.bool(forKey: AppLockStore.scheduleEnabledKey)
        self.appLockScheduleStartHour = d.object(forKey: AppLockStore.scheduleStartHourKey) == nil ? 8 : d.integer(forKey: AppLockStore.scheduleStartHourKey)
        self.appLockScheduleEndHour = d.object(forKey: AppLockStore.scheduleEndHourKey) == nil ? 23 : d.integer(forKey: AppLockStore.scheduleEndHourKey)
        self.appLockDailyFreePasses = d.object(forKey: AppLockStore.dailyFreePassesKey) == nil ? 1 : d.integer(forKey: AppLockStore.dailyFreePassesKey)
        let todayStr = Self.dayString(for: Date())
        let unlockDay = d.string(forKey: AppLockStore.unlocksDayKey) ?? ""
        self.appLockUnlocksToday = (unlockDay == todayStr) ? d.integer(forKey: AppLockStore.unlocksTodayKey) : 0
        self.appLockTotalUnlocks = d.integer(forKey: AppLockStore.totalUnlocksKey)

        refreshDayBoundaryIfNeeded()
    }

    func scaled(_ baseSize: CGFloat) -> CGFloat {
        baseSize * textScale.multiplier
    }

    /// Resets daily review counter on a new calendar day, checks missed-day Hearts penalty
    /// (losing a random collected Animal Card at 0 Hearts), and checks streak rollover.
    func refreshDayBoundaryIfNeeded() {
        let today = Self.dayString(for: Date())
        let yesterday = Self.dayString(for: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())

        if todayReviewsDayString != today {
            todayReviewsDayString = today
            todayReviewsCount = 0
        }

        if todayQuizzesDayString != today {
            todayQuizzesDayString = today
            todayQuizzesCount = 0
        }

        // Daily Hearts check: once per new calendar day, if yesterday's daily goal was missed, deduct 1 Heart
        let lastHeartCheck = AppGroup.sharedDefaults.string(forKey: ThemeStore.lastHeartCheckDayKey) ?? ""
        if lastHeartCheck.isEmpty {
            AppGroup.sharedDefaults.set(today, forKey: ThemeStore.lastHeartCheckDayKey)
        } else if lastHeartCheck != today {
            AppGroup.sharedDefaults.set(today, forKey: ThemeStore.lastHeartCheckDayKey)
            let completedYesterday = (lastCompletedDayString == yesterday)
            if !completedYesterday && !lastCompletedDayString.isEmpty {
                deductDailyHeartForMissedQuizzes()
            }
        }

        guard currentStreak > 0, !lastCompletedDayString.isEmpty else { return }
        if lastCompletedDayString == today { return }
        if lastCompletedDayString == yesterday { return }

        let twoDaysAgo = Self.dayString(for: Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date())
        if lastCompletedDayString == twoDaysAgo && streakFreezeCount > 0 {
            streakFreezeCount -= 1
            lastCompletedDayString = yesterday
            latestPrizeBanner = "Streak Freeze saved your \(currentStreak)-day streak."
        } else {
            currentStreak = 0
        }
    }

    private func deductDailyHeartForMissedQuizzes() {
        dailyHearts -= 1
        if dailyHearts <= 0 {
            dailyHearts = 3
            if let lostCard = removeRandomOwnedAnimalCard() {
                lostCardBanner = "You ran out of Daily Hearts and lost your \(lostCard.franco) (\(lostCard.englishName)) card. Hearts reset to 3."
            } else {
                lostCardBanner = "You ran out of Daily Hearts for missing yesterday's quizzes. Complete today's goal to protect future cards."
            }
        } else {
            lostCardBanner = "Missed yesterday's daily goal: -1 Heart (\(dailyHearts)/3 left). Reaching 0 Hearts loses an Animal Card."
        }
    }

    private func removeRandomOwnedAnimalCard() -> AnimalCard? {
        let ownedIDs = animalCollection.filter { $0.value.count > 0 }.map(\.key)
        guard let victimID = ownedIDs.randomElement(),
              let card = AnimalCardCatalog.all.first(where: { $0.id == victimID }),
              var state = animalCollection[victimID] else {
            return nil
        }

        state.count = max(0, state.count - 1)
        if state.count == 0 {
            state.hasFoil = false
            state.foilCount = 0
            animalCollection.removeValue(forKey: victimID)
            if equippedMascotID == victimID {
                equippedMascotID = nil
            }
        } else {
            animalCollection[victimID] = state
        }
        return card
    }

    /// Call whenever the user completes a 5-Word Quiz Sprint, App Lock Quiz, or Speaking Test.
    func recordQuizCompleted(xp: Int = 20) {
        refreshDayBoundaryIfNeeded()
        todayQuizzesCount += 1
        recordPracticeActivity(xp: xp, countsTowardGoal: false)
    }

    /// Call whenever the user reviews a flashcard, completes a quiz, or adds a word.
    func recordPracticeActivity(xp: Int = 10, countsTowardGoal: Bool = true) {
        refreshDayBoundaryIfNeeded()

        let previousUnlockedIcons = Set(KalamAppIcon.allCases.filter { $0.isUnlocked(longestStreak: longestStreak, totalXP: totalXP) })
        let previousUnlockedThemes = Set(KalamColorTheme.allCases.filter { $0.isUnlocked(longestStreak: longestStreak, totalXP: totalXP) })

        totalXP += xp

        let today = Self.dayString(for: Date())
        if countsTowardGoal {
            todayReviewsCount += 1
        }

        var goalJustCompleted = false
        if hasCompletedDualGoalToday && lastCompletedDayString != today {
            lastCompletedDayString = today
            currentStreak += 1
            if currentStreak > longestStreak {
                longestStreak = currentStreak
            }
            totalXP += 50 // Daily streak bonus XP
            if dailyHearts < 3 {
                dailyHearts += 1
            }
            if currentStreak % 7 == 0 {
                streakFreezeCount = min(3, streakFreezeCount + 1)
            }
            goalJustCompleted = true
        }

        // Check for newly unlocked App Icons or Themes
        let newIcons = KalamAppIcon.allCases.filter {
            $0.isUnlocked(longestStreak: longestStreak, totalXP: totalXP) && !previousUnlockedIcons.contains($0)
        }
        let newThemes = KalamColorTheme.allCases.filter {
            $0.isUnlocked(longestStreak: longestStreak, totalXP: totalXP) && !previousUnlockedThemes.contains($0)
        }

        if let icon = newIcons.first {
            latestPrizeBanner = "Unlocked App Icon: \(icon.displayName). Equip it in Settings."
            Haptics.success()
        } else if let theme = newThemes.first {
            latestPrizeBanner = "Unlocked Theme: \(theme.displayName). Equip it in Settings."
            Haptics.success()
        } else if goalJustCompleted {
            latestPrizeBanner = "\(currentStreak)-Day Streak! +50 Bonus XP earned."
            Haptics.success()
        }

        // Sync streak widget & reminder so today's evening nag cancels once goal is met
        WidgetCenter.shared.reloadTimelines(ofKind: "KalamStreakWidget")
        Task {
            _ = await NotificationManager.shared.rescheduleStreakReminder(
                enabled: streakReminderEnabled,
                hour: streakReminderHour,
                minute: streakReminderMinute,
                currentStreak: currentStreak,
                goalMetToday: isGoalMetToday,
                remainingToday: remainingForDailyGoal
            )
        }
    }

    func applyAppIcon(_ icon: KalamAppIcon, completion: @escaping (String?) -> Void) {
        guard icon.isUnlocked(longestStreak: longestStreak, totalXP: totalXP) else {
            completion("Locked — reach \(icon.unlockDescription) to unlock.")
            return
        }
        guard UIApplication.shared.supportsAlternateIcons else {
            completion("Alternate app icons aren't supported on this device.")
            return
        }

        UIApplication.shared.setAlternateIconName(icon.alternateIconName) { error in
            Task { @MainActor in
                if let error {
                    completion("Could not switch icon: \(error.localizedDescription)")
                } else {
                    self.selectedAppIcon = icon
                    Haptics.success()
                    completion(nil)
                }
            }
        }
    }

    // MARK: - App Lock Actions

    func addCustomLockedApp(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if !lockedApps.contains(where: { $0.appName.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            lockedApps.append(LockedAppRule(appName: trimmed, iconName: "app.fill", isEnabled: true))
        }
    }

    func markAppUnlocked(appName: String, earnedByQuiz: Bool) {
        let until = Date().addingTimeInterval(TimeInterval(appLockUnlockMinutes * 60))
        if let idx = lockedApps.firstIndex(where: { $0.appName.caseInsensitiveCompare(appName) == .orderedSame }) {
            lockedApps[idx].unlockedUntil = until
        } else {
            var rule = LockedAppRule(appName: appName, iconName: "app.fill", isEnabled: true)
            rule.unlockedUntil = until
            lockedApps.append(rule)
        }

        let today = Self.dayString(for: Date())
        let storedDay = AppGroup.sharedDefaults.string(forKey: AppLockStore.unlocksDayKey) ?? ""
        if storedDay != today {
            AppGroup.sharedDefaults.set(today, forKey: AppLockStore.unlocksDayKey)
            appLockUnlocksToday = 1
        } else {
            appLockUnlocksToday += 1
        }
        appLockTotalUnlocks += 1

        if earnedByQuiz {
            recordQuizCompleted(xp: 25)
        }
    }

    func useEmergencyPass(for appName: String) -> Bool {
        guard remainingFreePassesToday > 0 else { return false }
        let today = Self.dayString(for: Date())
        let storedDay = AppGroup.sharedDefaults.string(forKey: AppLockStore.freePassesDayKey) ?? ""
        let used = (storedDay == today) ? AppGroup.sharedDefaults.integer(forKey: AppLockStore.freePassesUsedKey) : 0
        AppGroup.sharedDefaults.set(today, forKey: AppLockStore.freePassesDayKey)
        AppGroup.sharedDefaults.set(used + 1, forKey: AppLockStore.freePassesUsedKey)
        markAppUnlocked(appName: appName, earnedByQuiz: false)
        return true
    }

    func relockAllApps() {
        for idx in lockedApps.indices {
            lockedApps[idx].unlockedUntil = nil
        }
    }

    // MARK: - XP Penalties & Animal Mystery Pack Actions

    /// Deducts XP for wrong quiz answers or timeouts (safely floored at 0).
    func deductXP(_ amount: Int) {
        guard amount > 0 else { return }
        totalXP = max(0, totalXP - amount)
        WidgetCenter.shared.reloadTimelines(ofKind: "KalamStreakWidget")
    }

    /// Spends 1,000 XP to open a 1-card Egyptian Animal Mystery Pack (pure RNG, no pity system).
    func openAnimalMysteryPack() -> AnimalPackPullResult? {
        guard totalXP >= AnimalCardStore.packCostXP else { return nil }
        totalXP -= AnimalCardStore.packCostXP
        packsOpenedCount += 1

        let roll = AnimalCardStore.rollSingleCard()
        var state = animalCollection[roll.card.id] ?? OwnedAnimalCardState()
        let isNewCard = (state.count == 0)
        let isNewFoil = roll.isFoil && !state.hasFoil

        var refunded = 0
        if state.count >= 3 && !isNewFoil {
            refunded = AnimalCardStore.maxStarRefundXP
            totalXP += refunded
        }

        state.count += 1
        if roll.isFoil {
            state.hasFoil = true
            state.foilCount += 1
        }
        animalCollection[roll.card.id] = state

        // Auto-equip first animal ever pulled as mascot if none equipped yet
        if equippedMascotID == nil {
            equippedMascotID = roll.card.id
        }

        WidgetCenter.shared.reloadTimelines(ofKind: "KalamStreakWidget")
        Haptics.success()

        return AnimalPackPullResult(
            card: roll.card,
            isFoil: roll.isFoil,
            isNewCard: isNewCard,
            isNewFoil: isNewFoil,
            xpRefunded: refunded,
            updatedState: state
        )
    }

    private static func dayString(for date: Date) -> String {
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 0, comps.month ?? 0, comps.day ?? 0)
    }
}
