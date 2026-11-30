import SwiftUI

/// Crisp ♂ / ♀ / ♂/♀ badge for gendered Egyptian Arabic words and phrases.
struct GenderBadgeView: View {
    let gender: WordGender
    var compact: Bool = false
    var onDarkCard: Bool = false

    var body: some View {
        if gender != .neutral {
            Text(compact ? gender.symbol : gender.shortLabel)
                .font(compact ? .caption2.weight(.bold) : .caption.weight(.bold))
                .padding(.horizontal, compact ? 6 : 9)
                .padding(.vertical, compact ? 2 : 4)
                .background(backgroundColor)
                .foregroundStyle(foregroundColor)
                .clipShape(Capsule())
        }
    }

    private var baseTint: Color {
        switch gender {
        case .masculine: return Color(red: 0.22, green: 0.56, blue: 0.88)
        case .feminine: return Color(red: 0.90, green: 0.34, blue: 0.52)
        case .both: return Color(red: 0.62, green: 0.42, blue: 0.86)
        case .neutral: return .clear
        }
    }

    private var backgroundColor: Color {
        onDarkCard ? baseTint.opacity(0.88) : baseTint.opacity(0.16)
    }

    private var foregroundColor: Color {
        onDarkCard ? .white : baseTint
    }
}
