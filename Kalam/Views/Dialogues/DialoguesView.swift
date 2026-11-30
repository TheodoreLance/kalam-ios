import SwiftData
import SwiftUI

struct DialoguesView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Query(sort: \MiniDialogue.createdAt, order: .reverse) private var dialogues: [MiniDialogue]

    @State private var showingNewDialogue = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(dialogues) { dialogue in
                        NavigationLink {
                            DialoguePracticeView(dialogue: dialogue)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: dialogue.iconName)
                                    .font(.title3)
                                    .foregroundStyle(.white)
                                    .frame(width: 44, height: 44)
                                    .background(settings.colorTheme.cardGradient)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(dialogue.title)
                                        .font(.system(size: settings.scaled(16), weight: .bold))
                                    Text(dialogue.situation)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    if let first = dialogue.lines.first {
                                        Text("\"\(first.franco)\" → ...")
                                            .font(.caption.weight(.medium))
                                            .foregroundStyle(settings.colorTheme.accentColor)
                                            .lineLimit(1)
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                modelContext.delete(dialogue)
                                try? modelContext.save()
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                } header: {
                    Text("Real-Life Call & Response")
                } footer: {
                    Text("Practice 2–3 line exchanges so replies feel natural in real conversations.")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Dialogues")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.tap()
                        showingNewDialogue = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                    .accessibilityLabel("Add Dialogue")
                }
            }
            .sheet(isPresented: $showingNewDialogue) {
                DialogueEditorSheet()
            }
        }
    }
}

struct DialoguePracticeView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(AudioManager.self) private var audioManager
    let dialogue: MiniDialogue

    @State private var stepByStepMode = false
    @State private var revealedCount = 1
    @State private var hideEnglish = false

    private var visibleLines: [DialogueLine] {
        let all = dialogue.lines
        if !stepByStepMode { return all }
        return Array(all.prefix(max(1, min(revealedCount, all.count))))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(spacing: 10) {
                    Button {
                        Haptics.tap()
                        withAnimation(.snappy) {
                            stepByStepMode.toggle()
                            revealedCount = 1
                        }
                    } label: {
                        Label(
                            stepByStepMode ? "Step Mode On" : "Step-by-Step",
                            systemImage: stepByStepMode ? "play.circle.fill" : "play.circle"
                        )
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(stepByStepMode ? settings.colorTheme.accentColor : Color(.secondarySystemGroupedBackground))
                        .foregroundStyle(stepByStepMode ? .white : .primary)
                        .clipShape(Capsule())
                    }

                    Button {
                        Haptics.tap()
                        withAnimation(.snappy) {
                            hideEnglish.toggle()
                        }
                    } label: {
                        Label(
                            hideEnglish ? "English Hidden" : "Hide English",
                            systemImage: hideEnglish ? "eye.slash.fill" : "eye"
                        )
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(hideEnglish ? settings.colorTheme.secondaryAccent : Color(.secondarySystemGroupedBackground))
                        .foregroundStyle(hideEnglish ? .white : .primary)
                        .clipShape(Capsule())
                    }

                    Spacer()
                }

                VStack(spacing: 14) {
                    ForEach(Array(visibleLines.enumerated()), id: \.element.id) { index, line in
                        let isYou = line.speaker.lowercased().hasPrefix("you")
                        HStack {
                            if isYou { Spacer(minLength: 28) }
                            bubbleView(line: line, isYou: isYou)
                            if !isYou { Spacer(minLength: 28) }
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }

                if stepByStepMode {
                    if revealedCount < dialogue.lines.count {
                        Button {
                            Haptics.flip()
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                revealedCount += 1
                                if revealedCount == dialogue.lines.count {
                                    settings.recordPracticeActivity(xp: 15, countsTowardGoal: true)
                                }
                            }
                        } label: {
                            Label("Reveal Next Reply", systemImage: "arrow.down.circle.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(settings.colorTheme.accentColor)
                    } else {
                        Button {
                            Haptics.tap()
                            withAnimation { revealedCount = 1 }
                        } label: {
                            Label("Replay Conversation", systemImage: "arrow.counterclockwise")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(dialogue.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func bubbleView(line: DialogueLine, isYou: Bool) -> some View {
        let ttsKey = "dialogue-\(line.id.uuidString)"
        let speaking = audioManager.isSpeakingTTS && audioManager.activeTTSKey == ttsKey

        return VStack(alignment: isYou ? .trailing : .leading, spacing: 6) {
            HStack(spacing: 8) {
                if !isYou {
                    Text(line.speaker.uppercased())
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                Button {
                    Haptics.tap()
                    audioManager.speakArabic(
                        arabicScript: line.arabicScript,
                        franco: line.franco,
                        key: ttsKey
                    )
                } label: {
                    Image(systemName: speaking ? "stop.circle.fill" : "speaker.wave.2.circle.fill")
                        .font(.body)
                        .foregroundStyle(isYou ? .white.opacity(0.9) : settings.colorTheme.accentColor)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Play line pronunciation")
                if isYou {
                    Text(line.speaker.uppercased())
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.75))
                }
            }

            if !line.arabicScript.isEmpty {
                Text(line.arabicScript)
                    .font(.system(size: settings.scaled(22), weight: .bold))
                    .foregroundStyle(isYou ? .white : .primary)
                    .environment(\.layoutDirection, .rightToLeft)
            }

            Text(line.franco)
                .font(.system(size: settings.scaled(18), weight: .bold))
                .foregroundStyle(isYou ? settings.colorTheme.highlightGold : settings.colorTheme.accentColor)

            if !line.pronunciation.isEmpty {
                Text(line.pronunciation)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(isYou ? .white.opacity(0.82) : .secondary)
            }

            if !hideEnglish {
                Divider()
                    .overlay(isYou ? .white.opacity(0.22) : Color.secondary.opacity(0.2))
                Text(line.meaning)
                    .font(.system(size: settings.scaled(15), weight: .medium))
                    .foregroundStyle(isYou ? .white.opacity(0.95) : .primary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: isYou ? .trailing : .leading)
        .background(
            isYou
                ? AnyShapeStyle(settings.colorTheme.cardGradient)
                : AnyShapeStyle(Color(.secondarySystemGroupedBackground))
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 6, y: 3)
    }
}

struct DialogueEditorSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppSettings.self) private var settings

    @State private var title = ""
    @State private var situation = ""
    @State private var speaker1 = "You"
    @State private var franco1 = ""
    @State private var meaning1 = ""
    @State private var speaker2 = "Her"
    @State private var franco2 = ""
    @State private var meaning2 = ""

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty
            && !franco1.trimmingCharacters(in: .whitespaces).isEmpty
            && !franco2.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Conversation Info") {
                    TextField("Title (e.g. Saying Goodnight)", text: $title)
                        .font(.headline)
                    TextField("Situation (e.g. Before bed)", text: $situation)
                }

                Section("Line 1") {
                    Picker("Speaker", selection: $speaker1) {
                        Text("You").tag("You")
                        Text("Her").tag("Her")
                    }
                    .pickerStyle(.segmented)
                    TextField("How it sounds (e.g. Tesba7i 3ala kheir)", text: $franco1)
                        .autocorrectionDisabled()
                    TextField("What it means (e.g. Good night)", text: $meaning1)
                }

                Section("Line 2 (Reply)") {
                    Picker("Speaker", selection: $speaker2) {
                        Text("Her").tag("Her")
                        Text("You").tag("You")
                    }
                    .pickerStyle(.segmented)
                    TextField("How it sounds (e.g. W enta men ahlo)", text: $franco2)
                        .autocorrectionDisabled()
                    TextField("What it means (e.g. You too)", text: $meaning2)
                }
            }
            .navigationTitle("New Mini-Dialogue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveDialogue()
                    }
                    .fontWeight(.bold)
                    .disabled(!canSave)
                }
            }
        }
    }

    private func saveDialogue() {
        let auto1 = WordAutoCompleter.complete(soundInput: franco1, meaningInput: meaning1)
        let auto2 = WordAutoCompleter.complete(soundInput: franco2, meaningInput: meaning2)

        let lines = [
            DialogueLine(
                speaker: speaker1,
                franco: auto1.franco,
                pronunciation: auto1.pronunciation,
                arabicScript: auto1.arabicScript,
                meaning: meaning1.isEmpty ? auto1.meaning : meaning1
            ),
            DialogueLine(
                speaker: speaker2,
                franco: auto2.franco,
                pronunciation: auto2.pronunciation,
                arabicScript: auto2.arabicScript,
                meaning: meaning2.isEmpty ? auto2.meaning : meaning2
            )
        ]

        let dialogue = MiniDialogue(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            situation: situation.isEmpty ? "Custom exchange" : situation.trimmingCharacters(in: .whitespacesAndNewlines),
            iconName: "bubble.left.and.bubble.right.fill",
            lines: lines
        )
        modelContext.insert(dialogue)
        try? modelContext.save()
        Haptics.success()
        dismiss()
    }
}
