import SwiftData
import SwiftUI
import WidgetKit

// MARK: - Physical Trading Card View (Front & Back Flip + Animated Foil Sheen)

struct AnimalTradingCardView: View {
    @Environment(AudioManager.self) private var audioManager
    let card: AnimalCard
    let isFoil: Bool
    let starLevel: Int
    let isLocked: Bool
    var compact: Bool = false

    @State private var isFlipped = false
    @State private var shimmerPhase: CGFloat = -1.2

    var body: some View {
        ZStack {
            cardFront
                .opacity(isFlipped ? 0 : 1)
                .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))

            if !compact && !isLocked {
                cardBack
                    .opacity(isFlipped ? 1 : 0)
                    .rotation3DEffect(.degrees(isFlipped ? 0 : -180), axis: (x: 0, y: 1, z: 0))
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.78), value: isFlipped)
        .onTapGesture {
            if !compact && !isLocked {
                Haptics.flip()
                isFlipped.toggle()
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
                    Text("✨ FOIL")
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

            // Framed Open-Source Cartoon Art Window
            ZStack {
                RoundedRectangle(cornerRadius: compact ? 12 : 16, style: .continuous)
                    .fill(card.rarity.artBackdropGradient)

                // Subtle geometric diamond watermark
                Image(systemName: card.rarity == .ultraLegendary ? "crown.fill" : "rhombus.fill")
                    .font(.system(size: compact ? 44 : 84))
                    .foregroundStyle(.white.opacity(0.22))

                Image(card.assetName)
                    .resizable()
                    .scaledToFit()
                    .padding(compact ? 10 : 18)
                    .saturation(isLocked ? 0 : 1)
                    .brightness(isLocked ? -0.65 : 0)
                    .opacity(isLocked ? 0.32 : 1)

                if isLocked {
                    Image(systemName: "questionmark")
                        .font(.system(size: compact ? 26 : 44, weight: .black))
                        .foregroundStyle(.white.opacity(0.85))
                        .shadow(radius: 4)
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
                    .strokeBorder(card.rarity.borderColor.opacity(0.85), lineWidth: compact ? 1.5 : 2)
            )

            // Nameplate
            VStack(spacing: compact ? 2 : 5) {
                if isLocked {
                    Text("???")
                        .font(.system(size: compact ? 15 : 22, weight: .black))
                        .foregroundStyle(.white.opacity(0.5))
                    Text("Open packs to discover")
                        .font(.system(size: compact ? 9 : 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.45))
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
        VStack(spacing: 14) {
            HStack {
                Text(card.rarity.shortLabel)
                    .font(.caption2.weight(.black))
                    .foregroundStyle(card.rarity.borderColor)
                Spacer()
                Text(card.formattedNumber)
                    .font(.caption2.monospaced().weight(.bold))
                    .foregroundStyle(.white.opacity(0.7))
            }

            Spacer(minLength: 4)

            Image(card.assetName)
                .resizable()
                .scaledToFit()
                .frame(width: 72, height: 72)

            Text("\(card.franco) • \(card.arabicScript)")
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)

            Text(card.pronunciation)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(card.rarity.borderColor)

            Text(card.cultureNote)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))
                .multilineTextAlignment(.center)
                .padding(14)
                .background(.white.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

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
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.18))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Spacer(minLength: 4)

            Text("Tap card to flip back")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.6))
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 360)
        .background(card.rarity.cardGradient)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(card.rarity.borderColor, lineWidth: 3)
        )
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

// MARK: - 1,000 XP 1-Card Mystery Pack Shop

struct AnimalPackShopView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Query private var existingWords: [VocabWord]

    @State private var latestPull: AnimalPackPullResult?
    @State private var isRipping = false
    @State private var packShake: CGFloat = 0
    @State private var statusMessage: String?

    private var canAffordPack: Bool {
        settings.totalXP >= AnimalCardStore.packCostXP
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Balance Header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Your XP Balance")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text("\(settings.totalXP) XP")
                            .font(.title2.weight(.black))
                            .foregroundStyle(settings.colorTheme.accentColor)
                    }
                    Spacer()
                    NavigationLink {
                        AnimalCollectionView()
                    } label: {
                        Label("My Cards (\(settings.uniqueAnimalsOwnedCount)/\(AnimalCardCatalog.all.count))", systemImage: "square.grid.2x2.fill")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(settings.colorTheme.accentColor.opacity(0.15))
                            .foregroundStyle(settings.colorTheme.accentColor)
                            .clipShape(Capsule())
                    }
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                // Mystery Pack Visual or Pulled Card
                if let pull = latestPull {
                    VStack(spacing: 14) {
                        HStack(spacing: 8) {
                            if pull.isNewCard {
                                badgePill("NEW CARD!", color: AppTheme.oliveSage)
                            } else {
                                badgePill("STAR UP ★\(pull.updatedState.starLevel)", color: .orange)
                            }
                            if pull.isFoil {
                                badgePill("✨ FOIL VARIANT!", color: .purple)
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
                        .frame(maxWidth: 300)
                        .transition(.scale(scale: 0.75).combined(with: .opacity))

                        HStack(spacing: 10) {
                            Button {
                                addAnimalToVault(pull.card)
                            } label: {
                                Label("Add to Flashcards", systemImage: "plus.circle.fill")
                                    .font(.caption.weight(.bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(settings.colorTheme.secondaryAccent)

                            Button {
                                settings.equippedMascotID = pull.card.id
                                Haptics.success()
                                statusMessage = "Equipped \(pull.card.franco) as your Streak Mascot!"
                            } label: {
                                Label(
                                    settings.equippedMascotID == pull.card.id ? "Mascot ✓" : "Equip Mascot",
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
                        Text(isRipping ? "Opening Pack..." : "Open 1-Card Pack • \(AnimalCardStore.packCostXP) XP")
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
                    Text("Earn \(AnimalCardStore.packCostXP - settings.totalXP) more XP from Flashcards, 5-Word Quizzes & Dialogues to open a pack!")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                if let statusMessage {
                    Text(statusMessage)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.oliveSage)
                }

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
                        Text("✨ Foil Holographic Variant (any rarity)")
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
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Mystery Packs")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var mysteryPackPouch: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(settings.colorTheme.cardGradient)
                    .frame(width: 230, height: 310)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(settings.colorTheme.highlightGold, lineWidth: 3)
                    )
                    .shadow(color: settings.colorTheme.highlightGold.opacity(0.3), radius: 16, y: 8)

                VStack(spacing: 14) {
                    Text("EGYPTIAN ANIMALS")
                        .font(.caption2.weight(.black))
                        .tracking(2)
                        .foregroundStyle(settings.colorTheme.highlightGold)

                    Image(systemName: "sparkles")
                        .font(.system(size: 56))
                        .foregroundStyle(settings.colorTheme.highlightGold)

                    Text("MYSTERY PACK")
                        .font(.title2.weight(.black))
                        .foregroundStyle(.white)

                    Text("1 Collectible Card\nChance for ✨ Foil")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                }
            }
            .rotationEffect(.degrees(Double(packShake)))
        }
        .padding(.vertical, 6)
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
            statusMessage = "\(card.franco) is already in your Flashcard Vault!"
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
        statusMessage = "Added \(card.franco) (\(card.englishName)) to your Vault!"
    }
}

// MARK: - Dedicated "My Cards" Collection Page

struct AnimalCollectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Query private var existingWords: [VocabWord]

    enum CollectionFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case common = "Common"
        case rare = "Rare"
        case legendary = "Legendary"
        case ultra = "Ultra"
        case foil = "✨ Foil"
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
            VStack(spacing: 16) {
                // Collection Progress Banner
                VStack(spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Egyptian Menagerie")
                                .font(.headline)
                                .foregroundStyle(.white)
                            Text("\(settings.uniqueAnimalsOwnedCount) of \(AnimalCardCatalog.all.count) unique animals collected • \(settings.packsOpenedCount) packs opened")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.8))
                        }
                        Spacer()
                        if let mascot = settings.equippedMascot {
                            Image(mascot.assetName)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 38, height: 38)
                                .padding(4)
                                .background(.white.opacity(0.18))
                                .clipShape(Circle())
                        }
                    }

                    ProgressView(
                        value: Double(settings.uniqueAnimalsOwnedCount),
                        total: Double(max(1, AnimalCardCatalog.all.count))
                    )
                    .tint(settings.colorTheme.highlightGold)
                }
                .padding(16)
                .background(settings.colorTheme.cardGradient)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .padding(.horizontal)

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

                // 2-Column Trading Card Grid
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(filteredCards) { card in
                        let state = settings.animalCollection[card.id]
                        let owned = (state?.count ?? 0) > 0
                        AnimalTradingCardView(
                            card: card,
                            isFoil: state?.hasFoil ?? false,
                            starLevel: state?.starLevel ?? 1,
                            isLocked: !owned,
                            compact: true
                        )
                        .onTapGesture {
                            if owned {
                                Haptics.tap()
                                inspectedCard = card
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical, 12)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("My Cards")
        .navigationBarTitleDisplayMode(.inline)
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
                        .frame(maxWidth: 310)
                        .padding(.top, 8)

                        Text("Owned: \(state.count)×" + (state.hasFoil ? " • ✨ Foil Unlocked (\(state.foilCount)×)" : ""))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        VStack(spacing: 10) {
                            Button {
                                settings.equippedMascotID = (settings.equippedMascotID == card.id) ? nil : card.id
                                Haptics.success()
                                toastMessage = settings.equippedMascotID == card.id
                                    ? "Equipped \(card.franco) on your Streak Widget!"
                                    : "Mascot unequipped."
                            } label: {
                                Label(
                                    settings.equippedMascotID == card.id ? "Equipped as Streak Mascot ✓" : "Equip as Streak Mascot",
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
        toastMessage = "Added \(card.franco) to your Flashcard Vault!"
    }
}
