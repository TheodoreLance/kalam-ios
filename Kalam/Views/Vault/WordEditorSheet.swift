import SwiftData
import SwiftUI
import WidgetKit

struct WordEditorSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AudioManager.self) private var audioManager
    @Environment(AppSettings.self) private var settings

    let wordToEdit: VocabWord?
    var autoStartRecording: Bool = false

    @State private var draftID: UUID
    @State private var franco: String
    @State private var pronunciation: String
    @State private var arabicScript: String
    @State private var vocalizedArabicScript: String
    @State private var meaning: String
    @State private var notes: String
    @State private var selectedCategory: String
    @State private var customCategory: String = ""
    @State private var useCustomCategory = false
    @State private var gender: WordGender
    @State private var counterpartFranco: String
    @State private var counterpartPronunciation: String
    @State private var counterpartArabicScript: String
    @State private var audioFileName: String?

    @State private var autoCompleteStatus: String?
    @State private var spellCheckStatus: SpellCheckStatus?
    @State private var spellCheckCandidates: [SpellCheckCandidate] = []
    @State private var isCheckingOnline = false
    @State private var showAllDetails: Bool
    @State private var showingCheatSheet = false

    init(wordToEdit: VocabWord?, autoStartRecording: Bool = false) {
        self.wordToEdit = wordToEdit
        self.autoStartRecording = autoStartRecording
        _draftID = State(initialValue: wordToEdit?.id ?? UUID())
        _franco = State(initialValue: wordToEdit?.franco ?? "")
        _pronunciation = State(initialValue: wordToEdit?.pronunciation ?? "")
        _arabicScript = State(initialValue: wordToEdit?.arabicScript ?? "")
        _vocalizedArabicScript = State(initialValue: wordToEdit?.vocalizedArabicScript ?? "")
        _meaning = State(initialValue: wordToEdit?.meaning ?? "")
        _notes = State(initialValue: wordToEdit?.notes ?? "")
        _gender = State(initialValue: wordToEdit?.gender ?? .neutral)
        _counterpartFranco = State(initialValue: wordToEdit?.counterpartFranco ?? "")
        _counterpartPronunciation = State(initialValue: wordToEdit?.counterpartPronunciation ?? "")
        _counterpartArabicScript = State(initialValue: wordToEdit?.counterpartArabicScript ?? "")
        _audioFileName = State(initialValue: wordToEdit?.audioFileName)
        _showAllDetails = State(initialValue: wordToEdit != nil)

        let initialCat = wordToEdit?.category ?? WordCategory.greetings.rawValue
        if WordCategory(rawValue: initialCat) != nil {
            _selectedCategory = State(initialValue: initialCat)
            _useCustomCategory = State(initialValue: false)
        } else {
            _selectedCategory = State(initialValue: WordCategory.greetings.rawValue)
            _customCategory = State(initialValue: initialCat)
            _useCustomCategory = State(initialValue: true)
        }
    }

    private var canSave: Bool {
        !franco.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !meaning.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var canAutoComplete: Bool {
        !franco.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !meaning.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var hasRecordedAudio: Bool {
        guard let audioFileName else { return false }
        return FileManager.default.fileExists(atPath: AppGroup.audioFileURL(for: audioFileName).path)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    quickInputCard
                    autoCompleteButton
                    if !spellCheckCandidates.isEmpty {
                        spellCheckPickerCard
                    }
                    livePreviewCard
                    voiceRecorderCard
                    detailsDisclosureSection
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(wordToEdit == nil ? "Quick Add Word" : "Edit Word")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if audioManager.isRecording {
                            audioManager.stopRecording()
                        }
                        if wordToEdit == nil, let audioFileName {
                            audioManager.deleteRecording(fileName: audioFileName)
                        }
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingCheatSheet = true
                    } label: {
                        Text("2·3·7")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(settings.colorTheme.accentColor.opacity(0.15))
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel("Franco Cheat Sheet")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveWord()
                    }
                    .fontWeight(.bold)
                    .disabled(!canSave)
                }
            }
            .sheet(isPresented: $showingCheatSheet) {
                FrancoCheatSheetView()
            }
            .task {
                if autoStartRecording && !audioManager.isRecording {
                    audioFileName = await audioManager.startRecording(for: draftID, replacing: audioFileName)
                }
            }
            .onDisappear {
                if audioManager.isRecording {
                    audioManager.stopRecording()
                }
            }
        }
    }

    // MARK: - Big-Text Quick Input
    private var quickInputCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Label("How does it sound?", systemImage: "mouth.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.secondary)

                TextField("e.g. 7abibti, we7eshtini, shwaya", text: $franco)
                    .font(.system(size: settings.scaled(22), weight: .bold))
                    .autocorrectionDisabled()
                    .padding(14)
                    .background(Color(.tertiarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 6) {
                Label("What does it mean?", systemImage: "text.bubble.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.secondary)

                TextField("e.g. My love, I miss you, a little bit", text: $meaning)
                    .font(.system(size: settings.scaled(20), weight: .semibold))
                    .padding(14)
                    .background(Color(.tertiarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            // Quick Gender Selector right up front
            VStack(alignment: .leading, spacing: 6) {
                Text("Who is it for?")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)

                Picker("Gender", selection: $gender) {
                    ForEach(WordGender.allCases) { option in
                        Text(option.shortLabel).tag(option)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Auto-Complete Action
    private var autoCompleteButton: some View {
        VStack(spacing: 8) {
            Button {
                runAutoComplete()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "wand.and.stars")
                        .font(.title3.weight(.bold))
                    Text("Auto-Complete Flashcard")
                        .font(.system(size: settings.scaled(17), weight: .bold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(settings.colorTheme.accentColor)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .disabled(!canAutoComplete)
            .opacity(canAutoComplete ? 1 : 0.45)

            if isCheckingOnline {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Checking live online Egyptian Arabic dictionary...")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            if let autoCompleteStatus {
                HStack(spacing: 6) {
                    Image(systemName: statusIconName)
                        .foregroundStyle(statusColor)
                    Text(autoCompleteStatus)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(statusColor)
                        .multilineTextAlignment(.leading)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(statusColor.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    private var statusIconName: String {
        switch spellCheckStatus {
        case .exactVerified, .spellCorrected:
            return "checkmark.seal.fill"
        case .unsureChooseOption:
            return "questionmark.circle.fill"
        case .customUnverified:
            return "exclamationmark.triangle.fill"
        case .none:
            return "sparkles"
        }
    }

    private var statusColor: Color {
        switch spellCheckStatus {
        case .exactVerified, .spellCorrected:
            return AppTheme.oliveSage
        case .unsureChooseOption:
            return .orange
        case .customUnverified:
            return .orange
        case .none:
            return .secondary
        }
    }

    // MARK: - "Did You Mean?" Egyptian Arabic Dictionary Picker
    private var spellCheckPickerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Did you mean one of these?", systemImage: "text.magnifyingglass")
                    .font(.subheadline.weight(.bold))
                Spacer()
                Button("Keep Mine") {
                    Haptics.tap()
                    withAnimation(.snappy) {
                        spellCheckCandidates = []
                    }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            }

            ForEach(spellCheckCandidates) { candidate in
                let item = candidate.result
                HStack(spacing: 10) {
                    Button {
                        applyDictionaryResult(item, correctedFrom: franco)
                    } label: {
                        HStack(alignment: .center, spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(item.franco)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(.primary)
                                    Text(item.arabicScript)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(settings.colorTheme.accentColor)
                                        .environment(\.layoutDirection, .rightToLeft)
                                }
                                Text("\(item.meaning) • \(item.pronunciation)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                                Text(candidate.matchReason)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(AppTheme.oliveSage)
                            }
                            Spacer(minLength: 4)
                            Image(systemName: "arrow.up.left.circle.fill")
                                .font(.title3)
                                .foregroundStyle(settings.colorTheme.accentColor)
                        }
                    }
                    .buttonStyle(.plain)

                    Button {
                        Haptics.tap()
                        audioManager.speakArabic(
                            arabicScript: item.arabicScript,
                            franco: item.franco,
                            key: "candidate-\(candidate.id)"
                        )
                    } label: {
                        Image(systemName: "speaker.wave.2.circle.fill")
                            .font(.title3)
                            .foregroundStyle(settings.colorTheme.secondaryAccent)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Hear \(item.franco)")
                }
                .padding(12)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.35), lineWidth: 1.2)
        )
    }

    // MARK: - Live Big-Text Flashcard Preview
    @ViewBuilder
    private var livePreviewCard: some View {
        if canAutoComplete {
            VStack(spacing: 10) {
                HStack {
                    Label(WordCategory.shortLabel(for: resolvedCategory), systemImage: WordCategory.icon(for: resolvedCategory))
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(.white.opacity(0.16))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())

                    Spacer()

                    if gender != .neutral {
                        GenderBadgeView(gender: gender, onDarkCard: true)
                    }
                }

                if !arabicScript.isEmpty {
                    Text(arabicScript)
                        .font(.system(size: settings.scaled(32), weight: .bold))
                        .foregroundStyle(.white)
                        .environment(\.layoutDirection, .rightToLeft)
                }

                if !franco.isEmpty {
                    Text(franco)
                        .font(.system(size: settings.scaled(22), weight: .bold))
                        .foregroundStyle(.white)
                }

                if !pronunciation.isEmpty {
                    Text(pronunciation)
                        .font(.system(size: settings.scaled(15), weight: .semibold))
                        .foregroundStyle(settings.colorTheme.highlightGold)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(.black.opacity(0.22))
                        .clipShape(Capsule())
                }

                if !meaning.isEmpty {
                    Text(meaning)
                        .font(.system(size: settings.scaled(18), weight: .semibold))
                        .foregroundStyle(.white.opacity(0.92))
                        .multilineTextAlignment(.center)
                }

                if !counterpartFranco.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    HStack(spacing: 6) {
                        Text(gender == .feminine ? "♂ Guy:" : "♀ Girl:")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(settings.colorTheme.highlightGold)
                        Text(counterpartFranco)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                        if !counterpartPronunciation.isEmpty {
                            Text("(\(counterpartPronunciation))")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.8))
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(.white.opacity(0.14))
                    .clipShape(Capsule())
                }

                if !franco.isEmpty || !arabicScript.isEmpty {
                    let previewTTSKey = "editor-preview-\(draftID.uuidString)"
                    let speakingPreview = audioManager.isSpeakingTTS && audioManager.activeTTSKey == previewTTSKey
                    Button {
                        Haptics.tap()
                        audioManager.speakArabic(
                            arabicScript: arabicScript,
                            franco: franco,
                            key: previewTTSKey
                        )
                    } label: {
                        Label(
                            speakingPreview ? "Stop Preview" : "Hear Robot Pronunciation",
                            systemImage: speakingPreview ? "stop.circle.fill" : "speaker.wave.2.fill"
                        )
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(.white.opacity(0.18))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 2)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity)
            .background(settings.colorTheme.cardGradient)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    // MARK: - Quick Voice Recorder
    private var voiceRecorderCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Voice Clip", systemImage: "mic.fill")
                    .font(.headline)
                Spacer()
                if audioManager.isRecording {
                    Text(String(format: "● %.1fs", audioManager.recordingDuration))
                        .font(.subheadline.monospacedDigit().weight(.bold))
                        .foregroundStyle(.red)
                } else if hasRecordedAudio {
                    Text("Saved ✓")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.oliveSage)
                }
            }

            HStack(spacing: 12) {
                Button {
                    Haptics.tap()
                    Task {
                        if audioManager.isRecording {
                            audioFileName = audioManager.stopRecording()
                        } else {
                            audioFileName = await audioManager.startRecording(
                                for: draftID,
                                replacing: audioFileName
                            )
                        }
                    }
                } label: {
                    Label(
                        audioManager.isRecording ? "Stop Recording" : (hasRecordedAudio ? "Re-record" : "Tap to Record Her Voice"),
                        systemImage: audioManager.isRecording ? "stop.fill" : "mic.fill"
                    )
                    .font(.subheadline.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                }
                .buttonStyle(.borderedProminent)
                .tint(audioManager.isRecording ? .red : settings.colorTheme.accentColor)

                if let fileName = audioFileName, hasRecordedAudio, !audioManager.isRecording {
                    Button {
                        audioManager.play(fileName: fileName)
                    } label: {
                        Image(systemName: audioManager.isPlaying ? "stop.fill" : "play.fill")
                            .font(.headline)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 13)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(settings.colorTheme.secondaryAccent)
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Optional Full Details
    private var detailsDisclosureSection: some View {
        DisclosureGroup("Arabic Script, Pronunciation & Category", isExpanded: $showAllDetails) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Pronunciation Guide")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    TextField("e.g. Ha-bib-tee", text: $pronunciation)
                        .font(.system(size: settings.scaled(17)))
                        .autocorrectionDisabled()
                        .padding(12)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Arabic Script")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    TextField("e.g. حبيبتي", text: $arabicScript)
                        .font(.system(size: settings.scaled(22), weight: .semibold))
                        .environment(\.layoutDirection, .rightToLeft)
                        .padding(12)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Toggle("Use Custom Tag", isOn: $useCustomCategory)
                    .font(.subheadline)

                if useCustomCategory {
                    TextField("Tag name (e.g. Slang, Family)", text: $customCategory)
                        .padding(12)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(WordCategory.allCases) { category in
                            Label(category.rawValue, systemImage: category.systemImage)
                                .tag(category.rawValue)
                        }
                    }
                    .pickerStyle(.menu)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(gender == .feminine ? "♂ Guy Version (Same Flashcard)" : "♀ Girl Version (Same Flashcard)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    TextField("Auto-filled opposite gender form (optional)", text: $counterpartFranco)
                        .font(.system(size: settings.scaled(16)))
                        .autocorrectionDisabled()
                        .padding(12)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Notes & Context")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    TextField("Context, pronunciation tips...", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                        .padding(12)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding(.top, 10)
        }
        .font(.subheadline.weight(.semibold))
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var resolvedCategory: String {
        if useCustomCategory {
            let cleaned = customCategory.trimmingCharacters(in: .whitespacesAndNewlines)
            return cleaned.isEmpty ? WordCategory.greetings.rawValue : cleaned
        }
        return selectedCategory
    }

    private func runAutoComplete() {
        let originalInput = franco.trimmingCharacters(in: .whitespacesAndNewlines)

        // If Gemini AI is enabled and a free API key is configured, query Gemini Flash first!
        if settings.geminiEnabled && KeychainHelper.hasGeminiAPIKey {
            isCheckingOnline = true
            autoCompleteStatus = "Checking with Gemini AI Egyptian Arabic spell-checker..."
            let soundSnapshot = franco
            let meaningSnapshot = meaning
            Task {
                if let gemini = await GeminiDictionaryService.checkEgyptianArabic(soundInput: soundSnapshot, meaningInput: meaningSnapshot) {
                    await MainActor.run {
                        isCheckingOnline = false
                        withAnimation(.snappy) {
                            spellCheckStatus = gemini.outcome.status
                            vocalizedArabicScript = gemini.vocalizedArabic
                            switch gemini.outcome.status {
                            case .exactVerified:
                                Haptics.success()
                                applyFields(from: gemini.outcome.primary, preserveUserMeaning: true)
                                spellCheckCandidates = gemini.outcome.candidates
                                autoCompleteStatus = gemini.summary ?? "✨ Gemini Egyptian Arabic Verified!"
                            case .spellCorrected(let from, let to):
                                Haptics.success()
                                applyFields(from: gemini.outcome.primary, preserveUserMeaning: true)
                                spellCheckCandidates = gemini.outcome.candidates
                                autoCompleteStatus = gemini.summary ?? "✨ Gemini spell-checked: \"\(from)\" → \"\(to)\" (\(gemini.outcome.primary.arabicScript))."
                            case .unsureChooseOption:
                                Haptics.tap()
                                spellCheckCandidates = gemini.outcome.candidates
                                autoCompleteStatus = gemini.summary ?? "✨ Gemini found a few Egyptian Arabic possibilities — pick the right one below:"
                            case .customUnverified:
                                applyFields(from: gemini.outcome.primary, preserveUserMeaning: true)
                                spellCheckCandidates = gemini.outcome.candidates
                                autoCompleteStatus = "Custom phrase generated."
                            }
                        }
                    }
                    return
                }
                // Graceful fallback to offline + online dictionary if Gemini fails/offline
                await MainActor.run {
                    isCheckingOnline = false
                    runOfflineAndOnlineAutoComplete(originalInput: originalInput)
                }
            }
            return
        }

        runOfflineAndOnlineAutoComplete(originalInput: originalInput)
    }

    private func runOfflineAndOnlineAutoComplete(originalInput: String) {
        let outcome = WordAutoCompleter.checkAndSuggest(soundInput: franco, meaningInput: meaning)

        withAnimation(.snappy) {
            spellCheckStatus = outcome.status

            switch outcome.status {
            case .exactVerified:
                Haptics.success()
                applyFields(from: outcome.primary, preserveUserMeaning: true)
                spellCheckCandidates = []
                autoCompleteStatus = "Dictionary Verified! Authentic Egyptian Arabic spelling & pronunciation loaded."

            case .spellCorrected(let from, let to):
                Haptics.success()
                applyFields(from: outcome.primary, preserveUserMeaning: true)
                spellCheckCandidates = outcome.candidates.filter { $0.result.franco.lowercased() != outcome.primary.franco.lowercased() }
                autoCompleteStatus = "Spell-checked & verified: \"\(from)\" → \"\(to)\" (\(outcome.primary.arabicScript))."

            case .unsureChooseOption:
                Haptics.tap()
                spellCheckCandidates = outcome.candidates
                autoCompleteStatus = "Not an exact match for \"\(originalInput.isEmpty ? meaning : originalInput)\" — pick the right Egyptian Arabic word below or keep yours."
                triggerOnlineLookup(sound: franco, meaning: meaning)

            case .customUnverified:
                Haptics.tap()
                applyFields(from: outcome.primary, preserveUserMeaning: true)
                spellCheckCandidates = outcome.candidates
                autoCompleteStatus = "Not in offline dictionary — checking online Egyptian Arabic dictionary now..."
                triggerOnlineLookup(sound: franco, meaning: meaning)
            }
        }
    }

    private func triggerOnlineLookup(sound: String, meaning: String) {
        isCheckingOnline = true
        Task {
            let onlineHits = await WordAutoCompleter.lookupOnline(soundInput: sound, meaningInput: meaning)
            await MainActor.run {
                isCheckingOnline = false
                guard !onlineHits.isEmpty else {
                    if spellCheckStatus == .customUnverified && spellCheckCandidates.isEmpty {
                        autoCompleteStatus = "Not found in offline or online Egyptian dictionaries — double-check spelling before saving."
                    }
                    return
                }
                withAnimation(.snappy) {
                    var merged = spellCheckCandidates
                    let existingIDs = Set(merged.map(\.id))
                    for hit in onlineHits where !existingIDs.contains(hit.id) {
                        merged.append(hit)
                    }
                    spellCheckCandidates = Array(merged.prefix(6))
                    spellCheckStatus = .unsureChooseOption
                    autoCompleteStatus = "Found online Egyptian Arabic matches! Tap the right one below to auto-fill."
                }
            }
        }
    }

    private func applyDictionaryResult(_ suggestion: AutoCompleteResult, correctedFrom: String) {
        Haptics.success()
        withAnimation(.snappy) {
            applyFields(from: suggestion, preserveUserMeaning: false)
            spellCheckStatus = .exactVerified
            spellCheckCandidates = []
            autoCompleteStatus = "Selected verified Egyptian Arabic: \(suggestion.franco) (\(suggestion.arabicScript))."
        }
    }

    private func applyFields(from suggestion: AutoCompleteResult, preserveUserMeaning: Bool) {
        if !suggestion.franco.isEmpty { franco = suggestion.franco }
        if !suggestion.pronunciation.isEmpty { pronunciation = suggestion.pronunciation }
        if !suggestion.arabicScript.isEmpty { arabicScript = suggestion.arabicScript }
        if (!preserveUserMeaning || meaning.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) && !suggestion.meaning.isEmpty {
            meaning = suggestion.meaning
        }
        if WordCategory(rawValue: suggestion.category) != nil {
            useCustomCategory = false
            selectedCategory = suggestion.category
        }
        if suggestion.gender != .neutral {
            gender = suggestion.gender
        }
        if !suggestion.counterpartFranco.isEmpty {
            counterpartFranco = suggestion.counterpartFranco
            counterpartPronunciation = suggestion.counterpartPronunciation
            counterpartArabicScript = suggestion.counterpartArabicScript
        }
        if !suggestion.notes.isEmpty {
            notes = suggestion.notes
        }
    }

    private func saveWord() {
        if audioManager.isRecording {
            audioFileName = audioManager.stopRecording()
        }

        // Auto-fill pronunciation & Arabic script gently if the user didn't tap Auto-Complete
        if pronunciation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && arabicScript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let auto = WordAutoCompleter.complete(soundInput: franco, meaningInput: meaning)
            pronunciation = auto.pronunciation
            arabicScript = auto.arabicScript
            if gender == .neutral && auto.gender != .neutral {
                gender = auto.gender
            }
            if counterpartFranco.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !auto.counterpartFranco.isEmpty {
                counterpartFranco = auto.counterpartFranco
                counterpartPronunciation = auto.counterpartPronunciation
                counterpartArabicScript = auto.counterpartArabicScript
            }
            if !useCustomCategory && wordToEdit == nil && selectedCategory == WordCategory.greetings.rawValue {
                selectedCategory = auto.category
            }
        }

        let trimmedFranco = franco.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPronunciation = pronunciation.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedArabic = arabicScript.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedMeaning = meaning.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCounterpartFranco = counterpartFranco.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCounterpartPron = counterpartPronunciation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !trimmedCounterpartFranco.isEmpty
            ? WordAutoCompleter.generatePronunciation(from: trimmedCounterpartFranco)
            : counterpartPronunciation.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCounterpartArabic = counterpartArabicScript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !trimmedCounterpartFranco.isEmpty
            ? WordAutoCompleter.arabicScriptForTTS(from: trimmedCounterpartFranco)
            : counterpartArabicScript.trimmingCharacters(in: .whitespacesAndNewlines)

        if let wordToEdit {
            wordToEdit.franco = trimmedFranco
            wordToEdit.pronunciation = trimmedPronunciation
            wordToEdit.arabicScript = trimmedArabic
            wordToEdit.meaning = trimmedMeaning
            wordToEdit.notes = trimmedNotes
            wordToEdit.category = resolvedCategory
            wordToEdit.gender = gender
            wordToEdit.counterpartFranco = trimmedCounterpartFranco
            wordToEdit.counterpartPronunciation = trimmedCounterpartPron
            wordToEdit.counterpartArabicScript = trimmedCounterpartArabic
            wordToEdit.vocalizedArabicScript = vocalizedArabicScript
            wordToEdit.audioFileName = audioFileName
        } else {
            let newWord = VocabWord(
                id: draftID,
                franco: trimmedFranco,
                pronunciation: trimmedPronunciation,
                arabicScript: trimmedArabic,
                meaning: trimmedMeaning,
                notes: trimmedNotes,
                category: resolvedCategory,
                gender: gender,
                counterpartFranco: trimmedCounterpartFranco,
                counterpartPronunciation: trimmedCounterpartPron,
                counterpartArabicScript: trimmedCounterpartArabic,
                vocalizedArabicScript: vocalizedArabicScript,
                audioFileName: audioFileName
            )
            modelContext.insert(newWord)
            settings.recordPracticeActivity(xp: 10, countsTowardGoal: false)
        }

        try? modelContext.save()
        Haptics.success()
        WidgetCenter.shared.reloadAllTimelines()
        dismiss()
    }
}
