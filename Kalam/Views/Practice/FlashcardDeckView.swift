import SwiftData
import SwiftUI
import WidgetKit

struct FlashcardDeckView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AudioManager.self) private var audioManager
    @Query private var allWords: [VocabWord]

    @State private var selectedCategory: String? = nil
    @State private var includeMastered = false
    @State private var englishFirst = false

    @State private var sessionQueue: [VocabWord] = []
    @State private var currentIndex = 0
    @State private var isFlipped = false
    @State private var reviewedCount = 0
    @State private var knownCount = 0
    @State private var sessionFinished = false

    private let sessionLimit = 15

    private var currentWord: VocabWord? {
        guard currentIndex >= 0 && currentIndex < sessionQueue.count else { return nil }
        return sessionQueue[currentIndex]
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                controlBar

                if sessionFinished {
                    sessionCompleteView
                } else if let word = currentWord {
                    VStack(spacing: 14) {
                        progressBar

                        FlashcardCardView(
                            word: word,
                            isFlipped: isFlipped,
                            englishFirst: englishFirst
                        ) {
                            isFlipped.toggle()
                        }
                        .id(word.id)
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
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        buildSession()
                    } label: {
                        Image(systemName: "shuffle")
                    }
                    .accessibilityLabel("Shuffle New Session")
                }
            }
            .onAppear {
                if sessionQueue.isEmpty && !sessionFinished {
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
                withAnimation(.snappy) {
                    englishFirst.toggle()
                    isFlipped = false
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.left.arrow.right")
                    Text(englishFirst ? "EN → AR" : "AR → EN")
                }
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(Capsule())
            }

            Spacer()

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
                Text("Card \(min(currentIndex + 1, sessionQueue.count)) of \(sessionQueue.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(knownCount) known")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.oliveSage)
            }
            ProgressView(value: Double(currentIndex), total: Double(max(1, sessionQueue.count)))
                .tint(AppTheme.terracotta)
        }
        .padding(.horizontal)
    }

    private func actionButtons(for word: VocabWord) -> some View {
        HStack(spacing: 14) {
            Button {
                handleStillLearning(word)
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "arrow.counterclockwise.circle.fill")
                        .font(.title2)
                    Text("Still Learning")
                        .font(.subheadline.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(AppTheme.terracotta.opacity(0.15))
                .foregroundStyle(AppTheme.terracotta)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)

            Button {
                handleKnowIt(word)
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
                .foregroundStyle(AppTheme.desertGold)

            Text("Bravo! Session Complete")
                .font(.title2.weight(.bold))

            Text("You reviewed \(reviewedCount) cards and knew \(knownCount) of them.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                buildSession()
            } label: {
                Label("Practice Another Round", systemImage: "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.nileTeal)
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
        audioManager.stopPlayback()
        sessionFinished = false
        currentIndex = 0
        isFlipped = false
        reviewedCount = 0
        knownCount = 0

        let pool = allWords.filter { word in
            if !includeMastered && word.isMastered { return false }
            if let selectedCategory, word.category != selectedCategory { return false }
            return true
        }

        // Build a weighted session queue: higher difficulty & due words appear first
        var remaining = pool
        var picked: [VocabWord] = []
        let targetCount = min(sessionLimit, remaining.count)

        while picked.count < targetCount, !remaining.isEmpty {
            if let next = VocabWord.pickWeightedWord(from: remaining) {
                picked.append(next)
                remaining.removeAll { $0.id == next.id }
            } else {
                break
            }
        }

        sessionQueue = picked
    }

    private func handleStillLearning(_ word: VocabWord) {
        audioManager.stopPlayback()
        word.markStillLearning()
        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()

        reviewedCount += 1

        // Re-insert this card a few spots later so you see it again in the same session
        if sessionQueue.count < 25 {
            let reinsertIndex = min(currentIndex + 3, sessionQueue.count)
            sessionQueue.insert(word, at: reinsertIndex)
        }

        advance()
    }

    private func handleKnowIt(_ word: VocabWord) {
        audioManager.stopPlayback()
        word.markKnowIt()
        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()

        reviewedCount += 1
        knownCount += 1
        advance()
    }

    private func advance() {
        withAnimation(.snappy) {
            isFlipped = false
            if currentIndex + 1 < sessionQueue.count {
                currentIndex += 1
            } else {
                sessionFinished = true
            }
        }
    }
}
