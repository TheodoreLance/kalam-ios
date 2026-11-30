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

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .nileTeal: return "Nile & Terracotta"
        case .cairoSunset: return "Cairo Sunset"
        case .desertSand: return "Desert Gold"
        case .alexandriaSea: return "Alexandria Sea"
        case .midnightOnyx: return "Midnight Onyx"
        case .roseQuartz: return "Rose Quartz"
        }
    }

    var accentColor: Color {
        switch self {
        case .nileTeal: return Color(red: 0.78, green: 0.35, blue: 0.20)
        case .cairoSunset: return Color(red: 0.85, green: 0.32, blue: 0.30)
        case .desertSand: return Color(red: 0.76, green: 0.52, blue: 0.16)
        case .alexandriaSea: return Color(red: 0.14, green: 0.56, blue: 0.68)
        case .midnightOnyx: return Color(red: 0.24, green: 0.72, blue: 0.50)
        case .roseQuartz: return Color(red: 0.80, green: 0.36, blue: 0.52)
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
        }
    }

    var cardGradient: LinearGradient {
        LinearGradient(colors: cardGradientColors, startPoint: .topLeading, endPoint: .bottomTrailing)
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
