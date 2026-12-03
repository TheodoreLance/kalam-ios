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
    @Binding var activeQuizSprint: QuizSprintLaunch?

    @State private var selectedTab = 0
    @State private var presentedWord: VocabWord?

    var body: some View {
        TabView(selection: $selectedTab) {
            WordVaultView()
                .tabItem {
                    Label("Vault", systemImage: "books.vertical.fill")
                }
                .tag(0)

            FlashcardDeckView(activeQuizSprint: $activeQuizSprint)
                .tabItem {
                    Label("Practice", systemImage: "rectangle.portrait.on.rectangle.portrait.angled.fill")
                }
                .tag(1)

            CardsAndXPTabView()
                .tabItem {
                    Label("Cards", systemImage: "rectangle.stack.fill")
                }
                .tag(2)

            ProgressViewTab(activeAppLockTarget: $activeAppLockTarget)
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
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
        .fullScreenCover(item: $activeQuizSprint) { launch in
            QuizSprintView(seedWordID: launch.seedWordID, initialMode: launch.mode)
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

// MARK: - 5-Word Quiz Sprint (Listen & Pick, Speed Match, Type Franco, 3-Heart Arcade, Mix All)

private struct SprintWordItem: Identifiable, Hashable {
    let id: UUID
    let franco: String
    let pronunciation: String
    let arabicScript: String
    let meaning: String
    let audioFileName: String?
    let hasAudio: Bool
}

private enum SprintQuestionKind {
    case listenAndPick
    case multipleChoiceARtoEN
    case multipleChoiceENtoAR
    case typeFranco
}

private struct SprintQuestion: Identifiable {
    let id = UUID()
    let word: SprintWordItem
    let kind: SprintQuestionKind
    let choices: [String]
    let correctAnswer: String
}

struct QuizSprintView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Environment(AudioManager.self) private var audioManager
    @Query private var allWords: [VocabWord]

    let seedWordID: UUID?
    let initialMode: QuizSprintMode

    @State private var selectedMode: QuizSprintMode
    @State private var sprintWords: [SprintWordItem] = []
    @State private var questions: [SprintQuestion] = []
    @State private var currentIndex = 0
    @State private var selectedChoice: String? = nil
    @State private var typedAnswer = ""
    @State private var typeResultCorrect: Bool? = nil
    @State private var hearts = 3
    @State private var correctCount = 0
    @State private var xpGained = 0
    @State private var xpLost = 0
    @State private var missedWords: [SprintWordItem] = []
    @State private var timedOut = false
    @State private var finished = false
    @State private var failedArcade = false

    // Timer & Speed Match state
    @State private var leftOrder: [SprintWordItem] = []
    @State private var rightOrder: [SprintWordItem] = []
    @State private var selectedLeftID: UUID? = nil
    @State private var matchedIDs: Set<UUID> = []
    @State private var wrongFlashID: UUID? = nil
    @State private var timeRemaining = 60
    @State private var sprintTimer: Timer? = nil

    init(seedWordID: UUID?, initialMode: QuizSprintMode) {
        self.seedWordID = seedWordID
        self.initialMode = initialMode
        _selectedMode = State(initialValue: initialMode)
    }

    private var currentQuestion: SprintQuestion? {
        guard currentIndex >= 0 && currentIndex < questions.count else { return nil }
        return questions[currentIndex]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                settings.colorTheme.cardGradient
                    .ignoresSafeArea()

                if finished {
                    sprintSummaryView
                } else if selectedMode == .speedMatch {
                    speedMatchView
                } else if let q = currentQuestion {
                    questionView(q)
                } else {
                    ProgressView()
                        .tint(.white)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        cleanup()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        ForEach(QuizSprintMode.allCases) { mode in
                            Button {
                                selectedMode = mode
                                settings.quizSprintMode = mode
                                startSprint()
                            } label: {
                                Label(mode.displayName, systemImage: mode.systemImage)
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: selectedMode.systemImage)
                            Text(selectedMode.displayName)
                        }
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.white.opacity(0.18))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }
                }
            }
            .onAppear {
                if sprintWords.isEmpty {
                    startSprint()
                }
            }
            .onDisappear {
                cleanup()
            }
        }
    }

    // MARK: - Question View (Listen & Pick, Type Franco, Arcade, Mix All)
    private func questionView(_ q: SprintQuestion) -> some View {
        VStack(spacing: 18) {
            // Top progress + hearts
            HStack {
                HStack(spacing: 6) {
                    ForEach(0..<max(1, questions.count), id: \.self) { idx in
                        Capsule()
                            .fill(idx < currentIndex ? Color(red: 0.45, green: 0.85, blue: 0.55) : (idx == currentIndex ? settings.colorTheme.highlightGold : .white.opacity(0.25)))
                            .frame(width: idx == currentIndex ? 24 : 10, height: 7)
                    }
                }
                Spacer()
                if selectedMode == .arcadeHearts || selectedMode == .mixAll {
                    HStack(spacing: 3) {
                        ForEach(0..<3, id: \.self) { i in
                            Image(systemName: i < hearts ? "heart.fill" : "heart")
                                .font(.caption)
                                .foregroundStyle(i < hearts ? Color.red : .white.opacity(0.35))
                        }
                    }
                }
                HStack(spacing: 3) {
                    Image(systemName: "timer")
                    Text("\(timeRemaining)s")
                        .monospacedDigit()
                }
                .font(.caption.weight(.black))
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(timeRemaining <= 10 ? Color.red : .white.opacity(0.18))
                .foregroundStyle(.white)
                .clipShape(Capsule())

                Text("\(currentIndex + 1)/\(questions.count)")
                    .font(.caption.monospacedDigit().weight(.bold))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(.horizontal)

            // Prompt Card
            VStack(spacing: 12) {
                if q.kind == .listenAndPick {
                    Image(systemName: "headphones.circle.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(settings.colorTheme.highlightGold)

                    Text("Listen & Pick the Meaning")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))

                    HStack(spacing: 10) {
                        Button {
                            Haptics.tap()
                            playAudio(for: q.word, slow: false)
                        } label: {
                            Label("Play Again", systemImage: "speaker.wave.2.fill")
                                .font(.subheadline.weight(.bold))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(.white.opacity(0.2))
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            Haptics.tap()
                            playAudio(for: q.word, slow: true)
                        } label: {
                            Label("Slow", systemImage: "tortoise.fill")
                                .font(.subheadline.weight(.bold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(.white.opacity(0.14))
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    if selectedChoice != nil {
                        Text("\(q.word.franco) • \(q.word.arabicScript)")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(settings.colorTheme.highlightGold)
                            .padding(.top, 4)
                    }
                } else if q.kind == .typeFranco {
                    Text("HOW DO YOU SAY THIS?")
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(.white.opacity(0.7))

                    Text(q.word.meaning)
                        .font(.system(size: settings.scaled(26), weight: .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)

                    if typeResultCorrect != nil {
                        VStack(spacing: 4) {
                            Text(q.word.franco)
                                .font(.title3.weight(.bold))
                                .foregroundStyle(settings.colorTheme.highlightGold)
                            if !q.word.pronunciation.isEmpty {
                                Text(q.word.pronunciation)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.85))
                            }
                        }
                    }
                } else if q.kind == .multipleChoiceENtoAR {
                    Text("PICK THE EGYPTIAN ARABIC")
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(.white.opacity(0.7))

                    Text(q.word.meaning)
                        .font(.system(size: settings.scaled(26), weight: .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                } else {
                    if !q.word.arabicScript.isEmpty {
                        Text(q.word.arabicScript)
                            .font(.system(size: settings.scaled(36), weight: .bold))
                            .foregroundStyle(.white)
                            .environment(\.layoutDirection, .rightToLeft)
                    }
                    Text(q.word.franco)
                        .font(.system(size: settings.scaled(24), weight: .bold))
                        .foregroundStyle(settings.colorTheme.highlightGold)

                    if !q.word.pronunciation.isEmpty {
                        Text(q.word.pronunciation)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(.black.opacity(0.22))
                            .clipShape(Capsule())
                    }

                    Button {
                        Haptics.tap()
                        playAudio(for: q.word, slow: false)
                    } label: {
                        Label("Hear It", systemImage: "speaker.wave.2.fill")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.white.opacity(0.16))
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(22)
            .frame(maxWidth: .infinity)
            .background(.white.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal)

            // Answer input (Type-In vs Multiple Choice)
            if q.kind == .typeFranco {
                VStack(spacing: 12) {
                    TextField("Type Franco-Arabic (e.g. 7abibti)", text: $typedAnswer)
                        .font(.title3.weight(.semibold))
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .padding(16)
                        .background(.white)
                        .foregroundStyle(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .disabled(typeResultCorrect != nil)
                        .onSubmit {
                            submitTypedAnswer(for: q)
                        }

                    Button {
                        submitTypedAnswer(for: q)
                    } label: {
                        Text(typeResultCorrect == nil ? "Check Answer" : (typeResultCorrect == true ? "Correct! ✓" : "Answer: \(q.word.franco)"))
                            .font(.headline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(
                                typeResultCorrect == nil
                                    ? settings.colorTheme.accentColor
                                    : (typeResultCorrect == true ? Color(red: 0.24, green: 0.68, blue: 0.40) : Color(red: 0.82, green: 0.24, blue: 0.24))
                            )
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .disabled(typedAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || typeResultCorrect != nil)
                }
                .padding(.horizontal)
            } else {
                VStack(spacing: 10) {
                    ForEach(q.choices, id: \.self) { choice in
                        let isPicked = selectedChoice == choice
                        let isRight = choice == q.correctAnswer
                        let bg: Color = {
                            guard selectedChoice != nil else { return .white.opacity(0.14) }
                            if isRight { return Color(red: 0.24, green: 0.68, blue: 0.40) }
                            if isPicked { return Color(red: 0.82, green: 0.24, blue: 0.24) }
                            return .white.opacity(0.08)
                        }()

                        Button {
                            handleChoiceTap(choice, for: q)
                        } label: {
                            HStack {
                                Text(choice)
                                    .font(.system(size: settings.scaled(16), weight: .semibold))
                                    .foregroundStyle(.white)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                if selectedChoice != nil && isRight {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.white)
                                } else if isPicked && !isRight {
                                    Image(systemName: "xmark.circle.fill").foregroundStyle(.white)
                                }
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 14)
                            .frame(maxWidth: .infinity)
                            .background(bg)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .disabled(selectedChoice != nil)
                    }
                }
                .padding(.horizontal)
            }

            Spacer(minLength: 4)
        }
        .onChange(of: currentIndex) { _, _ in
            if let q = currentQuestion, q.kind == .listenAndPick {
                playAudio(for: q.word, slow: false)
            }
        }
    }

    // MARK: - 5-Word Speed Match View
    private var speedMatchView: some View {
        VStack(spacing: 16) {
            HStack {
                Label("Tap Matching Pairs", systemImage: "bolt.fill")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "timer")
                    Text("\(timeRemaining)s")
                        .monospacedDigit()
                }
                .font(.subheadline.weight(.black))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(timeRemaining <= 10 ? Color.red : .white.opacity(0.18))
                .foregroundStyle(.white)
                .clipShape(Capsule())
            }
            .padding(.horizontal)

            HStack(spacing: 10) {
                // Left column: Arabic / Franco
                VStack(spacing: 10) {
                    ForEach(leftOrder) { item in
                        let isMatched = matchedIDs.contains(item.id)
                        let isSelected = selectedLeftID == item.id
                        Button {
                            Haptics.tap()
                            selectedLeftID = item.id
                        } label: {
                            VStack(spacing: 2) {
                                Text(item.franco)
                                    .font(.subheadline.weight(.bold))
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.75)
                                if !item.arabicScript.isEmpty {
                                    Text(item.arabicScript)
                                        .font(.caption)
                                        .opacity(0.85)
                                        .lineLimit(1)
                                }
                            }
                            .frame(maxWidth: .infinity, minHeight: 62)
                            .padding(.horizontal, 8)
                            .background(isMatched ? Color(red: 0.24, green: 0.68, blue: 0.40).opacity(0.45) : (isSelected ? settings.colorTheme.highlightGold : .white.opacity(0.15)))
                            .foregroundStyle(isSelected ? .black : .white)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .opacity(isMatched ? 0.4 : 1)
                        }
                        .buttonStyle(.plain)
                        .disabled(isMatched)
                    }
                }

                // Right column: English meanings
                VStack(spacing: 10) {
                    ForEach(rightOrder) { item in
                        let isMatched = matchedIDs.contains(item.id)
                        let isWrong = wrongFlashID == item.id
                        Button {
                            handleMatchTap(rightItem: item)
                        } label: {
                            Text(item.meaning)
                                .font(.caption.weight(.bold))
                                .multilineTextAlignment(.center)
                                .lineLimit(3)
                                .minimumScaleFactor(0.75)
                                .frame(maxWidth: .infinity, minHeight: 62)
                                .padding(.horizontal, 8)
                                .background(isMatched ? Color(red: 0.24, green: 0.68, blue: 0.40).opacity(0.45) : (isWrong ? Color.red.opacity(0.75) : .white.opacity(0.15)))
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .opacity(isMatched ? 0.4 : 1)
                        }
                        .buttonStyle(.plain)
                        .disabled(isMatched || selectedLeftID == nil)
                    }
                }
            }
            .padding(.horizontal)

            Spacer(minLength: 4)
        }
    }

    // MARK: - Summary View
    private var sprintSummaryView: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: (failedArcade || timedOut) ? "clock.badge.exclamationmark.fill" : "trophy.fill")
                    .font(.system(size: 56))
                    .foregroundStyle((failedArcade || timedOut) ? .orange : settings.colorTheme.highlightGold)
                    .padding(.top, 16)

                Text(timedOut ? "Time's Up!" : (failedArcade ? "Out of Hearts!" : "5-Word Sprint Complete!"))
                    .font(.title.weight(.bold))
                    .foregroundStyle(.white)

                HStack(spacing: 14) {
                    VStack(spacing: 2) {
                        Text("+\(xpGained) XP")
                            .font(.headline.weight(.black))
                            .foregroundStyle(Color(red: 0.45, green: 0.88, blue: 0.56))
                        Text("Earned")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.75))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    if xpLost > 0 {
                        VStack(spacing: 2) {
                            Text("-\(xpLost) XP")
                                .font(.headline.weight(.black))
                                .foregroundStyle(Color(red: 1.0, green: 0.48, blue: 0.45))
                            Text("Penalties")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.75))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(.white.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
                .padding(.horizontal, 24)

                Text("You got \(correctCount) of \(sprintWords.count) words right.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.88))

                if !missedWords.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Added to Study Again (Prioritized Next)", systemImage: "exclamationmark.circle.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(settings.colorTheme.highlightGold)

                        ForEach(missedWords) { item in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.franco)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(.white)
                                    Text(item.meaning)
                                        .font(.caption)
                                        .foregroundStyle(.white.opacity(0.8))
                                }
                                Spacer()
                                Text(item.arabicScript)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .environment(\.layoutDirection, .rightToLeft)
                            }
                            .padding(10)
                            .background(.white.opacity(0.10))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding(14)
                    .background(.black.opacity(0.22))
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .padding(.horizontal, 20)
                }

                VStack(spacing: 10) {
                    Button {
                        Haptics.tap()
                        startSprint()
                    } label: {
                        Label("Play Another 5-Word Sprint", systemImage: "bolt.fill")
                            .font(.headline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(.white)
                            .foregroundStyle(settings.colorTheme.secondaryAccent)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    Button {
                        dismiss()
                    } label: {
                        Text("Done")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(.vertical, 8)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 4)
            }
        }
    }

    // MARK: - Sprint Logic

    private func startSprint() {
        cleanup()
        finished = false
        failedArcade = false
        timedOut = false
        currentIndex = 0
        selectedChoice = nil
        typedAnswer = ""
        typeResultCorrect = nil
        hearts = 3
        correctCount = 0
        xpGained = 0
        xpLost = 0
        missedWords = []
        matchedIDs = []
        selectedLeftID = nil
        wrongFlashID = nil
        timeRemaining = selectedMode == .speedMatch ? min(45, settings.quizTimerSeconds) : settings.quizTimerSeconds

        // Prioritize Study Again words first, then Learning words, then all words
        let studyAgain = allWords.filter(\.needsExtraStudy)
        let learning = allWords.filter { !$0.isMastered }
        let pool = learning.count >= 5 ? learning : allWords
        guard !pool.isEmpty else {
            finished = true
            return
        }

        var picked: [VocabWord] = []
        if let seedWordID, let seed = allWords.first(where: { $0.id == seedWordID }) {
            picked.append(seed)
        }
        // Pull Study Again priority words right to the front!
        for urgent in studyAgain.shuffled() where picked.count < min(5, pool.count) {
            if !picked.contains(where: { $0.id == urgent.id }) {
                picked.append(urgent)
            }
        }

        var remaining = pool.filter { w in !picked.contains(where: { $0.id == w.id }) }
        while picked.count < min(5, pool.count), !remaining.isEmpty {
            if let next = VocabWord.pickWeightedWord(from: remaining) {
                picked.append(next)
                remaining.removeAll { $0.id == next.id }
            } else {
                break
            }
        }

        let items = picked.map {
            SprintWordItem(
                id: $0.id,
                franco: $0.franco,
                pronunciation: $0.pronunciation,
                arabicScript: $0.arabicScript,
                meaning: $0.meaning,
                audioFileName: $0.audioFileName,
                hasAudio: $0.hasAudio
            )
        }
        sprintWords = items

        if selectedMode == .speedMatch {
            leftOrder = items.shuffled()
            rightOrder = items.shuffled()
            startSprintTimer()
            return
        }

        let allItems = allWords.map {
            SprintWordItem(
                id: $0.id,
                franco: $0.franco,
                pronunciation: $0.pronunciation,
                arabicScript: $0.arabicScript,
                meaning: $0.meaning,
                audioFileName: $0.audioFileName,
                hasAudio: $0.hasAudio
            )
        }

        let mixKinds: [SprintQuestionKind] = [.multipleChoiceENtoAR, .multipleChoiceARtoEN, .listenAndPick, .typeFranco, .multipleChoiceENtoAR]
        let arcadeKinds: [SprintQuestionKind] = [.multipleChoiceARtoEN, .multipleChoiceENtoAR, .listenAndPick]
        questions = items.enumerated().map { idx, item in
            let kind: SprintQuestionKind = {
                switch selectedMode {
                case .englishToArabic: return .multipleChoiceENtoAR
                case .listenAndPick: return .listenAndPick
                case .typeFranco: return .typeFranco
                case .arcadeHearts: return arcadeKinds[idx % arcadeKinds.count]
                case .mixAll: return mixKinds[idx % mixKinds.count]
                case .speedMatch: return .multipleChoiceARtoEN
                }
            }()

            let distractors = allItems.filter { $0.id != item.id }.shuffled().prefix(3)
            if kind == .multipleChoiceENtoAR {
                var opts = distractors.map(\.franco).filter { $0 != item.franco }
                opts.append(item.franco)
                return SprintQuestion(word: item, kind: kind, choices: Array(Set(opts)).shuffled(), correctAnswer: item.franco)
            } else {
                var opts = distractors.map(\.meaning).filter { $0 != item.meaning }
                opts.append(item.meaning)
                return SprintQuestion(word: item, kind: kind, choices: Array(Set(opts)).shuffled(), correctAnswer: item.meaning)
            }
        }

        if let first = questions.first, first.kind == .listenAndPick {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                playAudio(for: first.word, slow: false)
            }
        }
        startSprintTimer()
    }

    private func playAudio(for item: SprintWordItem, slow: Bool) {
        if !slow, let fileName = item.audioFileName, item.hasAudio {
            audioManager.play(fileName: fileName)
        } else {
            audioManager.speakArabic(
                arabicScript: item.arabicScript,
                franco: item.franco,
                key: "sprint-\(item.id.uuidString)-\(slow ? "s" : "n")",
                slow: slow
            )
        }
    }

    private func handleChoiceTap(_ choice: String, for q: SprintQuestion) {
        selectedChoice = choice
        let isCorrect = (choice == q.correctAnswer)
        processResult(isCorrect: isCorrect)
    }

    private func submitTypedAnswer(for q: SprintQuestion) {
        let userNorm = normalizeFrancoForCheck(typedAnswer)
        let targetNorm = normalizeFrancoForCheck(q.word.franco)
        let isCorrect = !userNorm.isEmpty && (userNorm == targetNorm || targetNorm.contains(userNorm) && userNorm.count >= max(3, targetNorm.count - 2))
        typeResultCorrect = isCorrect
        processResult(isCorrect: isCorrect)
    }

    private func normalizeFrancoForCheck(_ text: String) -> String {
        text.lowercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "7", with: "h")
            .replacingOccurrences(of: "3", with: "a")
            .replacingOccurrences(of: "2", with: "")
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "5", with: "kh")
            .replacingOccurrences(of: "ee", with: "i")
            .replacingOccurrences(of: "oo", with: "u")
            .replacingOccurrences(of: "ou", with: "u")
            .replacingOccurrences(of: "y", with: "i")
            .replacingOccurrences(of: " ", with: "")
    }

    private func processResult(isCorrect: Bool) {
        let currentWordItem = currentQuestion?.word
        let direction: StudyDirection = {
            switch currentQuestion?.kind {
            case .multipleChoiceENtoAR, .typeFranco: return .enToAr
            default: return .arToEn
            }
        }()

        if isCorrect {
            Haptics.success()
            correctCount += 1
            xpGained += 12
            settings.recordPracticeActivity(xp: 12, countsTowardGoal: true)
            if let item = currentWordItem, let dbWord = allWords.first(where: { $0.id == item.id }) {
                _ = dbWord.markCorrectInQuiz(direction: direction)
                try? modelContext.save()
            }
        } else {
            Haptics.learning()
            xpLost += 10
            settings.deductXP(10)
            if let item = currentWordItem {
                flagMissedWord(item)
            }
            if selectedMode == .arcadeHearts || selectedMode == .mixAll {
                hearts = max(0, hearts - 1)
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + (isCorrect ? 0.6 : 1.15)) {
            selectedChoice = nil
            typedAnswer = ""
            typeResultCorrect = nil

            if finished { return }

            if (selectedMode == .arcadeHearts || selectedMode == .mixAll) && hearts == 0 {
                sprintTimer?.invalidate()
                failedArcade = true
                withAnimation(.spring) { finished = true }
                return
            }

            if currentIndex + 1 < questions.count {
                withAnimation(.snappy) { currentIndex += 1 }
            } else {
                sprintTimer?.invalidate()
                let bonus = (selectedMode == .arcadeHearts && !failedArcade) ? 40 : 20
                xpGained += bonus
                settings.recordQuizCompleted(xp: bonus)
                withAnimation(.spring) { finished = true }
            }
        }
    }

    private func flagMissedWord(_ item: SprintWordItem) {
        if !missedWords.contains(where: { $0.id == item.id }) {
            missedWords.append(item)
        }
        if let dbWord = allWords.first(where: { $0.id == item.id }) {
            dbWord.markMissedInQuiz()
            try? modelContext.save()
        }
    }

    private func startSprintTimer() {
        sprintTimer?.invalidate()
        sprintTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            Task { @MainActor in
                guard !finished else {
                    sprintTimer?.invalidate()
                    return
                }
                if timeRemaining > 0 {
                    timeRemaining -= 1
                    if timeRemaining == 10 {
                        Haptics.learning()
                    }
                } else {
                    sprintTimer?.invalidate()
                    handleTimeout()
                }
            }
        }
    }

    private func handleTimeout() {
        timedOut = true
        xpLost += 15
        settings.deductXP(15)
        Haptics.learning()

        // Flag all remaining unanswered words to Study Again
        if selectedMode == .speedMatch {
            for item in sprintWords where !matchedIDs.contains(item.id) {
                flagMissedWord(item)
            }
        } else {
            for idx in currentIndex..<questions.count {
                flagMissedWord(questions[idx].word)
            }
        }
        withAnimation(.spring) { finished = true }
    }

    private func handleMatchTap(rightItem: SprintWordItem) {
        guard let leftID = selectedLeftID else { return }
        if leftID == rightItem.id {
            Haptics.success()
            matchedIDs.insert(rightItem.id)
            selectedLeftID = nil
            correctCount += 1
            xpGained += 12
            settings.recordPracticeActivity(xp: 12, countsTowardGoal: true)
            if let dbWord = allWords.first(where: { $0.id == rightItem.id }) {
                _ = dbWord.markCorrectInQuiz(direction: dbWord.recommendedDirection)
                try? modelContext.save()
            }

            if matchedIDs.count == sprintWords.count {
                sprintTimer?.invalidate()
                xpGained += 25
                settings.recordQuizCompleted(xp: 25)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    withAnimation(.spring) { finished = true }
                }
            }
        } else {
            Haptics.learning()
            xpLost += 5
            settings.deductXP(5)
            if let leftItem = leftOrder.first(where: { $0.id == leftID }) {
                flagMissedWord(leftItem)
            }
            wrongFlashID = rightItem.id
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                wrongFlashID = nil
            }
        }
    }

    private func cleanup() {
        sprintTimer?.invalidate()
        sprintTimer = nil
        audioManager.stopAllAudio()
    }
}
