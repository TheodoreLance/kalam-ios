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

    // MARK: - Streak & Prize Unlocks

    var dailyStreakGoal: Int {
        didSet {
            AppGroup.sharedDefaults.set(dailyStreakGoal, forKey: ThemeStore.dailyStreakGoalKey)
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

    var isGoalMetToday: Bool {
        refreshDayBoundaryIfNeeded()
        return lastCompletedDayString == Self.dayString(for: Date())
    }

    var remainingForDailyGoal: Int {
        max(0, dailyStreakGoal - todayReviewsCount)
    }

    var dailyGoalProgress: Double {
        guard dailyStreakGoal > 0 else { return 1 }
        return min(1.0, Double(todayReviewsCount) / Double(dailyStreakGoal))
    }

    var learnerTitle: String {
        switch max(longestStreak, totalXP / 35) {
        case 30...: return "Egyptian Legend 👑"
        case 14...: return "Cairo Local 🌟"
        case 7...: return "7abibi Pro 🔥"
        case 3...: return "Rising Speaker ✨"
        default: return "Yalla Beginner 🇪🇬"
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

        // Streak & Rewards defaults
        self.dailyStreakGoal = d.object(forKey: ThemeStore.dailyStreakGoalKey) == nil ? 5 : max(1, d.integer(forKey: ThemeStore.dailyStreakGoalKey))
        self.currentStreak = d.integer(forKey: ThemeStore.currentStreakKey)
        self.longestStreak = d.integer(forKey: ThemeStore.longestStreakKey)
        self.todayReviewsCount = d.integer(forKey: ThemeStore.todayReviewsKey)
        self.totalXP = d.integer(forKey: ThemeStore.totalXPKey)
        self.streakFreezeCount = d.object(forKey: ThemeStore.streakFreezeCountKey) == nil ? 1 : d.integer(forKey: ThemeStore.streakFreezeCountKey)
        self.streakReminderEnabled = d.object(forKey: ThemeStore.streakReminderEnabledKey) == nil ? true : d.bool(forKey: ThemeStore.streakReminderEnabledKey)
        self.streakReminderHour = d.object(forKey: ThemeStore.streakReminderHourKey) == nil ? 20 : d.integer(forKey: ThemeStore.streakReminderHourKey)
        self.streakReminderMinute = d.object(forKey: ThemeStore.streakReminderMinuteKey) == nil ? 30 : d.integer(forKey: ThemeStore.streakReminderMinuteKey)
        self.selectedAppIcon = KalamAppIcon(rawValue: d.string(forKey: ThemeStore.selectedAppIconKey) ?? "") ?? .classic

        refreshDayBoundaryIfNeeded()
    }

    func scaled(_ baseSize: CGFloat) -> CGFloat {
        baseSize * textScale.multiplier
    }

    /// Resets daily review counter on a new calendar day and checks if a streak lapsed (consuming a freeze if available).
    func refreshDayBoundaryIfNeeded() {
        let today = Self.dayString(for: Date())
        if todayReviewsDayString != today {
            todayReviewsDayString = today
            todayReviewsCount = 0
        }

        guard currentStreak > 0, !lastCompletedDayString.isEmpty else { return }
        if lastCompletedDayString == today { return }

        let yesterday = Self.dayString(for: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
        if lastCompletedDayString == yesterday {
            return
        }

        let twoDaysAgo = Self.dayString(for: Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date())
        if lastCompletedDayString == twoDaysAgo && streakFreezeCount > 0 {
            // Auto-use 1 Streak Freeze to save a single missed day!
            streakFreezeCount -= 1
            lastCompletedDayString = yesterday
            latestPrizeBanner = "🧊 Streak Freeze saved your \(currentStreak)-day streak!"
        } else {
            currentStreak = 0
        }
    }

    /// Call whenever the user reviews a flashcard, practices a dialogue, or adds a word.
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
        if todayReviewsCount >= dailyStreakGoal && lastCompletedDayString != today {
            lastCompletedDayString = today
            currentStreak += 1
            if currentStreak > longestStreak {
                longestStreak = currentStreak
            }
            totalXP += 50 // Daily streak bonus XP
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
            latestPrizeBanner = "🎁 Unlocked App Icon: \(icon.displayName)! Check Customize & Stats."
            Haptics.success()
        } else if let theme = newThemes.first {
            latestPrizeBanner = "🎨 Unlocked Theme: \(theme.displayName)! Check Customize & Stats."
            Haptics.success()
        } else if goalJustCompleted {
            latestPrizeBanner = "🔥 \(currentStreak)-Day Streak! +50 Bonus XP earned."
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

    private static func dayString(for date: Date) -> String {
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 0, comps.month ?? 0, comps.day ?? 0)
    }
}
