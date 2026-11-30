import SwiftData
import SwiftUI

struct MainTabView: View {
    @Environment(AppSettings.self) private var settings
    @Query private var words: [VocabWord]

    @Binding var showingQuickAdd: Bool
    @Binding var quickAddAutoRecord: Bool
    @Binding var deepLinkedWordID: UUID?
    @Binding var deepLinkedTab: Int?
    @Binding var activeAppLockTarget: AppLockTarget?

    @State private var selectedTab = 0
    @State private var presentedWord: VocabWord?

    var body: some View {
        TabView(selection: $selectedTab) {
            WordVaultView()
                .tabItem {
                    Label("Vault", systemImage: "books.vertical.fill")
                }
                .tag(0)

            FlashcardDeckView()
                .tabItem {
                    Label("Practice", systemImage: "rectangle.portrait.on.rectangle.portrait.angled.fill")
                }
                .tag(1)

            DialoguesView()
                .tabItem {
                    Label("Dialogues", systemImage: "bubble.left.and.bubble.right.fill")
                }
                .tag(2)

            ProgressViewTab(activeAppLockTarget: $activeAppLockTarget)
                .tabItem {
                    Label("Customize", systemImage: "slider.horizontal.3")
                }
                .tag(3)
        }
        .sheet(isPresented: $showingQuickAdd) {
            WordEditorSheet(wordToEdit: nil, autoStartRecording: quickAddAutoRecord)
        }
        .onAppear {
            resolveDeepLinkedWordIfReady()
            if let tab = deepLinkedTab {
                selectedTab = tab
                deepLinkedTab = nil
            }
        }
        .onChange(of: deepLinkedWordID) { _, _ in
            resolveDeepLinkedWordIfReady()
        }
        .onChange(of: words.count) { _, _ in
            resolveDeepLinkedWordIfReady()
        }
        .onChange(of: deepLinkedTab) { _, newTab in
            if let newTab {
                selectedTab = newTab
                deepLinkedTab = nil
            }
        }
        .sheet(item: $presentedWord) { word in
            NavigationStack {
                WordDetailView(word: word)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close") { presentedWord = nil }
                        }
                    }
            }
        }
        .fullScreenCover(item: $activeAppLockTarget) { target in
            AppLockQuizView(appName: target.appName)
        }
    }

    /// Safely resolves widget/notification deep-links even on cold launch when `@Query` finishes slightly after `onOpenURL`.
    private func resolveDeepLinkedWordIfReady() {
        guard let targetID = deepLinkedWordID else { return }
        if let match = words.first(where: { $0.id == targetID }) {
            selectedTab = 0
            presentedWord = match
            deepLinkedWordID = nil
        }
    }
}

// MARK: - Full-Screen App Lock Unlock Quiz

private struct LockQuizQuestion: Identifiable {
    let id = UUID()
    let wordID: UUID
    let promptTitle: String
    let promptArabic: String
    let promptPronunciation: String
    let francoForTTS: String
    let arabicForTTS: String
    let choices: [String]
    let correctAnswer: String
}

struct AppLockQuizView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppSettings.self) private var settings
    @Environment(AudioManager.self) private var audioManager
    @Query private var allWords: [VocabWord]

    let appName: String

    @State private var questions: [LockQuizQuestion] = []
    @State private var currentIndex = 0
    @State private var selectedChoice: String? = nil
    @State private var isCorrectSelection: Bool? = nil
    @State private var unlocked = false
    @State private var usedEmergencyPass = false

    private var requiredCount: Int {
        max(1, settings.appLockQuestionsCount)
    }

    private var currentQuestion: LockQuizQuestion? {
        guard currentIndex >= 0 && currentIndex < questions.count else { return nil }
        return questions[currentIndex]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                settings.colorTheme.cardGradient
                    .ignoresSafeArea()

                if unlocked {
                    unlockedSuccessView
                } else if let question = currentQuestion {
                    quizContentView(question)
                } else {
                    ProgressView()
                        .tint(.white)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        audioManager.stopAllAudio()
                        dismiss()
                    } label: {
                        Label("Stay in Kalam", systemImage: "xmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }
            }
            .onAppear {
                if questions.isEmpty {
                    buildQuestions()
                }
            }
            .onDisappear {
                audioManager.stopAllAudio()
            }
        }
    }

    private func quizContentView(_ q: LockQuizQuestion) -> some View {
        VStack(spacing: 20) {
            // Lock Header
            VStack(spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(settings.colorTheme.highlightGold)
                    Text("Unlock \(appName)")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                }

                // Progress dots
                HStack(spacing: 8) {
                    ForEach(0..<requiredCount, id: \.self) { idx in
                        Capsule()
                            .fill(idx < currentIndex ? Color(red: 0.45, green: 0.85, blue: 0.55) : (idx == currentIndex ? settings.colorTheme.highlightGold : .white.opacity(0.25)))
                            .frame(width: idx == currentIndex ? 26 : 12, height: 7)
                            .animation(.snappy, value: currentIndex)
                    }
                }

                Text("Answer \(requiredCount - currentIndex) more to unlock for \(settings.appLockUnlockMinutes) min")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.78))
            }
            .padding(.top, 8)

            // Prompt Card
            VStack(spacing: 10) {
                if !q.promptArabic.isEmpty {
                    Text(q.promptArabic)
                        .font(.system(size: settings.scaled(36), weight: .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .environment(\.layoutDirection, .rightToLeft)
                }

                Text(q.promptTitle)
                    .font(.system(size: settings.scaled(24), weight: .bold))
                    .foregroundStyle(settings.colorTheme.highlightGold)
                    .multilineTextAlignment(.center)

                if !q.promptPronunciation.isEmpty {
                    Text(q.promptPronunciation)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.86))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(.black.opacity(0.22))
                        .clipShape(Capsule())
                }

                Button {
                    Haptics.tap()
                    audioManager.speakArabic(
                        arabicScript: q.arabicForTTS,
                        franco: q.francoForTTS,
                        key: "lock-quiz-\(q.id.uuidString)"
                    )
                } label: {
                    Label("Hear Pronunciation", systemImage: "speaker.wave.2.fill")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(.white.opacity(0.18))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .padding(22)
            .frame(maxWidth: .infinity)
            .background(.white.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal)

            // Multiple Choice Options
            VStack(spacing: 11) {
                ForEach(q.choices, id: \.self) { choice in
                    let isPicked = selectedChoice == choice
                    let isRightAnswer = choice == q.correctAnswer
                    let bgColor: Color = {
                        guard selectedChoice != nil else { return .white.opacity(0.14) }
                        if isRightAnswer { return Color(red: 0.24, green: 0.68, blue: 0.40) }
                        if isPicked { return Color(red: 0.82, green: 0.24, blue: 0.24) }
                        return .white.opacity(0.08)
                    }()

                    Button {
                        handleAnswer(choice, for: q)
                    } label: {
                        HStack {
                            Text(choice)
                                .font(.system(size: settings.scaled(16), weight: .semibold))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.leading)
                            Spacer()
                            if selectedChoice != nil && isRightAnswer {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.white)
                            } else if isPicked && !isRightAnswer {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.white)
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 15)
                        .frame(maxWidth: .infinity)
                        .background(bgColor)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(selectedChoice != nil)
                }
            }
            .padding(.horizontal)

            Spacer(minLength: 4)

            if settings.remainingFreePassesToday > 0 {
                Button {
                    Haptics.tap()
                    if settings.useEmergencyPass(for: appName) {
                        usedEmergencyPass = true
                        withAnimation(.spring) { unlocked = true }
                    }
                } label: {
                    Text("Use Emergency Pass (\(settings.remainingFreePassesToday) left today)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.72))
                }
                .padding(.bottom, 10)
            }
        }
    }

    private var unlockedSuccessView: some View {
        VStack(spacing: 18) {
            Image(systemName: "lock.open.fill")
                .font(.system(size: 62))
                .foregroundStyle(Color(red: 0.45, green: 0.88, blue: 0.56))

            Text("\(appName) Unlocked!")
                .font(.title.weight(.bold))
                .foregroundStyle(.white)

            Text(
                usedEmergencyPass
                    ? "Emergency pass used. \(appName) is unlocked for \(settings.appLockUnlockMinutes) minutes."
                    : "Bravo! You earned \(settings.appLockUnlockMinutes) minutes on \(appName) and +25 XP!"
            )
            .font(.subheadline)
            .foregroundStyle(.white.opacity(0.86))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 28)

            Button {
                Haptics.success()
                dismiss()
            } label: {
                Text("Done — Switch Back to \(appName)")
                    .font(.headline.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(.white)
                    .foregroundStyle(settings.colorTheme.secondaryAccent)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .padding(.horizontal, 28)
            .padding(.top, 8)
        }
    }

    private func buildQuestions() {
        let pool = allWords.filter { !$0.isMastered }
        let source = pool.count >= 4 ? pool : allWords
        guard !source.isEmpty else {
            unlocked = true
            return
        }

        var generated: [LockQuizQuestion] = []
        var usedIDs = Set<UUID>()

        for _ in 0..<requiredCount {
            let candidates = source.filter { !usedIDs.contains($0.id) }
            guard let target = VocabWord.pickWeightedWord(from: candidates.isEmpty ? source : candidates) else { continue }
            usedIDs.insert(target.id)
            generated.append(makeQuestion(for: target, from: source))
        }
        questions = generated
    }

    private func makeQuestion(for target: VocabWord, from source: [VocabWord]) -> LockQuizQuestion {
        let mode: AppLockQuizMode = {
            if settings.appLockQuizMode == .mixed {
                return Bool.random() ? .arabicToEnglish : .englishToArabic
            }
            return settings.appLockQuizMode
        }()

        let distractors = source
            .filter { $0.id != target.id }
            .shuffled()
            .prefix(3)

        if mode == .englishToArabic {
            let correct = target.franco
            var opts = distractors.map(\.franco).filter { $0 != correct }
            opts.append(correct)
            return LockQuizQuestion(
                wordID: target.id,
                promptTitle: target.meaning,
                promptArabic: "",
                promptPronunciation: "Pick the Egyptian Arabic phrase",
                francoForTTS: target.franco,
                arabicForTTS: target.arabicScript,
                choices: Array(Set(opts)).shuffled(),
                correctAnswer: correct
            )
        } else {
            let correct = target.meaning
            var opts = distractors.map(\.meaning).filter { $0 != correct }
            opts.append(correct)
            return LockQuizQuestion(
                wordID: target.id,
                promptTitle: target.franco,
                promptArabic: target.arabicScript,
                promptPronunciation: target.pronunciation,
                francoForTTS: target.franco,
                arabicForTTS: target.arabicScript,
                choices: Array(Set(opts)).shuffled(),
                correctAnswer: correct
            )
        }
    }

    private func handleAnswer(_ choice: String, for question: LockQuizQuestion) {
        selectedChoice = choice
        let correct = (choice == question.correctAnswer)
        isCorrectSelection = correct

        if correct {
            Haptics.success()
            settings.recordPracticeActivity(xp: 10, countsTowardGoal: true)
        } else {
            Haptics.learning()
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + (correct ? 0.55 : 1.05)) {
            selectedChoice = nil
            isCorrectSelection = nil

            if correct {
                if currentIndex + 1 < questions.count {
                    withAnimation(.snappy) {
                        currentIndex += 1
                    }
                } else {
                    settings.markAppUnlocked(appName: appName, earnedByQuiz: true)
                    withAnimation(.spring) {
                        unlocked = true
                    }
                }
            } else {
                // Swap in a fresh word so they have to earn the unlock genuinely
                let source = allWords.filter { !$0.isMastered }
                let pool = source.count >= 4 ? source : allWords
                if let replacement = VocabWord.pickWeightedWord(from: pool, excluding: question.wordID) {
                    withAnimation(.snappy) {
                        questions[currentIndex] = makeQuestion(for: replacement, from: pool)
                    }
                }
            }
        }
    }
}
