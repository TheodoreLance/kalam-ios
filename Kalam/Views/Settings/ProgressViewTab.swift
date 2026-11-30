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
    @State private var queuedNotificationCount = 0

    private let frequencyOptions = [1, 2, 3, 4, 6, 8, 12]
    private let dailyGoalOptions = [3, 5, 10, 15, 20]

    private var streakReminderTimeBinding: Binding<Date> {
        Binding(
            get: {
                var comps = DateComponents()
                comps.hour = settings.streakReminderHour
                comps.minute = settings.streakReminderMinute
                return Calendar.current.date(from: comps) ?? Date()
            },
            set: { newDate in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                settings.streakReminderHour = comps.hour ?? 20
                settings.streakReminderMinute = comps.minute ?? 30
                rescheduleStreakReminder()
            }
        )
    }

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

    private var quizStartTimeBinding: Binding<Date> {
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

    private var quizEndTimeBinding: Binding<Date> {
        Binding(
            get: {
                var comps = DateComponents()
                comps.hour = settings.dailyQuizEndHour
                comps.minute = settings.dailyQuizEndMinute
                return Calendar.current.date(from: comps) ?? Date()
            },
            set: { newDate in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                settings.dailyQuizEndHour = comps.hour ?? 21
                settings.dailyQuizEndMinute = comps.minute ?? 0
                rescheduleNotifications()
            }
        )
    }

    var body: some View {
        @Bindable var bindableSettings = settings

        NavigationStack {
            List {
                // MARK: - Daily Streak & Prizes Hero
                Section {
                    VStack(spacing: 14) {
                        HStack(alignment: .center) {
                            HStack(spacing: 10) {
                                Image(systemName: "flame.fill")
                                    .font(.system(size: 34))
                                    .foregroundStyle(settings.currentStreak > 0 ? Color.orange : Color.white.opacity(0.45))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(settings.currentStreak)-Day Streak")
                                        .font(.title3.weight(.bold))
                                        .foregroundStyle(.white)
                                    Text(settings.learnerTitle)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(settings.colorTheme.highlightGold)
                                }
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(settings.totalXP) XP")
                                    .font(.headline.weight(.bold))
                                    .foregroundStyle(.white)
                                Text("Best: \(settings.longestStreak)d • 🧊 \(settings.streakFreezeCount)")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.78))
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(settings.isGoalMetToday ? "Today's Goal Complete! ✓" : "Today's Goal: \(settings.todayReviewsCount) / \(settings.dailyStreakGoal) reviews")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.9))
                                Spacer()
                                Text("\(Int(settings.dailyGoalProgress * 100))%")
                                    .font(.caption.monospacedDigit().weight(.bold))
                                    .foregroundStyle(settings.colorTheme.highlightGold)
                            }
                            ProgressView(value: settings.dailyGoalProgress)
                                .tint(settings.isGoalMetToday ? AppTheme.oliveSage : Color.orange)
                                .scaleEffect(y: 1.3)
                        }
                    }
                    .padding(18)
                    .background(settings.colorTheme.cardGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 4, trailing: 16))
                    .listRowBackground(Color.clear)
                }

                // MARK: - Streak Goal & Saver Reminders
                Section {
                    Picker("Daily Streak Goal", selection: $bindableSettings.dailyStreakGoal) {
                        ForEach(dailyGoalOptions, id: \.self) { goal in
                            Text("\(goal) words / day").tag(goal)
                        }
                    }

                    Toggle("Streak Saver Reminder", isOn: $bindableSettings.streakReminderEnabled)
                        .onChange(of: settings.streakReminderEnabled) { _, _ in
                            rescheduleStreakReminder()
                        }

                    if settings.streakReminderEnabled {
                        DatePicker(
                            "Reminder Time",
                            selection: streakReminderTimeBinding,
                            displayedComponents: .hourAndMinute
                        )
                    }
                } header: {
                    Text("Streak & Reminders")
                } footer: {
                    Text("If you haven't hit your daily goal yet, Kalam nudges you at your reminder time so you never lose your streak. Earn a Streak Freeze (🧊) every 7 days!")
                }

                // MARK: - Prize Vault (Unlockable Custom App Icons)
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(KalamAppIcon.allCases) { icon in
                                let unlocked = icon.isUnlocked(longestStreak: settings.longestStreak, totalXP: settings.totalXP)
                                let selected = settings.selectedAppIcon == icon

                                Button {
                                    Haptics.tap()
                                    settings.applyAppIcon(icon) { error in
                                        if let error {
                                            statusBanner = error
                                        } else {
                                            statusBanner = "App icon switched to \(icon.displayName)!"
                                        }
                                    }
                                } label: {
                                    VStack(spacing: 6) {
                                        ZStack {
                                            Image(icon.previewImageName)
                                                .resizable()
                                                .scaledToFill()
                                                .frame(width: 64, height: 64)
                                                .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                                                .opacity(unlocked ? 1 : 0.42)
                                                .overlay {
                                                    if selected {
                                                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                                                            .stroke(settings.colorTheme.accentColor, lineWidth: 3)
                                                    }
                                                }

                                            if !unlocked {
                                                Image(systemName: "lock.fill")
                                                    .font(.title3.weight(.bold))
                                                    .foregroundStyle(.white)
                                                    .shadow(color: .black.opacity(0.6), radius: 4)
                                            } else if selected {
                                                VStack {
                                                    Spacer()
                                                    HStack {
                                                        Spacer()
                                                        Image(systemName: "checkmark.circle.fill")
                                                            .font(.caption)
                                                            .foregroundStyle(.white, settings.colorTheme.accentColor)
                                                            .padding(3)
                                                    }
                                                }
                                                .frame(width: 64, height: 64)
                                            }
                                        }

                                        Text(icon.displayName)
                                            .font(.caption2.weight(selected ? .bold : .semibold))
                                            .foregroundStyle(unlocked ? .primary : .secondary)
                                            .lineLimit(1)

                                        Text(unlocked ? (selected ? "Equipped" : "Unlocked") : icon.unlockDescription)
                                            .font(.system(size: 9, weight: .medium))
                                            .foregroundStyle(unlocked ? AppTheme.oliveSage : .secondary)
                                            .multilineTextAlignment(.center)
                                            .lineLimit(2)
                                    }
                                    .frame(width: 82)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                } header: {
                    Text("Prize Vault • Custom App Icons")
                } footer: {
                    Text("Keep up your streak or earn XP from flashcards & dialogues to unlock custom Home Screen icons and exclusive themes below.")
                }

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
                                let unlocked = theme.isUnlocked(longestStreak: settings.longestStreak, totalXP: settings.totalXP)
                                let selected = settings.colorTheme == theme
                                Button {
                                    Haptics.tap()
                                    if unlocked {
                                        settings.colorTheme = theme
                                    } else {
                                        statusBanner = "🔒 \(theme.displayName) unlocks at \(theme.unlockDescription)."
                                    }
                                } label: {
                                    VStack(spacing: 6) {
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(theme.cardGradient)
                                            .frame(width: 72, height: 48)
                                            .opacity(unlocked ? 1 : 0.48)
                                            .overlay {
                                                if !unlocked {
                                                    Image(systemName: "lock.fill")
                                                        .font(.caption.weight(.bold))
                                                        .foregroundStyle(.white)
                                                        .shadow(color: .black.opacity(0.6), radius: 3)
                                                }
                                            }
                                            .overlay(alignment: .bottomTrailing) {
                                                if unlocked {
                                                    Circle()
                                                        .fill(theme.accentColor)
                                                        .frame(width: 18, height: 18)
                                                        .overlay(Circle().stroke(.white, lineWidth: 2))
                                                        .padding(5)
                                                }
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

                                        if !unlocked {
                                            Text(theme.unlockDescription)
                                                .font(.system(size: 8.5, weight: .medium))
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                    }
                                    .frame(width: 84)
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

                // MARK: - Quiz Notifications (Multiple Per Day + Quick Bursts)
                Section {
                    Toggle("Scheduled Quiz Notifications", isOn: $bindableSettings.dailyQuizEnabled)
                        .onChange(of: settings.dailyQuizEnabled) { _, _ in
                            rescheduleNotifications()
                        }

                    if settings.dailyQuizEnabled {
                        Picker("Quizzes Per Day", selection: $bindableSettings.dailyQuizPerDay) {
                            ForEach(frequencyOptions, id: \.self) { count in
                                Text("\(count)× / day").tag(count)
                            }
                        }
                        .onChange(of: settings.dailyQuizPerDay) { _, _ in
                            rescheduleNotifications()
                        }

                        DatePicker(
                            settings.dailyQuizPerDay == 1 ? "Quiz Time" : "Start Time",
                            selection: quizStartTimeBinding,
                            displayedComponents: .hourAndMinute
                        )

                        if settings.dailyQuizPerDay > 1 {
                            DatePicker(
                                "End Time",
                                selection: quizEndTimeBinding,
                                displayedComponents: .hourAndMinute
                            )
                        }

                        HStack {
                            Label("Queued Upcoming Quizzes", systemImage: "clock.badge.checkmark")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(queuedNotificationCount)")
                                .font(.caption.monospacedDigit().weight(.bold))
                                .foregroundStyle(settings.colorTheme.accentColor)
                        }
                    }

                    Button {
                        Haptics.tap()
                        Task {
                            let ok = await NotificationManager.shared.sendTestNotification(words: words)
                            queuedNotificationCount = await NotificationManager.shared.pendingQuizCount()
                            statusBanner = ok
                                ? "1 quiz coming in 5 seconds!"
                                : "Enable notifications for Kalam in iOS Settings first."
                        }
                    } label: {
                        Label("Send 1 Quiz Now (5s)", systemImage: "bell.badge.fill")
                    }

                    Button {
                        Haptics.tap()
                        Task {
                            let res = await NotificationManager.shared.sendQuizBurst(
                                count: 3,
                                intervalSeconds: 60,
                                words: words
                            )
                            queuedNotificationCount = await NotificationManager.shared.pendingQuizCount()
                            statusBanner = res.granted
                                ? "Queued \(res.sent) rapid quizzes (starting in 5s, then every 1 min)!"
                                : "Enable notifications for Kalam in iOS Settings first."
                        }
                    } label: {
                        Label("Send 3 Quick Quizzes (1m apart)", systemImage: "bell.and.waves.left.and.right.fill")
                    }

                    Button {
                        Haptics.tap()
                        Task {
                            let res = await NotificationManager.shared.sendQuizBurst(
                                count: 5,
                                intervalSeconds: 15 * 60,
                                words: words
                            )
                            queuedNotificationCount = await NotificationManager.shared.pendingQuizCount()
                            statusBanner = res.granted
                                ? "Queued \(res.sent) quizzes spaced every 15 minutes!"
                                : "Enable notifications for Kalam in iOS Settings first."
                        }
                    } label: {
                        Label("Send 5 Quizzes (15m apart)", systemImage: "sparkles.rectangle.stack.fill")
                    }
                } header: {
                    Text("Quiz Notifications")
                } footer: {
                    Text("Schedule up to 12 quizzes per day evenly spaced across your active hours, or send instant bursts anytime. Long-press any notification to reveal or mark mastered.")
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
            .task {
                queuedNotificationCount = await NotificationManager.shared.pendingQuizCount()
            }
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

    private func rescheduleStreakReminder() {
        Task {
            let granted = await NotificationManager.shared.rescheduleStreakReminder(
                enabled: settings.streakReminderEnabled,
                hour: settings.streakReminderHour,
                minute: settings.streakReminderMinute,
                currentStreak: settings.currentStreak,
                goalMetToday: settings.isGoalMetToday,
                remainingToday: settings.remainingForDailyGoal
            )
            if settings.streakReminderEnabled {
                statusBanner = granted
                    ? String(format: "Streak Saver reminder set for %02d:%02d.", settings.streakReminderHour, settings.streakReminderMinute)
                    : "Notification permission denied. Enable it in iOS Settings."
            } else {
                statusBanner = "Streak Saver reminder turned off."
            }
        }
    }

    private func rescheduleNotifications() {
        Task {
            let result = await NotificationManager.shared.rescheduleDailyQuiz(
                enabled: settings.dailyQuizEnabled,
                perDay: settings.dailyQuizPerDay,
                startHour: settings.dailyQuizHour,
                startMinute: settings.dailyQuizMinute,
                endHour: settings.dailyQuizEndHour,
                endMinute: settings.dailyQuizEndMinute,
                words: words
            )
            queuedNotificationCount = await NotificationManager.shared.pendingQuizCount()
            if settings.dailyQuizEnabled {
                statusBanner = result.granted
                    ? "Scheduled \(settings.dailyQuizPerDay)×/day (\(result.scheduledCount) upcoming quizzes queued)."
                    : "Notification permission denied. Enable it in iOS Settings."
            } else {
                statusBanner = "Scheduled quiz notifications turned off."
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
