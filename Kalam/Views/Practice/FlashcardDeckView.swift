import SwiftData
import SwiftUI
import WidgetKit

struct FlashcardDeckView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AudioManager.self) private var audioManager
    @Environment(AppSettings.self) private var settings
    @Query private var allWords: [VocabWord]

    @Binding var activeQuizSprint: QuizSprintLaunch?

    enum DirectionMode: String, CaseIterable {
        case shuffle = "Shuffle"
        case arToEn = "AR -> EN"
        case enToAr = "EN -> AR"

        var next: DirectionMode {
            switch self {
            case .shuffle: return .arToEn
            case .arToEn: return .enToAr
            case .enToAr: return .shuffle
            }
        }
    }

    @State private var selectedCategory: String? = nil
    @State private var includeMastered = false
    @State private var directionMode: DirectionMode = .shuffle
    @State private var showingCheatSheet = false
    @State private var showingSpeakingBeta = false

    @State private var sessionWordIDs: [UUID] = []
    @State private var sessionDirections: [StudyDirection] = []
    @State private var currentIndex = 0
    @State private var isFlipped = false
    @State private var dragOffset: CGSize = .zero
    @State private var isTransitioningCard = false
    @State private var reviewedCount = 0
    @State private var knownCount = 0
    @State private var sessionFinished = false
    @State private var masteredToast: String? = nil

    private let sessionLimit = 15
    private let swipeThreshold: CGFloat = 105

    private var currentWord: VocabWord? {
        guard currentIndex >= 0 && currentIndex < sessionWordIDs.count else { return nil }
        let targetID = sessionWordIDs[currentIndex]
        return allWords.first(where: { $0.id == targetID })
    }

    private var currentDirection: StudyDirection {
        guard currentIndex >= 0 && currentIndex < sessionDirections.count else { return .arToEn }
        return sessionDirections[currentIndex]
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                if let banner = settings.latestPrizeBanner {
                    HStack(spacing: 8) {
                        Text(banner)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                        Spacer()
                        Button {
                            withAnimation { settings.latestPrizeBanner = nil }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.white.opacity(0.8))
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(settings.colorTheme.accentColor)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                if let toast = masteredToast {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundStyle(.white)
                        Text(toast)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Spacer()
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(AppTheme.oliveSage)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                controlBar

                if sessionFinished {
                    sessionCompleteView
                } else if let word = currentWord {
                    VStack(spacing: 14) {
                        progressBar

                        FlashcardCardView(
                            word: word,
                            isFlipped: isFlipped,
                            englishFirst: currentDirection == .enToAr,
                            dragOffset: dragOffset
                        ) {
                            guard !isTransitioningCard else { return }
                            Haptics.flip()
                            withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
                                isFlipped.toggle()
                            }
                        }
                        .id("\(currentIndex)-\(word.id.uuidString)")
                        .offset(x: dragOffset.width, y: dragOffset.height * 0.22)
                        .rotationEffect(.degrees(Double(dragOffset.width / 22)))
                        .gesture(
                            DragGesture(minimumDistance: 12)
                                .onChanged { value in
                                    guard !isTransitioningCard else { return }
                                    dragOffset = value.translation
                                }
                                .onEnded { value in
                                    guard !isTransitioningCard else { return }
                                    if value.translation.width > swipeThreshold {
                                        swipeOut(word: word, knewIt: true)
                                    } else if value.translation.width < -swipeThreshold {
                                        swipeOut(word: word, knewIt: false)
                                    } else {
                                        withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) {
                                            dragOffset = .zero
                                        }
                                    }
                                }
                        )
                        .padding(.horizontal)

                        actionButtons(for: word)
                            .padding(.horizontal)
                    }
                    Spacer(minLength: 8)
                } else {
                    emptyStateView
                }
            }
            .padding(.top, 8)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Quick Practice")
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
                ToolbarItemGroup(placement: .topBarTrailing) {
                    DailyHeartsToolbarBadge(hearts: settings.dailyHearts)

                    if settings.speakingTestBetaEnabled {
                        Button {
                            Haptics.tap()
                            showingSpeakingBeta = true
                        } label: {
                            Image(systemName: "waveform.badge.mic")
                                .foregroundStyle(settings.colorTheme.accentColor)
                        }
                        .accessibilityLabel("Speaking Test Beta")
                    }

                    Button {
                        Haptics.tap()
                        showingCheatSheet = true
                    } label: {
                        Text("2·3·7")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(settings.colorTheme.accentColor.opacity(0.16))
                            .foregroundStyle(settings.colorTheme.accentColor)
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel("Franco Cheat Sheet")

                    Button {
                        Haptics.tap()
                        buildSession()
                    } label: {
                        Image(systemName: "shuffle")
                    }
                    .accessibilityLabel("Shuffle New Session")
                }
            }
            .sheet(isPresented: $showingCheatSheet) {
                FrancoCheatSheetView()
            }
            .sheet(isPresented: $showingSpeakingBeta) {
                SpeakingTestBetaView()
            }
            .onAppear {
                if sessionWordIDs.isEmpty && !sessionFinished {
                    buildSession()
                }
            }
            .onChange(of: selectedCategory) { _, _ in buildSession() }
            .onChange(of: includeMastered) { _, _ in buildSession() }
        }
    }

    private var controlBar: some View {
        HStack(spacing: 10) {
            Menu {
                Button("All Categories") {
                    selectedCategory = nil
                }
                Divider()
                ForEach(WordCategory.allCases) { category in
                    Button {
                        selectedCategory = category.rawValue
                    } label: {
                        Label(category.shortName, systemImage: category.systemImage)
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                    Text(selectedCategory.map(WordCategory.shortLabel(for:)) ?? "All Topics")
                        .lineLimit(1)
                }
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(Capsule())
            }

            Button {
                Haptics.tap()
                withAnimation(.snappy) {
                    directionMode = directionMode.next
                    isFlipped = false
                    refreshSessionDirections()
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: directionMode == .shuffle ? "shuffle" : "arrow.left.arrow.right")
                    Text(directionMode.rawValue)
                }
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(Capsule())
            }

            Spacer()

            Button {
                Haptics.tap()
                activeQuizSprint = QuizSprintLaunch(seedWordID: nil, mode: settings.quizSprintMode)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "bolt.fill")
                    Text("5-Word Quiz")
                }
                .font(.caption.weight(.bold))
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .background(settings.colorTheme.accentColor)
                .foregroundStyle(.white)
                .clipShape(Capsule())
            }

            Toggle(isOn: $includeMastered) {
                Image(systemName: includeMastered ? "checkmark.seal.fill" : "checkmark.seal")
                    .font(.caption.weight(.semibold))
            }
            .toggleStyle(.button)
            .buttonBorderShape(.capsule)
            .tint(AppTheme.oliveSage)
            .accessibilityLabel("Include Mastered Words")
        }
        .padding(.horizontal)
    }

    private var progressBar: some View {
        VStack(spacing: 6) {
            HStack {
                Text("Card \(min(currentIndex + 1, max(1, sessionWordIDs.count))) of \(max(1, sessionWordIDs.count))")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("Today: \(settings.todayReviewsCount)/\(settings.dailyStreakGoal)W • \(settings.todayQuizzesCount)/\(settings.dailyQuizGoal)Q")
                    .font(.caption2.monospacedDigit().weight(.bold))
                    .foregroundStyle(settings.isGoalMetToday ? AppTheme.oliveSage : settings.colorTheme.accentColor)
            }
            ProgressView(value: Double(min(currentIndex, sessionWordIDs.count)), total: Double(max(1, sessionWordIDs.count)))
                .tint(settings.colorTheme.accentColor)
        }
        .padding(.horizontal)
    }

    private func actionButtons(for word: VocabWord) -> some View {
        HStack(spacing: 14) {
            Button {
                swipeOut(word: word, knewIt: false)
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "arrow.counterclockwise.circle.fill")
                        .font(.title2)
                    Text("Still Learning")
                        .font(.subheadline.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(settings.colorTheme.accentColor.opacity(0.16))
                .foregroundStyle(settings.colorTheme.accentColor)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)

            Button {
                swipeOut(word: word, knewIt: true)
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                    Text("Know It")
                        .font(.subheadline.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(AppTheme.oliveSage)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private var sessionCompleteView: some View {
        VStack(spacing: 18) {
            Image(systemName: "party.popper.fill")
                .font(.system(size: 54))
                .foregroundStyle(settings.colorTheme.highlightGold)

            Text("Bravo! Session Complete")
                .font(.title2.weight(.bold))

            Text("You reviewed \(reviewedCount) cards and knew \(knownCount) of them.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                Haptics.tap()
                buildSession()
            } label: {
                Label("Practice Another Round", systemImage: "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(settings.colorTheme.accentColor)
            .padding(.top, 8)
        }
        .padding(28)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding()
        .frame(maxHeight: .infinity)
    }

    private var emptyStateView: some View {
        ContentUnavailableView {
            Label("All Caught Up!", systemImage: "checkmark.seal.fill")
        } description: {
            Text("You've mastered every word in this filter. Toggle Mastered on to review them again, or pick another topic.")
        } actions: {
            Button("Include Mastered Words") {
                includeMastered = true
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxHeight: .infinity)
    }

    private func buildSession() {
        audioManager.stopAllAudio()
        sessionFinished = false
        isTransitioningCard = false
        currentIndex = 0
        isFlipped = false
        dragOffset = .zero
        reviewedCount = 0
        knownCount = 0

        let pool = allWords.filter { word in
            if !includeMastered && word.isMastered { return false }
            if let selectedCategory, word.category != selectedCategory { return false }
            return true
        }

        var remaining = pool
        var pickedIDs: [UUID] = []
        let targetCount = min(sessionLimit, remaining.count)

        while pickedIDs.count < targetCount, !remaining.isEmpty {
            if let next = VocabWord.pickWeightedWord(from: remaining) {
                pickedIDs.append(next.id)
                remaining.removeAll { $0.id == next.id }
            } else {
                break
            }
        }

        sessionWordIDs = pickedIDs
        refreshSessionDirections()
    }

    private func refreshSessionDirections() {
        sessionDirections = sessionWordIDs.map { id in
            switch directionMode {
            case .arToEn:
                return .arToEn
            case .enToAr:
                return .enToAr
            case .shuffle:
                if let w = allWords.first(where: { $0.id == id }) {
                    return w.recommendedDirection
                }
                return Bool.random() ? .arToEn : .enToAr
            }
        }
    }

    private func swipeOut(word: VocabWord, knewIt: Bool) {
        guard !isTransitioningCard else { return }
        isTransitioningCard = true

        if knewIt {
            Haptics.success()
        } else {
            Haptics.learning()
        }

        withAnimation(.easeOut(duration: 0.18)) {
            dragOffset = CGSize(width: knewIt ? 480 : -480, height: 18)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            if knewIt {
                handleKnowIt(word)
            } else {
                handleStillLearning(word)
            }
            isTransitioningCard = false
        }
    }

    private func handleStillLearning(_ word: VocabWord) {
        audioManager.stopAllAudio()
        let dir = currentDirection
        word.markStillLearning(direction: dir)
        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()

        settings.recordPracticeActivity(xp: 10, countsTowardGoal: true)
        reviewedCount += 1

        if sessionWordIDs.count < 25 {
            let reinsertIndex = min(currentIndex + 3, sessionWordIDs.count)
            sessionWordIDs.insert(word.id, at: reinsertIndex)
            sessionDirections.insert(dir, at: min(reinsertIndex, sessionDirections.count))
        }

        advance()
    }

    private func handleKnowIt(_ word: VocabWord) {
        audioManager.stopAllAudio()
        let justMastered = word.markKnowIt(direction: currentDirection)
        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()

        let xpEarned = justMastered ? 25 : 15
        settings.recordPracticeActivity(xp: xpEarned, countsTowardGoal: true)
        reviewedCount += 1
        knownCount += 1

        if justMastered {
            let message = "Mastered: \(word.franco) (+25 XP)"
            withAnimation(.snappy) {
                masteredToast = message
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                if masteredToast == message {
                    withAnimation(.easeOut) {
                        masteredToast = nil
                    }
                }
            }
        }

        advance()
    }

    private func advance() {
        var tx = Transaction()
        tx.disablesAnimations = true
        withTransaction(tx) {
            dragOffset = .zero
            isFlipped = false
            if currentIndex + 1 < sessionWordIDs.count {
                currentIndex += 1
            } else {
                sessionFinished = true
            }
        }
    }
}
