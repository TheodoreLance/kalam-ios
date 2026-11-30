import SwiftUI

enum AppTheme {
    // Warm Egyptian-inspired palette
    static let terracotta = Color(red: 0.78, green: 0.35, blue: 0.20)
    static let nileTeal = Color(red: 0.07, green: 0.36, blue: 0.39)
    static let desertGold = Color(red: 0.83, green: 0.63, blue: 0.22)
    static let oliveSage = Color(red: 0.32, green: 0.56, blue: 0.39)

    static let cardGradient = LinearGradient(
        colors: [
            Color(red: 0.08, green: 0.33, blue: 0.37),
            Color(red: 0.05, green: 0.21, blue: 0.26)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let warmAccentGradient = LinearGradient(
        colors: [terracotta, desertGold],
        startPoint: .leading,
        endPoint: .trailing
    )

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
        case nil: return nileTeal
        }
    }
}
