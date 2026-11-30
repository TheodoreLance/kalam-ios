import SwiftData
import SwiftUI
import WidgetKit

struct WordDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AudioManager.self) private var audioManager
    @Environment(AppSettings.self) private var settings

    @Bindable var word: VocabWord
    @State private var showingEditSheet = false
    @State private var showingDeleteConfirm = false

    private var isRecordingThisWord: Bool {
        audioManager.isRecording && audioManager.activeFileName == "word_\(word.id.uuidString).m4a"
    }

    private var isPlayingThisWord: Bool {
        guard let fileName = word.audioFileName else { return false }
        return audioManager.isPlaying && audioManager.activeFileName == fileName
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                heroCard
                audioSection
                notesAndCategorySection
                progressSection
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(word.franco)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") {
                    showingEditSheet = true
                }
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            WordEditorSheet(wordToEdit: word)
        }
        .confirmationDialog("Delete this word?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Delete Word", role: .destructive) {
                audioManager.deleteRecording(fileName: word.audioFileName)
                modelContext.delete(word)
                try? modelContext.save()
                WidgetCenter.shared.reloadAllTimelines()
                dismiss()
            }
        }
        .onDisappear {
            if isRecordingThisWord {
                audioManager.stopRecording()
            }
        }
    }

    private var heroCard: some View {
        VStack(spacing: 14) {
            HStack {
                Label(WordCategory.shortLabel(for: word.category), systemImage: WordCategory.icon(for: word.category))
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.white.opacity(0.16))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())

                if word.gender != .neutral {
                    GenderBadgeView(gender: word.gender, onDarkCard: true)
                }

                Spacer()

                Button {
                    word.setMastered(!word.isMastered)
                    try? modelContext.save()
                    Haptics.success()
                    WidgetCenter.shared.reloadAllTimelines()
                } label: {
                    Label(
                        word.isMastered ? "Mastered" : "Learning",
                        systemImage: word.isMastered ? "checkmark.seal.fill" : "circle.dashed"
                    )
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(word.isMastered ? AppTheme.oliveSage : .white.opacity(0.16))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                }
            }

            if !word.arabicScript.isEmpty {
                Text(word.arabicScript)
                    .font(.system(size: settings.scaled(38), weight: .bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .environment(\.layoutDirection, .rightToLeft)
                    .padding(.top, 4)
            }

            Text(word.franco)
                .font(.system(size: settings.scaled(24), weight: .bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)

            if !word.pronunciation.isEmpty {
                Text(word.pronunciation)
                    .font(.system(size: settings.scaled(16), weight: .semibold))
                    .foregroundStyle(settings.colorTheme.highlightGold)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(.black.opacity(0.24))
                    .clipShape(Capsule())
            }

            Divider()
                .overlay(.white.opacity(0.2))

            Text(word.meaning)
                .font(.system(size: settings.scaled(20), weight: .semibold))
                .foregroundStyle(.white.opacity(0.95))
                .multilineTextAlignment(.center)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(settings.colorTheme.cardGradient)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 12, y: 6)
    }

    private var audioSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Pronunciation Clip", systemImage: "waveform")
                    .font(.headline)
                Spacer()
                if word.hasAudio {
                    Text("Saved")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.oliveSage)
                }
            }

            if isRecordingThisWord {
                HStack(spacing: 12) {
                    Circle()
                        .fill(.red)
                        .frame(width: 10, height: 10)
                        .scaleEffect(1.0 + CGFloat(audioManager.normalizedPower) * 0.6)
                        .animation(.easeOut(duration: 0.08), value: audioManager.normalizedPower)

                    Text(String(format: "Recording... %.1fs", audioManager.recordingDuration))
                        .font(.subheadline.monospacedDigit().weight(.medium))

                    Spacer()
                }
                .padding(12)
                .background(Color.red.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            HStack(spacing: 12) {
                Button {
                    Haptics.tap()
                    Task {
                        if isRecordingThisWord {
                            if let fileName = audioManager.stopRecording() {
                                word.audioFileName = fileName
                                try? modelContext.save()
                            }
                        } else {
                            if let fileName = await audioManager.startRecording(for: word.id, replacing: word.audioFileName) {
                                word.audioFileName = fileName
                                try? modelContext.save()
                            }
                        }
                    }
                } label: {
                    Label(
                        isRecordingThisWord ? "Stop" : (word.hasAudio ? "Re-record" : "Record"),
                        systemImage: isRecordingThisWord ? "stop.fill" : "mic.fill"
                    )
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .tint(isRecordingThisWord ? .red : settings.colorTheme.accentColor)

                if let fileName = word.audioFileName, word.hasAudio, !isRecordingThisWord {
                    Button {
                        Haptics.tap()
                        audioManager.play(fileName: fileName)
                    } label: {
                        Label(
                            isPlayingThisWord ? "Stop" : "Play",
                            systemImage: isPlayingThisWord ? "stop.fill" : "play.fill"
                        )
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(settings.colorTheme.secondaryAccent)

                    Button(role: .destructive) {
                        audioManager.deleteRecording(fileName: fileName)
                        word.audioFileName = nil
                        try? modelContext.save()
                    } label: {
                        Image(systemName: "trash")
                            .padding(.vertical, 12)
                            .padding(.horizontal, 14)
                    }
                    .buttonStyle(.bordered)
                }
            }

            if let errorMessage = audioManager.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
            } else if !word.hasAudio && !isRecordingThisWord {
                Text("Tap Record and have your girlfriend say \"\(word.franco)\" so you can replay her pronunciation anytime.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var notesAndCategorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !word.notes.isEmpty {
                Label("Notes & Context", systemImage: "note.text")
                    .font(.headline)
                Text(word.notes)
                    .font(.system(size: settings.scaled(16)))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Divider()
            }

            HStack {
                Text("Gender Form")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Picker("Gender", selection: Binding(
                    get: { word.gender },
                    set: { newVal in
                        word.gender = newVal
                        try? modelContext.save()
                        WidgetCenter.shared.reloadAllTimelines()
                    }
                )) {
                    ForEach(WordGender.allCases) { g in
                        Text(g.shortLabel).tag(g)
                    }
                }
                .pickerStyle(.menu)
            }

            Divider()

            HStack {
                Text("Category")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(word.category)
                    .font(.subheadline.weight(.medium))
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var progressSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Study Status", systemImage: "chart.line.uptrend.xyaxis")
                .font(.headline)

            HStack(spacing: 12) {
                StatPill(label: "Reviews", value: "\(word.timesReviewed)")
                StatPill(label: "Streak", value: "\(word.streak)")
                StatPill(label: "Priority", value: word.isMastered ? "Done" : "\(word.difficultyScore)/10")
            }

            Button {
                word.setMastered(!word.isMastered)
                try? modelContext.save()
                Haptics.success()
                WidgetCenter.shared.reloadAllTimelines()
            } label: {
                Label(
                    word.isMastered ? "Mastered (Tap to Unmark)" : "Mark as Mastered",
                    systemImage: word.isMastered ? "checkmark.seal.fill" : "checkmark.seal"
                )
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
            .tint(word.isMastered ? AppTheme.oliveSage : settings.colorTheme.secondaryAccent)

            Button {
                Haptics.tap()
                AppGroup.sharedDefaults.set(word.id.uuidString, forKey: AppGroup.currentWidgetWordIDKey)
                WidgetCenter.shared.reloadAllTimelines()
            } label: {
                Label("Show on Home Widget Now", systemImage: "square.on.square")
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.bordered)

            Button(role: .destructive) {
                showingDeleteConfirm = true
            } label: {
                Label("Delete Word", systemImage: "trash")
                    .font(.subheadline)
                    .frame(maxWidth: .infinity)
            }
            .padding(.top, 4)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct StatPill: View {
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color(.tertiarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
