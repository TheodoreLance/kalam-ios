import SwiftUI

enum AppTheme {
    // Static semantic helpers (for categories & mastery)
    static let terracotta = Color(red: 0.78, green: 0.35, blue: 0.20)
    static let nileTeal = Color(red: 0.07, green: 0.36, blue: 0.39)
    static let desertGold = Color(red: 0.83, green: 0.63, blue: 0.22)
    static let oliveSage = Color(red: 0.25, green: 0.60, blue: 0.38)
    static let masculineBlue = Color(red: 0.22, green: 0.54, blue: 0.84)
    static let feminineRose = Color(red: 0.86, green: 0.34, blue: 0.50)

    static var active: KalamColorTheme {
        ThemeStore.currentTheme
    }

    static var cardGradient: LinearGradient {
        active.cardGradient
    }

    static func genderColor(_ gender: WordGender) -> Color {
        switch gender {
        case .masculine: return masculineBlue
        case .feminine: return feminineRose
        case .both: return Color(red: 0.55, green: 0.42, blue: 0.78)
        case .neutral: return .secondary
        }
    }

    static func categoryColor(_ category: String) -> Color {
        switch WordCategory(rawValue: category) {
        case .greetings: return nileTeal
        case .romance: return Color(red: 0.82, green: 0.29, blue: 0.38)
        case .actions: return terracotta
        case .bodyParts: return Color(red: 0.45, green: 0.37, blue: 0.68)
        case .food: return desertGold
        case .clothing: return Color(red: 0.25, green: 0.48, blue: 0.66)
        case .peoplePlaces: return oliveSage
        case .grammar: return Color(red: 0.52, green: 0.44, blue: 0.38)
        case nil: return active.accentColor
        }
    }
}
