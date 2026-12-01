import SwiftData
import SwiftUI
import WidgetKit

// MARK: - Dedicated "Cards & XP" Tab

struct CardsAndXPTabView: View {
    @Environment(AppSettings.self) private var settings

    enum SectionTab: String, CaseIterable, Identifiable {
        case packs = "Mystery Packs"
        case collection = "My Cards"
        var id: String { rawValue }
    }

    @State private var selectedSection: SectionTab = .packs

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Top XP, Daily Hearts & Streak Banner
                VStack(spacing: 10) {
                    HStack(spacing: 12) {
                        // XP Counter
                        HStack(spacing: 6) {
                            Image(systemName: "star.circle.fill")
                                .foregroundStyle(settings.colorTheme.highlightGold)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("\(settings.totalXP) XP")
                                    .font(.headline.monospacedDigit().weight(.black))
                                    .foregroundStyle(.white)
                                Text("Pack: 1,000 XP")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.75))
                            }
                        }

                        Spacer()

                        // Daily Hearts (3 max — 0 Hearts loses a card)
                        VStack(alignment: .trailing, spacing: 2) {
                            HStack(spacing: 4) {
                                ForEach(0..<3, id: \.self) { idx in
                                    Image(systemName: idx < settings.dailyHearts ? "heart.fill" : "heart")
                                        .font(.subheadline)
                                        .foregroundStyle(idx < settings.dailyHearts ? Color(red: 1.0, green: 0.36, blue: 0.38) : .white.opacity(0.32))
                                }
                            }
                            Text("Daily Hearts")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.75))
                        }

                        // Collection Progress Pill
                        Text("\(settings.uniqueAnimalsOwnedCount)/\(AnimalCardCatalog.all.count)")
                            .font(.caption.monospacedDigit().weight(.black))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(.white.opacity(0.18))
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }

                    if let lostBanner = settings.lostCardBanner {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.yellow)
                            Text(lostBanner)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                            Spacer()
                            Button {
                                withAnimation { settings.lostCardBanner = nil }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.white.opacity(0.75))
                            }
                        }
                        .padding(10)
                        .background(Color.red.opacity(0.35))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    Picker("Section", selection: $selectedSection) {
                        ForEach(SectionTab.allCases) { tab in
                            Text(tab.rawValue).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(settings.colorTheme.cardGradient)

                if selectedSection == .packs {
                    AnimalPackShopContent(onSwitchToCollection: {
                        withAnimation(.snappy) { selectedSection = .collection }
                    })
                } else {
                    AnimalCollectionContent()
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Cards & XP")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(settings.currentStreak > 0 ? .orange : .secondary)
                        Text("\(settings.currentStreak)")
                            .font(.subheadline.monospacedDigit().weight(.bold))
                            .foregroundStyle(.primary)
                    }
                    .fixedSize()
                }
                ToolbarItem(placement: .topBarTrailing) {
                    DailyHeartsToolbarBadge(hearts: settings.dailyHearts)
                }
            }
        }
    }
}

// MARK: - Physical Trading Card View (Equal Front/Back Height + True Black Silhouettes + Animated Foil Sheen)

struct AnimalTradingCardView: View {
    @Environment(AudioManager.self) private var audioManager
    let card: AnimalCard
    let isFoil: Bool
    let starLevel: Int
    let isLocked: Bool
    var compact: Bool = false

    @State private var isFlipped = false
    @State private var shimmerPhase: CGFloat = -1.2

    private let fullCardHeight: CGFloat = 415

    var body: some View {
        Group {
            if compact {
                // Compact grid cards do NOT attach their own tap gesture so parent Button/sheet taps always fire reliably.
                cardFront
            } else {
                ZStack {
                    cardFront
                        .frame(height: fullCardHeight)
                        .opacity(isFlipped ? 0 : 1)
                        .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))

                    if !isLocked {
                        cardBack
                            .frame(height: fullCardHeight)
                            .opacity(isFlipped ? 1 : 0)
                            .rotation3DEffect(.degrees(isFlipped ? 0 : -180), axis: (x: 0, y: 1, z: 0))
                    }
                }
                .animation(.spring(response: 0.45, dampingFraction: 0.78), value: isFlipped)
                .contentShape(Rectangle())
                .onTapGesture {
                    if !isLocked {
                        Haptics.flip()
                        isFlipped.toggle()
                    }
                }
            }
        }
        .onAppear {
            if isFoil && !isLocked {
                withAnimation(.linear(duration: 2.6).repeatForever(autoreverses: false)) {
                    shimmerPhase = 1.6
                }
            }
        }
    }

    private var cardFront: some View {
        VStack(spacing: compact ? 6 : 10) {
            // Top trading-card header bar
            HStack(spacing: 4) {
                Text(card.rarity.shortLabel)
                    .font(.system(size: compact ? 8 : 10, weight: .black))
                    .padding(.horizontal, compact ? 6 : 8)
                    .padding(.vertical, 3)
                    .background(card.rarity.borderColor)
                    .foregroundStyle(card.rarity == .legendary ? .black : .white)
                    .clipShape(Capsule())
                    .lineLimit(1)

                Spacer(minLength: 2)

                if isFoil && !isLocked {
                    Label("FOIL", systemImage: "sparkles")
                        .font(.system(size: compact ? 8 : 10, weight: .black))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            LinearGradient(colors: [.pink, .yellow, .cyan], startPoint: .leading, endPoint: .trailing)
                        )
                        .foregroundStyle(.black)
                        .clipShape(Capsule())
                }

                Text(card.formattedNumber)
                    .font(.system(size: compact ? 8 : 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.72))
            }

            // Framed Open-Source Cartoon Art Window (True Solid-Black Silhouette When Locked)
            ZStack {
                RoundedRectangle(cornerRadius: compact ? 12 : 16, style: .continuous)
                    .fill(isLocked ? AnyShapeStyle(Color(white: 0.14)) : AnyShapeStyle(card.rarity.artBackdropGradient))

                if !isLocked {
                    Image(systemName: card.rarity == .ultraLegendary ? "crown.fill" : "rhombus.fill")
                        .font(.system(size: compact ? 44 : 84))
                        .foregroundStyle(.white.opacity(0.22))
                }

                if isLocked {
                    // Solid black silhouette — zero facial details visible until collected
                    Image(card.assetName)
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(.black)
                        .padding(compact ? 12 : 20)

                    Image(systemName: "questionmark")
                        .font(.system(size: compact ? 24 : 42, weight: .black))
                        .foregroundStyle(.white.opacity(0.55))
                } else {
                    Image(card.assetName)
                        .resizable()
                        .scaledToFit()
                        .padding(compact ? 10 : 18)
                }

                if card.rarity == .ultraLegendary && !isLocked {
                    VStack {
                        HStack {
                            Spacer()
                            Image(systemName: "crown.fill")
                                .font(.system(size: compact ? 12 : 18))
                                .foregroundStyle(Color(red: 1.0, green: 0.84, blue: 0.25))
                                .shadow(color: .black.opacity(0.5), radius: 3)
                                .padding(6)
                        }
                        Spacer()
                    }
                }
            }
            .frame(height: compact ? 92 : 178)
            .overlay(
                RoundedRectangle(cornerRadius: compact ? 12 : 16, style: .continuous)
                    .strokeBorder(isLocked ? Color.white.opacity(0.15) : card.rarity.borderColor.opacity(0.85), lineWidth: compact ? 1.5 : 2)
            )

            // Nameplate
            VStack(spacing: compact ? 2 : 5) {
                if isLocked {
                    Text("???")
                        .font(.system(size: compact ? 15 : 22, weight: .black))
                        .foregroundStyle(.white.opacity(0.45))
                    Text("Uncollected")
                        .font(.system(size: compact ? 9 : 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.38))
                } else {
                    Text(card.arabicScript)
                        .font(.system(size: compact ? 18 : 28, weight: .bold))
                        .foregroundStyle(.white)
                        .environment(\.layoutDirection, .rightToLeft)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                    Text(card.franco)
                        .font(.system(size: compact ? 13 : 19, weight: .black))
                        .foregroundStyle(card.rarity.borderColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    if !compact {
                        Text(card.pronunciation)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white.opacity(0.9))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(.black.opacity(0.32))
                            .clipShape(Capsule())
                    }

                    Text(card.englishName)
                        .font(.system(size: compact ? 11 : 15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .lineLimit(1)
                }
            }

            if !compact {
                Spacer(minLength: 0)
            }

            // Bottom Stars / Flip hint
            if !isLocked {
                HStack {
                    HStack(spacing: 2) {
                        ForEach(0..<3, id: \.self) { idx in
                            Image(systemName: idx < starLevel ? "star.fill" : "star")
                                .font(.system(size: compact ? 8 : 11))
                                .foregroundStyle(idx < starLevel ? Color(red: 1.0, green: 0.84, blue: 0.28) : .white.opacity(0.28))
                        }
                    }
                    Spacer()
                    if !compact {
                        Text("Tap to flip")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.65))
                    }
                }
            }
        }
        .padding(compact ? 10 : 16)
        .frame(maxWidth: .infinity, maxHeight: compact ? nil : fullCardHeight)
        .background(card.rarity.cardGradient)
        .overlay {
            if isFoil && !isLocked {
                foilOverlay
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: compact ? 16 : 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: compact ? 16 : 24, style: .continuous)
                .strokeBorder(
                    isFoil && !isLocked
                        ? AnyShapeStyle(LinearGradient(colors: [.pink, .yellow, .mint, .cyan, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                        : AnyShapeStyle(card.rarity.borderColor),
                    lineWidth: compact ? 2 : 3.5
                )
        )
        .shadow(color: (isLocked ? .black : card.rarity.borderColor).opacity(compact ? 0.18 : 0.35), radius: compact ? 5 : 14, y: compact ? 3 : 6)
    }

    private var cardBack: some View {
        VStack(spacing: 12) {
            HStack {
                Text(card.rarity.shortLabel)
                    .font(.caption2.weight(.black))
                    .foregroundStyle(card.rarity.borderColor)
                Spacer()
                Text(card.formattedNumber)
                    .font(.caption2.monospaced().weight(.bold))
                    .foregroundStyle(.white.opacity(0.7))
            }

            Spacer(minLength: 2)

            Image(card.assetName)
                .resizable()
                .scaledToFit()
                .frame(width: 72, height: 72)

            Text("\(card.franco)  •  \(card.arabicScript)")
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(card.pronunciation)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(card.rarity.borderColor)

            Button {
                Haptics.tap()
                audioManager.speakArabic(
                    arabicScript: card.arabicScript,
                    franco: card.franco,
                    key: "animal-card-\(card.id)"
                )
            } label: {
                Label("Hear Egyptian Pronunciation", systemImage: "speaker.wave.2.fill")
                    .font(.subheadline.weight(.bold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(.white.opacity(0.18))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Spacer(minLength: 2)

            Text("Tap card to flip back")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.6))
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: fullCardHeight)
        .background(card.rarity.cardGradient)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(card.rarity.borderColor, lineWidth: 3.5)
        )
        .shadow(color: card.rarity.borderColor.opacity(0.35), radius: 14, y: 6)
    }

    private var foilOverlay: some View {
        GeometryReader { geo in
            LinearGradient(
                colors: [
                    .clear,
                    .white.opacity(0.08),
                    Color.cyan.opacity(0.24),
                    Color.yellow.opacity(0.22),
                    Color.pink.opacity(0.22),
                    .white.opacity(0.10),
                    .clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(width: geo.size.width * 1.4)
            .offset(x: shimmerPhase * geo.size.width)
            .blendMode(.screen)
            .allowsHitTesting(false)
        }
    }
}

// MARK: - 1,000 XP 1-Card Mystery Pack Content

struct AnimalPackShopContent: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Query private var existingWords: [VocabWord]

    var onSwitchToCollection: (() -> Void)? = nil

    @State private var latestPull: AnimalPackPullResult?
    @State private var isRipping = false
    @State private var packShake: CGFloat = 0
    @State private var statusMessage: String?

    private var canAffordPack: Bool {
        settings.totalXP >= AnimalCardStore.packCostXP
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                if let pull = latestPull {
                    VStack(spacing: 14) {
                        HStack(spacing: 8) {
                            if pull.isNewCard {
                                badgePill("NEW CARD", color: AppTheme.oliveSage)
                            } else {
                                badgePill("STAR LEVEL \(pull.updatedState.starLevel)", color: .orange)
                            }
                            if pull.isFoil {
                                badgePill("FOIL VARIANT", color: .purple)
                            }
                            if pull.xpRefunded > 0 {
                                badgePill("+\(pull.xpRefunded) XP Refund", color: settings.colorTheme.accentColor)
                            }
                        }

                        AnimalTradingCardView(
                            card: pull.card,
                            isFoil: pull.isFoil,
                            starLevel: pull.updatedState.starLevel,
                            isLocked: false
                        )
                        .frame(width: 296)
                        .transition(.scale(scale: 0.78).combined(with: .opacity))

                        HStack(spacing: 10) {
                            Button {
                                addAnimalToVault(pull.card)
                            } label: {
                                Label("Add to Vault", systemImage: "plus.circle.fill")
                                    .font(.caption.weight(.bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(settings.colorTheme.secondaryAccent)

                            Button {
                                settings.equippedMascotID = pull.card.id
                                Haptics.success()
                                statusMessage = "Equipped \(pull.card.franco) as your Streak Mascot."
                            } label: {
                                Label(
                                    settings.equippedMascotID == pull.card.id ? "Mascot Equipped" : "Equip Mascot",
                                    systemImage: "sparkles"
                                )
                                .font(.caption.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                } else {
                    mysteryPackPouch
                }

                // Open 1-Card Pack Button
                Button {
                    triggerPackRip()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "gift.fill")
                        Text(isRipping ? "Opening Pack..." : "Open 1-Card Pack  •  \(AnimalCardStore.packCostXP) XP")
                            .font(.headline.weight(.bold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(canAffordPack ? settings.colorTheme.accentColor : Color.gray.opacity(0.35))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .disabled(!canAffordPack || isRipping)

                if !canAffordPack {
                    Text("Earn \(AnimalCardStore.packCostXP - settings.totalXP) more XP from Flashcards and 5-Word Quizzes to open a pack.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                if let statusMessage {
                    Text(statusMessage)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.oliveSage)
                }

                // Daily Hearts Stakes Info Card
                VStack(alignment: .leading, spacing: 6) {
                    Label("Protect Your Cards with Daily Hearts", systemImage: "heart.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.red)
                    Text("Complete your daily practice goal each day to keep your 3 Hearts full. Missing a day costs 1 Heart—reaching 0 Hearts causes 1 random collected Animal Card to escape.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                // Transparent Odds Card
                VStack(alignment: .leading, spacing: 8) {
                    Label("Pure Pack Odds (1 Card Per Pack • No Pity)", systemImage: "dice.fill")
                        .font(.subheadline.weight(.bold))

                    ForEach(AnimalCardRarity.allCases) { rarity in
                        HStack {
                            Circle()
                                .fill(rarity.borderColor)
                                .frame(width: 10, height: 10)
                            Text(rarity.displayName)
                                .font(.caption.weight(.semibold))
                            if rarity == .common {
                                Text("(Cat & Dog most common)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(rarity.dropRateLabel)
                                .font(.caption.monospacedDigit().weight(.bold))
                                .foregroundStyle(rarity.borderColor)
                        }
                    }
                    Divider()
                    HStack {
                        Label("Foil Holographic Variant (any rarity)", systemImage: "sparkles")
                            .font(.caption.weight(.semibold))
                        Spacer()
                        Text("10%")
                            .font(.caption.monospacedDigit().weight(.bold))
                            .foregroundStyle(.purple)
                    }
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .padding()
        }
    }

    private var mysteryPackPouch: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(settings.colorTheme.cardGradient)
                    .frame(width: 220, height: 290)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(settings.colorTheme.highlightGold, lineWidth: 3)
                    )
                    .shadow(color: settings.colorTheme.highlightGold.opacity(0.3), radius: 14, y: 6)

                VStack(spacing: 14) {
                    Text("EGYPTIAN ANIMALS")
                        .font(.caption2.weight(.black))
                        .tracking(2)
                        .foregroundStyle(settings.colorTheme.highlightGold)

                    Image(systemName: "sparkles")
                        .font(.system(size: 52))
                        .foregroundStyle(settings.colorTheme.highlightGold)

                    Text("MYSTERY PACK")
                        .font(.title2.weight(.black))
                        .foregroundStyle(.white)

                    Text("1 Collectible Card\n10% Chance for Foil")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                }
            }
            .rotationEffect(.degrees(Double(packShake)))
        }
        .padding(.vertical, 4)
    }

    private func badgePill(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.caption2.weight(.black))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(color)
            .foregroundStyle(.white)
            .clipShape(Capsule())
    }

    private func triggerPackRip() {
        guard canAffordPack, !isRipping else { return }
        isRipping = true
        latestPull = nil
        statusMessage = nil
        Haptics.tap()

        withAnimation(.easeInOut(duration: 0.08).repeatCount(6, autoreverses: true)) {
            packShake = 6
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.52) {
            packShake = 0
            let result = settings.openAnimalMysteryPack()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.72)) {
                latestPull = result
                isRipping = false
            }
        }
    }

    private func addAnimalToVault(_ card: AnimalCard) {
        let key = card.franco.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if existingWords.contains(where: { $0.franco.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) == key }) {
            statusMessage = "\(card.franco) is already in your Flashcard Vault."
            return
        }
        let word = VocabWord(
            franco: card.franco,
            pronunciation: card.pronunciation,
            arabicScript: card.arabicScript,
            meaning: card.englishName,
            notes: card.cultureNote,
            category: WordCategory.peoplePlaces.rawValue
        )
        modelContext.insert(word)
        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()
        Haptics.success()
        statusMessage = "Added \(card.franco) (\(card.englishName)) to your Vault."
    }
}

// MARK: - Dedicated "My Cards" Collection Grid Content

struct AnimalCollectionContent: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Query private var existingWords: [VocabWord]

    enum CollectionFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case owned = "Owned"
        case common = "Common"
        case rare = "Rare"
        case legendary = "Legendary"
        case ultra = "Ultra"
        case foil = "Foil"
        var id: String { rawValue }
    }

    @State private var filter: CollectionFilter = .all
    @State private var inspectedCard: AnimalCard?
    @State private var toastMessage: String?

    private var filteredCards: [AnimalCard] {
        AnimalCardCatalog.all.filter { card in
            let state = settings.animalCollection[card.id]
            switch filter {
            case .all: return true
            case .owned: return (state?.count ?? 0) > 0
            case .common: return card.rarity == .common
            case .rare: return card.rarity == .rare
            case .legendary: return card.rarity == .legendary
            case .ultra: return card.rarity == .ultraLegendary
            case .foil: return state?.hasFoil == true
            }
        }
    }

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                // Rarity Filter Chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(CollectionFilter.allCases) { f in
                            Button {
                                withAnimation(.snappy) { filter = f }
                            } label: {
                                Text(f.rawValue)
                                    .font(.caption.weight(.bold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(filter == f ? settings.colorTheme.accentColor : Color(.secondarySystemGroupedBackground))
                                    .foregroundStyle(filter == f ? .white : .primary)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }

                // 2-Column Trading Card Grid (Wrapped in Button so tapping collected cards ALWAYS opens viewer!)
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(filteredCards) { card in
                        let state = settings.animalCollection[card.id]
                        let owned = (state?.count ?? 0) > 0
                        Button {
                            if owned {
                                Haptics.tap()
                                toastMessage = nil
                                inspectedCard = card
                            }
                        } label: {
                            AnimalTradingCardView(
                                card: card,
                                isFoil: state?.hasFoil ?? false,
                                starLevel: state?.starLevel ?? 1,
                                isLocked: !owned,
                                compact: true
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(!owned)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical, 12)
        }
        .sheet(item: $inspectedCard) { card in
            let state = settings.animalCollection[card.id] ?? OwnedAnimalCardState(count: 1)
            NavigationStack {
                ScrollView {
                    VStack(spacing: 18) {
                        AnimalTradingCardView(
                            card: card,
                            isFoil: state.hasFoil,
                            starLevel: state.starLevel,
                            isLocked: false
                        )
                        .frame(width: 296)
                        .padding(.top, 8)

                        Text("Owned: \(state.count)x" + (state.hasFoil ? "  •  Foil Unlocked (\(state.foilCount)x)" : ""))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        VStack(spacing: 10) {
                            Button {
                                settings.equippedMascotID = (settings.equippedMascotID == card.id) ? nil : card.id
                                Haptics.success()
                                toastMessage = settings.equippedMascotID == card.id
                                    ? "Equipped \(card.franco) on your Streak Widget."
                                    : "Mascot unequipped."
                            } label: {
                                Label(
                                    settings.equippedMascotID == card.id ? "Equipped as Streak Mascot" : "Equip as Streak Mascot",
                                    systemImage: "sparkles"
                                )
                                .font(.subheadline.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(settings.colorTheme.accentColor)

                            Button {
                                addCardToVault(card)
                            } label: {
                                Label("Add \(card.franco) to Flashcard Vault", systemImage: "plus.circle")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                            }
                            .buttonStyle(.bordered)
                        }
                        .padding(.horizontal, 24)

                        if let toastMessage {
                            Text(toastMessage)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.oliveSage)
                        }
                    }
                    .padding()
                }
                .background(Color(.systemGroupedBackground))
                .navigationTitle(card.englishName)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { inspectedCard = nil }
                    }
                }
            }
        }
    }

    private func addCardToVault(_ card: AnimalCard) {
        let key = card.franco.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if existingWords.contains(where: { $0.franco.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) == key }) {
            toastMessage = "\(card.franco) is already in your Vault."
            return
        }
        let word = VocabWord(
            franco: card.franco,
            pronunciation: card.pronunciation,
            arabicScript: card.arabicScript,
            meaning: card.englishName,
            notes: card.cultureNote,
            category: WordCategory.peoplePlaces.rawValue
        )
        modelContext.insert(word)
        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()
        Haptics.success()
        toastMessage = "Added \(card.franco) to your Flashcard Vault."
    }
}
