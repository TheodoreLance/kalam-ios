import SwiftData
import SwiftUI
import WidgetKit

struct WordEditorSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AudioManager.self) private var audioManager

    let wordToEdit: VocabWord?

    @State private var draftID: UUID
    @State private var franco: String
    @State private var pronunciation: String
    @State private var arabicScript: String
    @State private var meaning: String
    @State private var notes: String
    @State private var selectedCategory: String
    @State private var customCategory: String = ""
    @State private var useCustomCategory = false
    @State private var audioFileName: String?

    init(wordToEdit: VocabWord?) {
        self.wordToEdit = wordToEdit
        _draftID = State(initialValue: wordToEdit?.id ?? UUID())
        _franco = State(initialValue: wordToEdit?.franco ?? "")
        _pronunciation = State(initialValue: wordToEdit?.pronunciation ?? "")
        _arabicScript = State(initialValue: wordToEdit?.arabicScript ?? "")
        _meaning = State(initialValue: wordToEdit?.meaning ?? "")
        _notes = State(initialValue: wordToEdit?.notes ?? "")
        _audioFileName = State(initialValue: wordToEdit?.audioFileName)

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

    private var hasRecordedAudio: Bool {
        guard let audioFileName else { return false }
        return FileManager.default.fileExists(atPath: AppGroup.audioFileURL(for: audioFileName).path)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Word") {
                    TextField("Franco / Arabizi (e.g. 7abibi)", text: $franco)
                        .autocorrectionDisabled()
                    TextField("English Meaning (e.g. My love)", text: $meaning)
                    TextField("Pronunciation (e.g. Ha-bee-bee)", text: $pronunciation)
                        .autocorrectionDisabled()
                    TextField("Arabic Script (optional, e.g. حبيبي)", text: $arabicScript)
                        .environment(\.layoutDirection, .rightToLeft)
                }

                Section("Category / Tag") {
                    Toggle("Custom Category", isOn: $useCustomCategory)

                    if useCustomCategory {
                        TextField("Tag name (e.g. Slang, Family)", text: $customCategory)
                    } else {
                        Picker("Category", selection: $selectedCategory) {
                            ForEach(WordCategory.allCases) { category in
                                Label(category.rawValue, systemImage: category.systemImage)
                                    .tag(category.rawValue)
                            }
                        }
                    }
                }

                Section("Notes") {
                    TextField("Context, gender form, pronunciation tips...", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Pronunciation Audio") {
                    HStack(spacing: 12) {
                        Button {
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
                                audioManager.isRecording ? "Stop Recording" : (hasRecordedAudio ? "Re-record" : "Record Voice"),
                                systemImage: audioManager.isRecording ? "stop.circle.fill" : "mic.circle.fill"
                            )
                            .foregroundStyle(audioManager.isRecording ? .red : AppTheme.terracotta)
                        }

                        Spacer()

                        if let fileName = audioFileName, hasRecordedAudio, !audioManager.isRecording {
                            Button {
                                audioManager.play(fileName: fileName)
                            } label: {
                                Label(
                                    audioManager.isPlaying ? "Stop" : "Play",
                                    systemImage: audioManager.isPlaying ? "stop.fill" : "play.fill"
                                )
                            }
                            .buttonStyle(.bordered)
                        }
                    }

                    if audioManager.isRecording {
                        Text(String(format: "Recording... %.1fs", audioManager.recordingDuration))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(wordToEdit == nil ? "New Word" : "Edit Word")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if audioManager.isRecording {
                            audioManager.stopRecording()
                        }
                        // Clean up unsaved recording for brand-new draft
                        if wordToEdit == nil, let audioFileName {
                            audioManager.deleteRecording(fileName: audioFileName)
                        }
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveWord()
                    }
                    .disabled(!canSave)
                }
            }
            .onDisappear {
                if audioManager.isRecording {
                    audioManager.stopRecording()
                }
            }
        }
    }

    private func saveWord() {
        if audioManager.isRecording {
            audioFileName = audioManager.stopRecording()
        }

        let resolvedCategory: String = {
            if useCustomCategory {
                let cleaned = customCategory.trimmingCharacters(in: .whitespacesAndNewlines)
                return cleaned.isEmpty ? WordCategory.greetings.rawValue : cleaned
            }
            return selectedCategory
        }()

        let trimmedFranco = franco.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPronunciation = pronunciation.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedArabic = arabicScript.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedMeaning = meaning.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        if let wordToEdit {
            wordToEdit.franco = trimmedFranco
            wordToEdit.pronunciation = trimmedPronunciation
            wordToEdit.arabicScript = trimmedArabic
            wordToEdit.meaning = trimmedMeaning
            wordToEdit.notes = trimmedNotes
            wordToEdit.category = resolvedCategory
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
                audioFileName: audioFileName
            )
            modelContext.insert(newWord)
        }

        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()
        dismiss()
    }
}
