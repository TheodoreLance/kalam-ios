import SwiftUI

/// Persistent user customization stored in the shared App Group UserDefaults
/// so both the main Kalam app and Home/Lock Screen widgets stay visually in sync.
enum KalamColorTheme: String, CaseIterable, Identifiable {
    case nileTeal = "nileTeal"
    case cairoSunset = "cairoSunset"
    case desertSand = "desertSand"
    case alexandriaSea = "alexandriaSea"
    case midnightOnyx = "midnightOnyx"
    case roseQuartz = "roseQuartz"
    // Unlockable Prize Themes
    case alexandriaTwilight = "alexandriaTwilight"
    case emeraldOasis = "emeraldOasis"
    case royalLapis = "royalLapis"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .nileTeal: return "Nile & Terracotta"
        case .cairoSunset: return "Cairo Sunset"
        case .desertSand: return "Desert Gold"
        case .alexandriaSea: return "Alexandria Sea"
        case .midnightOnyx: return "Midnight Onyx"
        case .roseQuartz: return "Rose Quartz"
        case .alexandriaTwilight: return "Twilight Rose"
        case .emeraldOasis: return "Emerald Oasis"
        case .royalLapis: return "Royal Lapis"
        }
    }

    var requiredStreak: Int {
        switch self {
        case .alexandriaTwilight: return 5
        case .emeraldOasis: return 10
        case .royalLapis: return 21
        default: return 0
        }
    }

    var requiredXP: Int {
        switch self {
        case .alexandriaTwilight: return 150
        case .emeraldOasis: return 350
        case .royalLapis: return 750
        default: return 0
        }
    }

    var isPrizeUnlock: Bool { requiredStreak > 0 || requiredXP > 0 }

    func isUnlocked(longestStreak: Int, totalXP: Int) -> Bool {
        if !isPrizeUnlock { return true }
        return longestStreak >= requiredStreak || totalXP >= requiredXP
    }

    var unlockDescription: String {
        guard isPrizeUnlock else { return "Unlocked" }
        return "\(requiredStreak)-day streak or \(requiredXP) XP"
    }

    var accentColor: Color {
        switch self {
        case .nileTeal: return Color(red: 0.78, green: 0.35, blue: 0.20)
        case .cairoSunset: return Color(red: 0.85, green: 0.32, blue: 0.30)
        case .desertSand: return Color(red: 0.76, green: 0.52, blue: 0.16)
        case .alexandriaSea: return Color(red: 0.14, green: 0.56, blue: 0.68)
        case .midnightOnyx: return Color(red: 0.24, green: 0.72, blue: 0.50)
        case .roseQuartz: return Color(red: 0.80, green: 0.36, blue: 0.52)
        case .alexandriaTwilight: return Color(red: 0.76, green: 0.42, blue: 0.88)
        case .emeraldOasis: return Color(red: 0.12, green: 0.74, blue: 0.56)
        case .royalLapis: return Color(red: 0.90, green: 0.68, blue: 0.18)
        }
    }

    var secondaryAccent: Color {
        switch self {
        case .nileTeal: return Color(red: 0.07, green: 0.36, blue: 0.39)
        case .cairoSunset: return Color(red: 0.45, green: 0.15, blue: 0.26)
        case .desertSand: return Color(red: 0.42, green: 0.29, blue: 0.17)
        case .alexandriaSea: return Color(red: 0.10, green: 0.28, blue: 0.48)
        case .midnightOnyx: return Color(red: 0.16, green: 0.18, blue: 0.22)
        case .roseQuartz: return Color(red: 0.44, green: 0.20, blue: 0.36)
        case .alexandriaTwilight: return Color(red: 0.30, green: 0.16, blue: 0.46)
        case .emeraldOasis: return Color(red: 0.06, green: 0.34, blue: 0.28)
        case .royalLapis: return Color(red: 0.12, green: 0.24, blue: 0.58)
        }
    }

    var highlightGold: Color {
        switch self {
        case .nileTeal: return Color(red: 0.92, green: 0.75, blue: 0.38)
        case .cairoSunset: return Color(red: 0.98, green: 0.78, blue: 0.45)
        case .desertSand: return Color(red: 0.96, green: 0.80, blue: 0.46)
        case .alexandriaSea: return Color(red: 0.58, green: 0.88, blue: 0.94)
        case .midnightOnyx: return Color(red: 0.45, green: 0.88, blue: 0.66)
        case .roseQuartz: return Color(red: 0.98, green: 0.76, blue: 0.84)
        case .alexandriaTwilight: return Color(red: 0.98, green: 0.76, blue: 0.94)
        case .emeraldOasis: return Color(red: 0.64, green: 0.96, blue: 0.80)
        case .royalLapis: return Color(red: 1.00, green: 0.84, blue: 0.38)
        }
    }

    var cardGradientColors: [Color] {
        switch self {
        case .nileTeal:
            return [Color(red: 0.08, green: 0.33, blue: 0.37), Color(red: 0.05, green: 0.19, blue: 0.24)]
        case .cairoSunset:
            return [Color(red: 0.48, green: 0.15, blue: 0.24), Color(red: 0.22, green: 0.08, blue: 0.16)]
        case .desertSand:
            return [Color(red: 0.42, green: 0.28, blue: 0.16), Color(red: 0.22, green: 0.14, blue: 0.09)]
        case .alexandriaSea:
            return [Color(red: 0.09, green: 0.27, blue: 0.46), Color(red: 0.05, green: 0.14, blue: 0.28)]
        case .midnightOnyx:
            return [Color(red: 0.13, green: 0.15, blue: 0.18), Color(red: 0.06, green: 0.07, blue: 0.09)]
        case .roseQuartz:
            return [Color(red: 0.46, green: 0.20, blue: 0.36), Color(red: 0.23, green: 0.10, blue: 0.21)]
        case .alexandriaTwilight:
            return [Color(red: 0.32, green: 0.14, blue: 0.48), Color(red: 0.14, green: 0.07, blue: 0.26)]
        case .emeraldOasis:
            return [Color(red: 0.05, green: 0.38, blue: 0.30), Color(red: 0.03, green: 0.18, blue: 0.16)]
        case .royalLapis:
            return [Color(red: 0.10, green: 0.22, blue: 0.56), Color(red: 0.05, green: 0.10, blue: 0.28)]
        }
    }

    var cardGradient: LinearGradient {
        LinearGradient(colors: cardGradientColors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/// Unlockable custom App Icons earned through streaks or XP.
enum KalamAppIcon: String, CaseIterable, Identifiable {
    case classic = "classic"
    case nile = "AppIcon-Nile"
    case gold = "AppIcon-Gold"
    case neon = "AppIcon-Neon"
    case royal = "AppIcon-Royal"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .classic: return "Classic Kalam"
        case .nile: return "Midnight Nile"
        case .gold: return "Sahara Gold"
        case .neon: return "Cairo Neon"
        case .royal: return "Royal Pharaoh"
        }
    }

    /// Passed to `UIApplication.shared.setAlternateIconName(...)` (`nil` resets to default).
    var alternateIconName: String? {
        self == .classic ? nil : rawValue
    }

    var previewImageName: String {
        switch self {
        case .classic: return "Preview-AppIcon"
        case .nile: return "Preview-AppIcon-Nile"
        case .gold: return "Preview-AppIcon-Gold"
        case .neon: return "Preview-AppIcon-Neon"
        case .royal: return "Preview-AppIcon-Royal"
        }
    }

    var requiredStreak: Int {
        switch self {
        case .classic: return 0
        case .nile: return 3
        case .gold: return 7
        case .neon: return 14
        case .royal: return 30
        }
    }

    var requiredXP: Int {
        switch self {
        case .classic: return 0
        case .nile: return 100
        case .gold: return 250
        case .neon: return 500
        case .royal: return 1000
        }
    }

    func isUnlocked(longestStreak: Int, totalXP: Int) -> Bool {
        if self == .classic { return true }
        return longestStreak >= requiredStreak || totalXP >= requiredXP
    }

    var unlockDescription: String {
        if self == .classic { return "Default" }
        return "\(requiredStreak)-day streak or \(requiredXP) XP"
    }
}

enum AppAppearanceMode: String, CaseIterable, Identifiable {
    case system = "system"
    case light = "light"
    case dark = "dark"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum TextScalePreference: String, CaseIterable, Identifiable {
    case standard = "standard"
    case large = "large"
    case extraLarge = "extraLarge"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .standard: return "Standard"
        case .large: return "Large"
        case .extraLarge: return "Extra Large"
        }
    }

    var multiplier: CGFloat {
        switch self {
        case .standard: return 1.0
        case .large: return 1.15
        case .extraLarge: return 1.32
        }
    }
}

/// Shared keys for reading/writing user preferences from both App and Widgets.
enum ThemeStore {
    static let themeKey = "kalam.pref.colorTheme"
    static let appearanceKey = "kalam.pref.appearance"
    static let textScaleKey = "kalam.pref.textScale"
    static let showArabicOnFrontKey = "kalam.pref.showArabicOnFront"
    static let showPronunciationOnFrontKey = "kalam.pref.showPronunciationOnFront"
    static let hapticsEnabledKey = "kalam.pref.hapticsEnabled"
    static let widgetShowArabicKey = "kalam.pref.widgetShowArabic"
    static let widgetShowPronunciationKey = "kalam.pref.widgetShowPronunciation"
    static let dailyQuizEnabledKey = "kalam.pref.dailyQuizEnabled"
    static let dailyQuizPerDayKey = "kalam.pref.dailyQuizPerDay"
    static let dailyQuizHourKey = "kalam.pref.dailyQuizHour"
    static let dailyQuizMinuteKey = "kalam.pref.dailyQuizMinute"
    static let dailyQuizEndHourKey = "kalam.pref.dailyQuizEndHour"
    static let dailyQuizEndMinuteKey = "kalam.pref.dailyQuizEndMinute"
    static let quizSprintModeKey = "kalam.pref.quizSprintMode"
    static let quizTimerSecondsKey = "kalam.pref.quizTimerSeconds"
    static let geminiEnabledKey = "kalam.pref.geminiEnabled"
    static let geminiTTSEnabledKey = "kalam.pref.geminiTTSEnabled"
    static let geminiTTSVoiceKey = "kalam.pref.geminiTTSVoice"
    static let speakingTestBetaEnabledKey = "kalam.beta.speakingTestEnabled"
    static let masteryDecayDaysKey = "kalam.pref.masteryDecayDays"
    static let dailyHeartsKey = "kalam.hearts.current"
    static let lastHeartCheckDayKey = "kalam.hearts.lastCheckDay"

    // Streak & Prizes keys
    static let dailyStreakGoalKey = "kalam.streak.dailyGoal"
    static let dailyQuizGoalKey = "kalam.streak.dailyQuizGoal"
    static let todayQuizzesKey = "kalam.streak.todayQuizzes"
    static let todayQuizzesDayKey = "kalam.streak.todayQuizzesDay"
    static let v22DualGoalMigratedKey = "kalam.migration.v22DualGoal"
    static let currentStreakKey = "kalam.streak.current"
    static let longestStreakKey = "kalam.streak.longest"
    static let lastStreakDayKey = "kalam.streak.lastCompletedDay"
    static let todayReviewsKey = "kalam.streak.todayReviews"
    static let todayReviewsDayKey = "kalam.streak.todayReviewsDay"
    static let totalXPKey = "kalam.rewards.totalXP"
    static let streakFreezeCountKey = "kalam.streak.freezeCount"
    static let streakReminderEnabledKey = "kalam.streak.reminderEnabled"
    static let streakReminderHourKey = "kalam.streak.reminderHour"
    static let streakReminderMinuteKey = "kalam.streak.reminderMinute"
    static let selectedAppIconKey = "kalam.rewards.selectedAppIcon"

    static var currentTheme: KalamColorTheme {
        let raw = AppGroup.sharedDefaults.string(forKey: themeKey) ?? KalamColorTheme.nileTeal.rawValue
        return KalamColorTheme(rawValue: raw) ?? .nileTeal
    }

    static var widgetShowArabic: Bool {
        if AppGroup.sharedDefaults.object(forKey: widgetShowArabicKey) == nil { return true }
        return AppGroup.sharedDefaults.bool(forKey: widgetShowArabicKey)
    }

    static var widgetShowPronunciation: Bool {
        if AppGroup.sharedDefaults.object(forKey: widgetShowPronunciationKey) == nil { return true }
        return AppGroup.sharedDefaults.bool(forKey: widgetShowPronunciationKey)
    }
}

// MARK: - 5-Word Quiz Sprint Modes

enum QuizSprintMode: String, CaseIterable, Identifiable, Codable {
    case mixAll = "mixAll"
    case englishToArabic = "englishToArabic"
    case listenAndPick = "listenAndPick"
    case speedMatch = "speedMatch"
    case typeFranco = "typeFranco"
    case arcadeHearts = "arcadeHearts"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .mixAll: return "Mix All"
        case .englishToArabic: return "English -> Arabic"
        case .listenAndPick: return "Listen & Pick"
        case .speedMatch: return "5-Word Speed Match"
        case .typeFranco: return "Type the Franco"
        case .arcadeHearts: return "3-Heart Arcade"
        }
    }

    var systemImage: String {
        switch self {
        case .mixAll: return "shuffle"
        case .englishToArabic: return "arrow.left.arrow.right"
        case .listenAndPick: return "headphones"
        case .speedMatch: return "bolt.fill"
        case .typeFranco: return "keyboard"
        case .arcadeHearts: return "heart.fill"
        }
    }
}

// MARK: - Screen Time App Lock & Quiz Configuration (Shared with Shortcuts & Widgets)

enum AppLockQuizMode: String, CaseIterable, Identifiable, Codable {
    case arabicToEnglish = "arToEn"
    case englishToArabic = "enToAr"
    case mixed = "mixed"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .arabicToEnglish: return "Arabic → English"
        case .englishToArabic: return "English → Arabic"
        case .mixed: return "Mixed"
        }
    }
}

struct LockedAppRule: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var appName: String
    var iconName: String
    var isEnabled: Bool
    var unlockedUntil: Date?

    var isCurrentlyUnlocked: Bool {
        guard let unlockedUntil else { return false }
        return unlockedUntil > Date()
    }

    var remainingMinutes: Int {
        guard let unlockedUntil else { return 0 }
        let secs = unlockedUntil.timeIntervalSinceNow
        guard secs > 0 else { return 0 }
        return max(1, Int(ceil(secs / 60.0)))
    }
}

enum AppLockStore {
    static let enabledKey = "kalam.applock.enabled"
    static let appsJSONKey = "kalam.applock.appsJSON"
    static let questionsCountKey = "kalam.applock.questionsCount"
    static let unlockMinutesKey = "kalam.applock.unlockMinutes"
    static let quizModeKey = "kalam.applock.quizMode"
    static let scheduleEnabledKey = "kalam.applock.scheduleEnabled"
    static let scheduleStartHourKey = "kalam.applock.scheduleStartHour"
    static let scheduleEndHourKey = "kalam.applock.scheduleEndHour"
    static let dailyFreePassesKey = "kalam.applock.dailyFreePasses"
    static let freePassesUsedKey = "kalam.applock.freePassesUsed"
    static let freePassesDayKey = "kalam.applock.freePassesDay"
    static let unlocksTodayKey = "kalam.applock.unlocksToday"
    static let unlocksDayKey = "kalam.applock.unlocksDay"
    static let totalUnlocksKey = "kalam.applock.totalUnlocks"
    static let pendingAppKey = "kalam.applock.pendingApp"

    static var defaultApps: [LockedAppRule] {
        [
            LockedAppRule(appName: "Instagram", iconName: "camera.fill", isEnabled: true),
            LockedAppRule(appName: "TikTok", iconName: "music.note", isEnabled: true),
            LockedAppRule(appName: "YouTube", iconName: "play.rectangle.fill", isEnabled: false),
            LockedAppRule(appName: "X", iconName: "bubble.left.and.exclamationmark.bubble.right.fill", isEnabled: false),
            LockedAppRule(appName: "Reddit", iconName: "text.bubble.fill", isEnabled: false),
            LockedAppRule(appName: "Snapchat", iconName: "bolt.fill", isEnabled: false),
            LockedAppRule(appName: "Safari", iconName: "safari.fill", isEnabled: false)
        ]
    }

    static func loadApps() -> [LockedAppRule] {
        guard let raw = AppGroup.sharedDefaults.string(forKey: appsJSONKey),
              let data = raw.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([LockedAppRule].self, from: data),
              !decoded.isEmpty else {
            return defaultApps
        }
        return decoded
    }

    static func saveApps(_ apps: [LockedAppRule]) {
        if let data = try? JSONEncoder().encode(apps),
           let raw = String(data: data, encoding: .utf8) {
            AppGroup.sharedDefaults.set(raw, forKey: appsJSONKey)
        }
    }

    static func isWithinSchedule(now: Date = Date()) -> Bool {
        let d = AppGroup.sharedDefaults
        guard d.bool(forKey: scheduleEnabledKey) else { return true }
        let startHour = d.object(forKey: scheduleStartHourKey) == nil ? 8 : d.integer(forKey: scheduleStartHourKey)
        let endHour = d.object(forKey: scheduleEndHourKey) == nil ? 23 : d.integer(forKey: scheduleEndHourKey)
        let hour = Calendar.current.component(.hour, from: now)
        if startHour <= endHour {
            return hour >= startHour && hour < endHour
        } else {
            return hour >= startHour || hour < endHour
        }
    }

    /// Returns true if opening `appName` right now should trigger the Arabic unlock quiz.
    static func needsQuiz(for appName: String) -> Bool {
        let d = AppGroup.sharedDefaults
        let enabled = d.object(forKey: enabledKey) == nil ? true : d.bool(forKey: enabledKey)
        guard enabled, isWithinSchedule() else { return false }

        let trimmed = appName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }

        let apps = loadApps()
        if let match = apps.first(where: { $0.appName.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            guard match.isEnabled else { return false }
            return !match.isCurrentlyUnlocked
        }
        return true
    }
}
