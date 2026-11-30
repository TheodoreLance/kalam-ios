import SwiftData
import SwiftUI
import WidgetKit

struct ProgressViewTab: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var words: [VocabWord]

    @State private var statusBanner: String?
    @State private var exportText: String?
    @State private var showingExportSheet = false

    private var masteredCount: Int {
        words.filter(\.isMastered).count
    }

    private var audioCount: Int {
        words.filter(\.hasAudio).count
    }

    private var totalReviews: Int {
        words.reduce(0) { $0 + $1.timesReviewed }
    }

    private var masteryPercent: Double {
        guard !words.isEmpty else { return 0 }
        return Double(masteredCount) / Double(words.count)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Egyptian Arabic Mastery")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Text("\(masteredCount) of \(words.count) words mastered")
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                            Spacer()
                            Text("\(Int(masteryPercent * 100))%")
                                .font(.title.weight(.bold))
                                .foregroundStyle(AppTheme.desertGold)
                        }

                        ProgressView(value: masteryPercent)
                            .tint(AppTheme.desertGold)
                            .scaleEffect(y: 1.4)

                        HStack(spacing: 12) {
                            SummaryMetric(title: "Learning", value: "\(words.count - masteredCount)")
                            SummaryMetric(title: "Recordings", value: "\(audioCount)")
                            SummaryMetric(title: "Reviews", value: "\(totalReviews)")
                        }
                    }
                    .padding(18)
                    .background(AppTheme.cardGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    .listRowBackground(Color.clear)
                }

                Section("By Category") {
                    ForEach(WordCategory.allCases) { category in
                        let catWords = words.filter { $0.category == category.rawValue }
                        let catMastered = catWords.filter(\.isMastered).count
                        if !catWords.isEmpty {
                            HStack(spacing: 12) {
                                Image(systemName: category.systemImage)
                                    .foregroundStyle(AppTheme.categoryColor(category.rawValue))
                                    .frame(width: 24)

                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(category.shortName)
                                            .font(.subheadline.weight(.semibold))
                                        Spacer()
                                        Text("\(catMastered)/\(catWords.count)")
                                            .font(.caption.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    }
                                    ProgressView(value: Double(catMastered), total: Double(catWords.count))
                                        .tint(AppTheme.categoryColor(category.rawValue))
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                Section("Widgets & Backup") {
                    Button {
                        WidgetCenter.shared.reloadAllTimelines()
                        statusBanner = "Home & Lock Screen widgets refreshed."
                    } label: {
                        Label("Refresh Widgets Now", systemImage: "arrow.clockwise.circle")
                    }

                    Button {
                        let added = SeedData.restoreMissingSeedWords(in: modelContext)
                        WidgetCenter.shared.reloadAllTimelines()
                        statusBanner = added == 0
                            ? "All starter words are already in your vault."
                            : "Restored \(added) starter word(s)."
                    } label: {
                        Label("Restore Missing Starter Words", systemImage: "tray.and.arrow.down")
                    }

                    Button {
                        generateBackupJSON()
                    } label: {
                        Label("Export Vocabulary JSON", systemImage: "square.and.arrow.up")
                    }
                }

                if let statusBanner {
                    Section {
                        Text(statusBanner)
                            .font(.footnote)
                            .foregroundStyle(AppTheme.nileTeal)
                    }
                }
            }
            .navigationTitle("Progress")
            .sheet(isPresented: $showingExportSheet) {
                NavigationStack {
                    ScrollView {
                        Text(exportText ?? "")
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                            .padding()
                    }
                    .navigationTitle("JSON Backup")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            if let exportText {
                                ShareLink(item: exportText) {
                                    Label("Share", systemImage: "square.and.arrow.up")
                                }
                            }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showingExportSheet = false }
                        }
                    }
                }
            }
        }
    }

    private func generateBackupJSON() {
        let backups = words.map { word in
            VocabWordBackup(
                franco: word.franco,
                pronunciation: word.pronunciation,
                arabicScript: word.arabicScript,
                meaning: word.meaning,
                notes: word.notes,
                category: word.category,
                isMastered: word.isMastered,
                difficultyScore: word.difficultyScore,
                streak: word.streak,
                timesReviewed: word.timesReviewed
            )
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(backups),
           let string = String(data: data, encoding: .utf8) {
            exportText = string
            showingExportSheet = true
        }
    }
}

private struct SummaryMetric: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.75))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(.white.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
