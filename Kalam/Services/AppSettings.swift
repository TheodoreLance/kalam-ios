import Foundation
import Observation
import SwiftUI
import WidgetKit

/// Reactive settings store persisted to the shared App Group UserDefaults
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
    }

    func scaled(_ baseSize: CGFloat) -> CGFloat {
        baseSize * textScale.multiplier
    }
}
