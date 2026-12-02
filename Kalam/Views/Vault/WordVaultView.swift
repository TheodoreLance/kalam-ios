import SwiftData
import SwiftUI
import WidgetKit

struct WordVaultView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AudioManager.self) private var audioManager
    @Environment(AppSettings.self) private var settings
    @Query(sort: \VocabWord.createdAt, order: .reverse) private var words: [VocabWord]

    @State private var searchText = ""
    @State private var selectedCategory: String? = nil
    @State private var statusFilter: StatusFilter = .all
    @State private var showingAddSheet = false
    @State private var showingCheatSheet = false

    enum StatusFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case studyAgain = "Study Again"
        case learning = "Learning"
        case mastered = "Mastered"
        var id: String { rawValue }
    }

    private var availableCategories: [String] {
        let builtIn = WordCategory.allCases.map(\.rawValue)
        let custom = Set(words.map(\.category)).subtracting(builtIn).sorted()
        return builtIn + custom
    }

    private var filteredWords: [VocabWord] {
        words.filter { word in
            switch statusFilter {
            case .all: break
            case .studyAgain: if !word.needsExtraStudy { return false }
            case .learning: if word.isMastered || word.timesReviewed == 0 { return false }
            case .mastered: if !word.isMastered { return false }
            }

            if let selectedCategory, word.category != selectedCategory {
                return false
            }

            let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { return true }

            return word.franco.localizedCaseInsensitiveContains(trimmed)
                || word.pronunciation.localizedCaseInsensitiveContains(trimmed)
                || word.arabicScript.localizedCaseInsensitiveContains(trimmed)
                || word.meaning.localizedCaseInsensitiveContains(trimmed)
                || word.notes.localizedCaseInsensitiveContains(trimmed)
                || word.category.localizedCaseInsensitiveContains(trimmed)
        }
    }

    private var learningCount: Int {
        words.filter { !$0.isMastered && $0.timesReviewed > 0 }.count
    }

    private var emptyStateDescription: String {
        if words.isEmpty {
            return "Tap + to add your first Arabic word."
        }
        if statusFilter == .learning && searchText.isEmpty && selectedCategory == nil {
            return "Words you practice in Flashcards or Quizzes will appear here until you master them."
        }
        return "Try clearing your search or category filter."
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                filterHeader

                if filteredWords.isEmpty {
                    ContentUnavailableView {
                        Label("No Words Found", systemImage: "character.book.closed")
                    } description: {
                        Text(emptyStateDescription)
                    } actions: {
                        if !searchText.isEmpty || selectedCategory != nil || statusFilter != .all {
                            Button("Clear Filters") {
                                searchText = ""
                                selectedCategory = nil
                                statusFilter = .all
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .frame(maxHeight: .infinity)
                } else {
                    List {
                        ForEach(filteredWords) { word in
                            NavigationLink {
                                WordDetailView(word: word)
                            } label: {
                                WordRowView(word: word)
                            }
                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                Button {
                                    toggleMastered(word)
                                } label: {
                                    Label(
                                        word.isMastered ? "Unmaster" : "Mastered",
                                        systemImage: word.isMastered ? "arrow.uturn.backward" : "checkmark.seal.fill"
                                    )
                                }
                                .tint(word.isMastered ? .orange : AppTheme.oliveSage)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    deleteWord(word)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Kalam Vault")
            .searchable(text: $searchText, prompt: "Search Franco, Arabic, or meaning")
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
                    .accessibilityLabel("Franco-Arabic Cheat Sheet")

                    Button {
                        Haptics.tap()
                        showingAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                    .accessibilityLabel("Add Word")
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                WordEditorSheet(wordToEdit: nil)
            }
            .sheet(isPresented: $showingCheatSheet) {
                FrancoCheatSheetView()
            }
        }
    }

    private var filterHeader: some View {
        VStack(spacing: 10) {
            Picker("Filter", selection: $statusFilter) {
                ForEach(StatusFilter.allCases) { filter in
                    Text(filter.rawValue).tag(filter)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    CategoryChip(
                        title: "All (\(words.count))",
                        icon: "sparkles",
                        color: settings.colorTheme.accentColor,
                        isSelected: selectedCategory == nil
                    ) {
                        withAnimation(.snappy) { selectedCategory = nil }
                    }

                    ForEach(availableCategories, id: \.self) { category in
                        let count = words.filter { $0.category == category }.count
                        if count > 0 {
                            CategoryChip(
                                title: "\(WordCategory.shortLabel(for: category)) (\(count))",
                                icon: WordCategory.icon(for: category),
                                color: AppTheme.categoryColor(category),
                                isSelected: selectedCategory == category
                            ) {
                                withAnimation(.snappy) {
                                    selectedCategory = (selectedCategory == category) ? nil : category
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical, 8)
        .background(.bar)
    }

    private func toggleMastered(_ word: VocabWord) {
        withAnimation {
            word.setMastered(!word.isMastered)
            try? modelContext.save()
            Haptics.success()
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    private func deleteWord(_ word: VocabWord) {
        audioManager.deleteRecording(fileName: word.audioFileName)
        modelContext.delete(word)
        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()
    }
}

private struct WordRowView: View {
    @Environment(AudioManager.self) private var audioManager
    @Environment(AppSettings.self) private var settings
    let word: VocabWord

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .center, spacing: 6) {
                    Text(word.franco)
                        .font(.system(size: settings.scaled(17), weight: .bold))
                        .foregroundStyle(.primary)

                    if word.gender != .neutral {
                        GenderBadgeView(gender: word.gender, compact: true)
                    }

                    if word.needsExtraStudy {
                        Text("Study Again")
                            .font(.system(size: 9, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.18))
                            .foregroundStyle(.orange)
                            .clipShape(Capsule())
                    } else if word.isMastered {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.caption)
                            .foregroundStyle(AppTheme.oliveSage)
                    } else if word.timesReviewed > 0 {
                        Text("AR \(min(word.arToEnStreak, 3))/3 • EN \(min(word.enToArStreak, 3))/3")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(settings.colorTheme.accentColor.opacity(0.14))
                            .foregroundStyle(settings.colorTheme.accentColor)
                            .clipShape(Capsule())
                    }
                }

                Text(word.meaning)
                    .font(.system(size: settings.scaled(15)))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    if !word.pronunciation.isEmpty {
                        Text(word.pronunciation)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(settings.colorTheme.accentColor)
                            .lineLimit(1)
                    }

                    Text(WordCategory.shortLabel(for: word.category))
                        .font(.caption2.weight(.medium))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(AppTheme.categoryColor(word.category).opacity(0.14))
                        .foregroundStyle(AppTheme.categoryColor(word.category))
                        .clipShape(Capsule())
                }
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 6) {
                if !word.arabicScript.isEmpty {
                    Text(word.arabicScript)
                        .font(.system(size: settings.scaled(20), weight: .semibold))
                        .environment(\.layoutDirection, .rightToLeft)
                        .lineLimit(1)
                }

                if let fileName = word.audioFileName, word.hasAudio {
                    let playingThis = audioManager.isPlaying && audioManager.activeFileName == fileName
                    Button {
                        Haptics.tap()
                        audioManager.play(fileName: fileName)
                    } label: {
                        Image(systemName: playingThis ? "stop.circle.fill" : "mic.circle.fill")
                            .font(.title3)
                            .foregroundStyle(playingThis ? settings.colorTheme.accentColor : AppTheme.oliveSage)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Play custom recording")
                } else {
                    let ttsKey = "vault-\(word.id.uuidString)"
                    let speakingThis = audioManager.isSpeakingTTS && audioManager.activeTTSKey == ttsKey
                    Button {
                        Haptics.tap()
                        audioManager.speakArabic(
                            arabicScript: word.arabicScript,
                            franco: word.franco,
                            key: ttsKey
                        )
                    } label: {
                        Image(systemName: speakingThis ? "stop.circle.fill" : "speaker.wave.2.circle.fill")
                            .font(.title3)
                            .foregroundStyle(speakingThis ? settings.colorTheme.accentColor : settings.colorTheme.secondaryAccent.opacity(0.85))
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Play robot pronunciation")
                }
            }
        }
        .padding(.vertical, 4)
    }
}

private struct CategoryChip: View {
    let title: String
    let icon: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.caption2)
                Text(title)
                    .font(.caption.weight(.semibold))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background(isSelected ? color : Color(.secondarySystemFill))
            .foregroundStyle(isSelected ? .white : .primary)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
