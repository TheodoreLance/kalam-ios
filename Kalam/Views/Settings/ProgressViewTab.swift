import SwiftData
import SwiftUI
import WidgetKit

struct ProgressViewTab: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Query private var words: [VocabWord]

    @State private var statusBanner: String?
    @State private var exportText: String?
    @State private var showingExportSheet = false
    @State private var showingCheatSheet = false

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

    private var quizTimeBinding: Binding<Date> {
        Binding(
            get: {
                var comps = DateComponents()
                comps.hour = settings.dailyQuizHour
                comps.minute = settings.dailyQuizMinute
                return Calendar.current.date(from: comps) ?? Date()
            },
            set: { newDate in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                settings.dailyQuizHour = comps.hour ?? 9
                settings.dailyQuizMinute = comps.minute ?? 0
                rescheduleNotifications()
            }
        )
    }

    var body: some View {
        @Bindable var bindableSettings = settings

        NavigationStack {
            List {
                // MARK: - Mastery Hero
                Section {
                    VStack(spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Egyptian Arabic Mastery")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Text("\(masteredCount) of \(words.count) words mastered")
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.82))
                            }
                            Spacer()
                            Text("\(Int(masteryPercent * 100))%")
                                .font(.title.weight(.bold))
                                .foregroundStyle(settings.colorTheme.highlightGold)
                        }

                        ProgressView(value: masteryPercent)
                            .tint(settings.colorTheme.highlightGold)
                            .scaleEffect(y: 1.4)

                        HStack(spacing: 12) {
                            SummaryMetric(title: "Learning", value: "\(words.count - masteredCount)")
                            SummaryMetric(title: "Recordings", value: "\(audioCount)")
                            SummaryMetric(title: "Reviews", value: "\(totalReviews)")
                        }
                    }
                    .padding(18)
                    .background(settings.colorTheme.cardGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    .listRowBackground(Color.clear)
                }

                // MARK: - Theme & Appearance
                Section("Theme & Appearance") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(KalamColorTheme.allCases) { theme in
                                let selected = settings.colorTheme == theme
                                Button {
                                    Haptics.tap()
                                    settings.colorTheme = theme
                                } label: {
                                    VStack(spacing: 6) {
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(theme.cardGradient)
                                            .frame(width: 72, height: 48)
                                            .overlay(alignment: .bottomTrailing) {
                                                Circle()
                                                    .fill(theme.accentColor)
                                                    .frame(width: 18, height: 18)
                                                    .overlay(Circle().stroke(.white, lineWidth: 2))
                                                    .padding(5)
                                            }
                                            .overlay {
                                                if selected {
                                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                        .stroke(theme.accentColor, lineWidth: 3)
                                                }
                                            }

                                        Text(theme.displayName)
                                            .font(.caption2.weight(selected ? .bold : .medium))
                                            .foregroundStyle(selected ? .primary : .secondary)
                                            .lineLimit(1)
                                    }
                                    .frame(width: 82)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 6)
                    }

                    Picker("Appearance", selection: $bindableSettings.appearanceMode) {
                        ForEach(AppAppearanceMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    Picker("Text Size", selection: $bindableSettings.textScale) {
                        ForEach(TextScalePreference.allCases) { scale in
                            Text(scale.displayName).tag(scale)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                // MARK: - Flashcards & Widget Behavior
                Section("Cards, Haptics & Widgets") {
                    Toggle("Show Arabic Script on Card Front", isOn: $bindableSettings.showArabicOnFront)
                    Toggle("Show Pronunciation on Card Front", isOn: $bindableSettings.showPronunciationOnFront)
                    Toggle("Haptic Feedback on Swipes & Taps", isOn: $bindableSettings.hapticsEnabled)
                    Toggle("Show Arabic Script on Widgets", isOn: $bindableSettings.widgetShowArabic)
                    Toggle("Show Pronunciation on Widgets", isOn: $bindableSettings.widgetShowPronunciation)
                }

                // MARK: - Daily Quiz Notification
                Section {
                    Toggle("Daily Quiz Notification", isOn: $bindableSettings.dailyQuizEnabled)
                        .onChange(of: settings.dailyQuizEnabled) { _, _ in
                            rescheduleNotifications()
                        }

                    if settings.dailyQuizEnabled {
                        DatePicker("Quiz Time", selection: quizTimeBinding, displayedComponents: .hourAndMinute)
                    }

                    Button {
                        Haptics.tap()
                        Task {
                            let ok = await NotificationManager.shared.sendTestNotification(words: words)
                            statusBanner = ok
                                ? "Test quiz scheduled! Lock your phone or wait 5 seconds."
                                : "Enable notifications for Kalam in iOS Settings first."
                        }
                    } label: {
                        Label("Send Test Quiz Notification (5s)", systemImage: "bell.badge.fill")
                    }
                } header: {
                    Text("Daily Reminder")
                } footer: {
                    Text("Get one phrase you're still learning each day. Long-press the notification to reveal the answer or mark it mastered.")
                }

                // MARK: - Quick-Add Shortcuts & Cheat Sheet
                Section {
                    Button {
                        Haptics.tap()
                        showingCheatSheet = true
                    } label: {
                        Label("Open Franco-Arabic (2·3·7) Cheat Sheet", systemImage: "character.book.closed.fill")
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Label("1-Tap Action Button / Control Center", systemImage: "bolt.circle.fill")
                            .font(.subheadline.weight(.semibold))
                        Text("Open iOS Shortcuts → pick Kalam → \"Quick Add Arabic Word\" or \"Record Arabic Word\", or add the Kalam button directly to your Control Center (iOS 18+).")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Shortcuts & Reference")
                }

                // MARK: - Category Breakdown
                Section("Progress by Category") {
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

                // MARK: - Tools & Backup
                Section("Widgets & Backup") {
                    Button {
                        Haptics.tap()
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
                            .foregroundStyle(settings.colorTheme.accentColor)
                    }
                }
            }
            .navigationTitle("Customize & Stats")
            .sheet(isPresented: $showingCheatSheet) {
                FrancoCheatSheetView()
            }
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

    private func rescheduleNotifications() {
        Task {
            let ok = await NotificationManager.shared.rescheduleDailyQuiz(
                enabled: settings.dailyQuizEnabled,
                hour: settings.dailyQuizHour,
                minute: settings.dailyQuizMinute,
                words: words
            )
            if settings.dailyQuizEnabled {
                statusBanner = ok
                    ? String(format: "Daily quiz scheduled for %02d:%02d.", settings.dailyQuizHour, settings.dailyQuizMinute)
                    : "Notification permission denied. Enable it in iOS Settings."
            } else {
                statusBanner = "Daily quiz reminders turned off."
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
                gender: word.genderRaw,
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
