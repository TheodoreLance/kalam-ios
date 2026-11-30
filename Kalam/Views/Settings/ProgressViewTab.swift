import SwiftData
import SwiftUI
import WidgetKit

struct ProgressViewTab: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Query private var words: [VocabWord]

    @Binding var activeAppLockTarget: AppLockTarget?

    @State private var statusBanner: String?
    @State private var exportText: String?
    @State private var showingExportSheet = false
    @State private var showingCheatSheet = false
    @State private var showingSpellCheckSheet = false
    @State private var queuedNotificationCount = 0
    @State private var geminiKeyInput = KeychainHelper.loadGeminiAPIKey()
    @State private var isTestingGemini = false

    private let frequencyOptions = [1, 2, 3, 4, 6, 8, 12]
    private let dailyGoalOptions = [3, 5, 10, 15, 20]
    private let quizTimerOptions = [30, 45, 60, 90]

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

                // MARK: - Egyptian Animal Mystery Packs & Collection
                Section {
                    NavigationLink {
                        AnimalPackShopView()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "gift.fill")
                                .font(.title2)
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(settings.colorTheme.cardGradient)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Animal Mystery Packs (1,000 XP)")
                                    .font(.headline)
                                Text(settings.totalXP >= AnimalCardStore.packCostXP
                                     ? "Ready to open! Pull 1 Egyptian Animal card (+ ✨ Foil chance)"
                                     : "You have \(settings.totalXP)/\(AnimalCardStore.packCostXP) XP")
                                    .font(.caption)
                                    .foregroundStyle(settings.totalXP >= AnimalCardStore.packCostXP ? AppTheme.oliveSage : .secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }

                    NavigationLink {
                        AnimalCollectionView()
                    } label: {
                        HStack {
                            Label("My Animal Cards Collection", systemImage: "square.grid.2x2.fill")
                            Spacer()
                            Text("\(settings.uniqueAnimalsOwnedCount)/\(AnimalCardCatalog.all.count)")
                                .font(.caption.monospacedDigit().weight(.bold))
                                .foregroundStyle(settings.colorTheme.accentColor)
                        }
                    }
                } header: {
                    Text("Collectible Egyptian Animal Cards")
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

                // MARK: - Screen Time App Lock & Quiz
                Section {
                    NavigationLink {
                        AppLockSettingsView(activeAppLockTarget: $activeAppLockTarget)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "lock.shield.fill")
                                .font(.title2)
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(settings.colorTheme.accentColor)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Screen Time App Lock")
                                    .font(.headline)
                                let activeCount = settings.lockedApps.filter(\.isEnabled).count
                                Text(
                                    settings.appLockEnabled
                                        ? "\(activeCount) apps • \(settings.appLockQuestionsCount) words → \(settings.appLockUnlockMinutes)m unlock"
                                        : "Off — tap to configure"
                                )
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }

                    Button {
                        Haptics.tap()
                        let sampleApp = settings.lockedApps.first(where: \.isEnabled)?.appName ?? "Instagram"
                        activeAppLockTarget = AppLockTarget(appName: sampleApp)
                    } label: {
                        Label("Test Unlock Quiz Now", systemImage: "play.circle.fill")
                    }
                } header: {
                    Text("App Lock & Focus")
                } footer: {
                    Text("Lock distracting apps behind a quick Egyptian Arabic quiz using 1-tap iOS Shortcuts Automations.")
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

                // MARK: - AI Spell-Checker (Gemini Flash Free Tier)
                Section {
                    Toggle("Use Gemini AI Spell-Checker", isOn: $bindableSettings.geminiEnabled)

                    SecureField("Paste free Google AI Studio API key", text: $geminiKeyInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .onChange(of: geminiKeyInput) { _, newValue in
                            KeychainHelper.saveGeminiAPIKey(newValue)
                        }

                    HStack {
                        Button {
                            isTestingGemini = true
                            let key = geminiKeyInput
                            Task {
                                let res = await GeminiDictionaryService.testConnection(apiKey: key)
                                await MainActor.run {
                                    isTestingGemini = false
                                    statusBanner = res.message
                                }
                            }
                        } label: {
                            if isTestingGemini {
                                HStack(spacing: 6) {
                                    ProgressView().controlSize(.small)
                                    Text("Testing Gemini...")
                                }
                            } else {
                                Label("Test Gemini Connection", systemImage: "sparkles")
                            }
                        }
                        .disabled(geminiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isTestingGemini)

                        Spacer()

                        if !geminiKeyInput.isEmpty {
                            Button("Clear", role: .destructive) {
                                geminiKeyInput = ""
                                KeychainHelper.deleteGeminiAPIKey()
                                statusBanner = "Removed Gemini API key from Keychain."
                            }
                            .font(.caption)
                        }
                    }
                } header: {
                    Text("AI Egyptian Arabic Spell-Checker (Gemini)")
                } footer: {
                    Text("Get a free personal API key at aistudio.google.com/apikey. Stored securely in your iPhone Keychain—gives native Egyptian Arabic spell-checking, vocalized TTS harakat, and \"Did you mean?\" choices (falls back to offline dictionary if no signal).")
                }

                // MARK: - Quiz Notifications (Multiple Per Day + Quick Bursts)
                Section {
                    Picker("5-Word Quiz Mode", selection: $bindableSettings.quizSprintMode) {
                        ForEach(QuizSprintMode.allCases) { mode in
                            Label(mode.displayName, systemImage: mode.systemImage).tag(mode)
                        }
                    }

                    Picker("Quick Quiz Timer", selection: $bindableSettings.quizTimerSeconds) {
                        ForEach(quizTimerOptions, id: \.self) { secs in
                            Text("\(secs) seconds").tag(secs)
                        }
                    }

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
                        showingSpellCheckSheet = true
                    } label: {
                        Label("Spell-Check All My Words (Egyptian Dictionary)", systemImage: "checkmark.shield.fill")
                    }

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
            .sheet(isPresented: $showingSpellCheckSheet) {
                VaultSpellCheckSheet()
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

// MARK: - Screen Time App Lock Settings Screen

struct AppLockSettingsView: View {
    @Environment(AppSettings.self) private var settings
    @Binding var activeAppLockTarget: AppLockTarget?

    @State private var newAppName = ""
    @State private var copiedNotice: String?

    private let questionOptions = [1, 2, 3, 5]
    private let durationOptions = [5, 10, 15, 30, 60]
    private let passOptions = [0, 1, 2, 3]

    var body: some View {
        @Bindable var bindableSettings = settings

        List {
            Section {
                Toggle("Enable App Lock Quiz", isOn: $bindableSettings.appLockEnabled)

                HStack {
                    Label("Unlocked via Quiz Today", systemImage: "checkmark.shield.fill")
                        .font(.subheadline)
                    Spacer()
                    Text("\(settings.appLockUnlocksToday) (\(settings.appLockTotalUnlocks) total)")
                        .font(.subheadline.monospacedDigit().weight(.bold))
                        .foregroundStyle(settings.colorTheme.accentColor)
                }

                Button {
                    Haptics.tap()
                    let target = settings.lockedApps.first(where: \.isEnabled)?.appName ?? "Instagram"
                    activeAppLockTarget = AppLockTarget(appName: target)
                } label: {
                    Label("Preview Unlock Quiz Now", systemImage: "play.fill")
                        .fontWeight(.semibold)
                }
            } header: {
                Text("Status")
            }

            Section {
                Picker("Words to Unlock", selection: $bindableSettings.appLockQuestionsCount) {
                    ForEach(questionOptions, id: \.self) { count in
                        Text("\(count) \(count == 1 ? "word" : "words")").tag(count)
                    }
                }

                Picker("Unlock Duration", selection: $bindableSettings.appLockUnlockMinutes) {
                    ForEach(durationOptions, id: \.self) { mins in
                        Text("\(mins) minutes").tag(mins)
                    }
                }

                Picker("Quiz Style", selection: $bindableSettings.appLockQuizMode) {
                    ForEach(AppLockQuizMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }

                Picker("Daily Emergency Passes", selection: $bindableSettings.appLockDailyFreePasses) {
                    ForEach(passOptions, id: \.self) { count in
                        Text(count == 0 ? "None (Strict)" : "\(count) / day").tag(count)
                    }
                }

                Toggle("Active Hours Schedule", isOn: $bindableSettings.appLockScheduleEnabled)

                if settings.appLockScheduleEnabled {
                    Picker("Start Hour", selection: $bindableSettings.appLockScheduleStartHour) {
                        ForEach(0..<24, id: \.self) { h in
                            Text(String(format: "%02d:00", h)).tag(h)
                        }
                    }
                    Picker("End Hour", selection: $bindableSettings.appLockScheduleEndHour) {
                        ForEach(0..<24, id: \.self) { h in
                            Text(String(format: "%02d:00", h)).tag(h)
                        }
                    }
                }
            } header: {
                Text("Quiz & Cooldown Customization")
            }

            Section {
                ForEach($bindableSettings.lockedApps) { $rule in
                    HStack(spacing: 12) {
                        Image(systemName: rule.iconName)
                            .foregroundStyle(rule.isEnabled ? settings.colorTheme.accentColor : .secondary)
                            .frame(width: 24)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(rule.appName)
                                .font(.subheadline.weight(.semibold))
                            if rule.isEnabled {
                                Text(rule.isCurrentlyUnlocked ? "Unlocked (\(rule.remainingMinutes)m left)" : "Locked — Quiz required")
                                    .font(.caption2)
                                    .foregroundStyle(rule.isCurrentlyUnlocked ? AppTheme.oliveSage : .secondary)
                            }
                        }

                        Spacer()

                        if rule.isEnabled {
                            Button {
                                let encoded = rule.appName.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? rule.appName
                                UIPasteboard.general.string = "kalam://app-lock?app=\(encoded)"
                                Haptics.tap()
                                copiedNotice = "Copied shortcut URL for \(rule.appName)!"
                            } label: {
                                Image(systemName: "doc.on.doc")
                                    .font(.caption)
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel("Copy Automation URL")
                        }

                        Toggle("", isOn: $rule.isEnabled)
                            .labelsHidden()
                    }
                }
                .onDelete { offsets in
                    settings.lockedApps.remove(atOffsets: offsets)
                }

                HStack {
                    TextField("Add custom app (e.g. Discord)", text: $newAppName)
                    Button("Add") {
                        settings.addCustomLockedApp(name: newAppName)
                        newAppName = ""
                        Haptics.tap()
                    }
                    .disabled(newAppName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                if settings.lockedApps.contains(where: \.isCurrentlyUnlocked) {
                    Button(role: .destructive) {
                        Haptics.tap()
                        settings.relockAllApps()
                        copiedNotice = "All apps re-locked immediately."
                    } label: {
                        Label("Re-lock All Apps Now", systemImage: "lock.fill")
                    }
                }
            } header: {
                Text("Guarded Apps")
            } footer: {
                Text("Tap the copy icon next to any enabled app to copy its direct unlock URL, or use Kalam's built-in \"Check App Lock & Quiz\" action in iOS Shortcuts.")
            }

            if let copiedNotice {
                Section {
                    Text(copiedNotice)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(settings.colorTheme.accentColor)
                }
            }

            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("1. Open Apple's **Shortcuts** app -> tap **Automation** -> **+**.")
                    Text("2. Choose **App** -> pick Instagram / TikTok / etc. -> select **Is Opened** + **Run Immediately**.")
                    Text("3. Add Action 1: search **Kalam** -> **Check App Lock & Quiz** and enter the app name (runs silently in the background).")
                    Text("4. Add Action 2: **If** `Check App Lock & Quiz` **is True** -> **Open URLs** with the copied `kalam://app-lock?app=...` link. Leave **Otherwise** empty.")
                    Text("5. While unlocked (for \(settings.appLockUnlockMinutes) min), Instagram stays open without switching to Kalam!")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.vertical, 4)
            } header: {
                Text("Silent Background iOS Setup (Works with SideStore)")
            }
        }
        .navigationTitle("App Lock & Quiz")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Egyptian Arabic Vault Spell-Check Auditor

struct VaultSpellCheckSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Query(sort: \VocabWord.createdAt, order: .reverse) private var words: [VocabWord]

    @State private var auditItems: [VaultAuditItem] = []
    @State private var onlineSuggestionsByWord: [UUID: [SpellCheckCandidate]] = [:]
    @State private var checkingOnlineWordID: UUID? = nil
    @State private var banner: String?

    private var fixableItems: [VaultAuditItem] {
        auditItems.filter { $0.status == .needsSpellingFix }
    }

    private var unsureItems: [VaultAuditItem] {
        auditItems.filter { $0.status == .unsureOptions }
    }

    private var customItems: [VaultAuditItem] {
        auditItems.filter { $0.status == .customUnverified }
    }

    private var verifiedCount: Int {
        auditItems.filter { $0.status == .verified }.count
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        auditStat(title: "Verified", value: "\(verifiedCount)", color: AppTheme.oliveSage)
                        auditStat(title: "Fixes", value: "\(fixableItems.count)", color: .orange)
                        auditStat(title: "Unsure", value: "\(unsureItems.count)", color: settings.colorTheme.accentColor)
                        auditStat(title: "Custom", value: "\(customItems.count)", color: .secondary)
                    }
                    .padding(.vertical, 4)

                    if !fixableItems.isEmpty {
                        Button {
                            fixAllSuggested()
                        } label: {
                            Label("Fix All \(fixableItems.count) Spelling Issue(s)", systemImage: "wand.and.stars")
                                .fontWeight(.bold)
                        }
                    }
                } header: {
                    Text("Egyptian Arabic Dictionary Check")
                } footer: {
                    Text("Checks all \(words.count) words in your Vault against Kalam's verified Egyptian Arabic lexicon so you're always studying accurate spellings.")
                }

                if let banner {
                    Section {
                        Text(banner)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.oliveSage)
                    }
                }

                if !fixableItems.isEmpty {
                    Section("Suggested Spelling Fixes") {
                        ForEach(fixableItems) { item in
                            if let fix = item.suggestedFix {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("\(item.word.franco) → \(fix.franco)")
                                                .font(.subheadline.weight(.bold))
                                            Text("\(fix.arabicScript) • \(fix.pronunciation)")
                                                .font(.caption)
                                                .foregroundStyle(settings.colorTheme.accentColor)
                                            Text(item.word.meaning)
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Button("Fix") {
                                            applyFix(fix, to: item.word)
                                        }
                                        .buttonStyle(.borderedProminent)
                                        .controlSize(.small)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }

                if !unsureItems.isEmpty {
                    Section("Unsure — Pick the Right Word") {
                        ForEach(unsureItems) { item in
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Saved as: \(item.word.franco) (\(item.word.meaning))")
                                    .font(.subheadline.weight(.bold))

                                ForEach(item.candidates.prefix(3)) { cand in
                                    Button {
                                        applyFix(cand.result, to: item.word)
                                    } label: {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text("\(cand.result.franco) • \(cand.result.arabicScript)")
                                                    .font(.caption.weight(.bold))
                                                    .foregroundStyle(.primary)
                                                Text("\(cand.result.meaning) (\(cand.result.pronunciation))")
                                                    .font(.caption2)
                                                    .foregroundStyle(.secondary)
                                            }
                                            Spacer()
                                            Text("Use")
                                                .font(.caption.weight(.bold))
                                                .foregroundStyle(settings.colorTheme.accentColor)
                                        }
                                        .padding(8)
                                        .background(Color(.tertiarySystemGroupedBackground))
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }

                if !customItems.isEmpty {
                    Section {
                        ForEach(customItems) { item in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.word.franco)
                                            .font(.subheadline.weight(.semibold))
                                        Text("\(item.word.meaning) • \(item.word.arabicScript)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if checkingOnlineWordID == item.word.id {
                                        ProgressView().controlSize(.small)
                                    } else {
                                        Button("Check Online") {
                                            checkCustomWordOnline(item.word)
                                        }
                                        .buttonStyle(.bordered)
                                        .controlSize(.small)
                                    }
                                }

                                if let onlineHits = onlineSuggestionsByWord[item.word.id], !onlineHits.isEmpty {
                                    ForEach(onlineHits.prefix(3)) { cand in
                                        Button {
                                            applyFix(cand.result, to: item.word)
                                        } label: {
                                            HStack {
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text("\(cand.result.franco) • \(cand.result.arabicScript)")
                                                        .font(.caption.weight(.bold))
                                                        .foregroundStyle(.primary)
                                                    Text("\(cand.matchReason) • \(cand.result.pronunciation)")
                                                        .font(.caption2)
                                                        .foregroundStyle(.secondary)
                                                }
                                                Spacer()
                                                Text("Use")
                                                    .font(.caption.weight(.bold))
                                                    .foregroundStyle(settings.colorTheme.accentColor)
                                            }
                                            .padding(8)
                                            .background(Color(.tertiarySystemGroupedBackground))
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    } header: {
                        Text("Custom Words (Not in Offline Dictionary)")
                    } footer: {
                        Text("Tap \"Check Online\" next to any custom word to verify it against live Egyptian Arabic (arz) & Wiktionary dictionaries.")
                    }
                }

                if fixableItems.isEmpty && unsureItems.isEmpty {
                    Section {
                        Label("Every matched word in your Vault has verified Egyptian Arabic spelling!", systemImage: "checkmark.seal.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.oliveSage)
                    }
                }
            }
            .navigationTitle("Spell-Check Vault")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                runAudit()
            }
        }
    }

    private func auditStat(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.headline.weight(.bold))
                .foregroundStyle(color)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func runAudit() {
        auditItems = words.map { WordAutoCompleter.auditWord($0) }
    }

    private func checkCustomWordOnline(_ word: VocabWord) {
        checkingOnlineWordID = word.id
        let sound = word.franco
        let meaning = word.meaning
        let wordID = word.id
        let useGemini = settings.geminiEnabled && KeychainHelper.hasGeminiAPIKey
        Task {
            var hits: [SpellCheckCandidate] = []
            if useGemini, let gem = await GeminiDictionaryService.checkEgyptianArabic(soundInput: sound, meaningInput: meaning) {
                hits = [SpellCheckCandidate(result: gem.outcome.primary, matchReason: "✨ Gemini Egyptian Arabic", score: 0.98)] + gem.outcome.candidates
            } else {
                hits = await WordAutoCompleter.lookupOnline(soundInput: sound, meaningInput: meaning)
            }
            await MainActor.run {
                checkingOnlineWordID = nil
                onlineSuggestionsByWord[wordID] = hits
                if hits.isEmpty {
                    banner = "No online Egyptian Arabic match found for \"\(sound)\"."
                }
            }
        }
    }

    private func applyFix(_ fix: AutoCompleteResult, to word: VocabWord) {
        Haptics.success()
        word.franco = fix.franco
        word.pronunciation = fix.pronunciation
        word.arabicScript = fix.arabicScript
        if !fix.counterpartFranco.isEmpty && !word.hasCounterpart {
            word.counterpartFranco = fix.counterpartFranco
            word.counterpartPronunciation = fix.counterpartPronunciation
            word.counterpartArabicScript = fix.counterpartArabicScript
        }
        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()
        banner = "Updated to verified Egyptian spelling: \(fix.franco) (\(fix.arabicScript))."
        runAudit()
    }

    private func fixAllSuggested() {
        var count = 0
        for item in fixableItems {
            if let fix = item.suggestedFix {
                item.word.franco = fix.franco
                item.word.pronunciation = fix.pronunciation
                item.word.arabicScript = fix.arabicScript
                if !fix.counterpartFranco.isEmpty && !item.word.hasCounterpart {
                    item.word.counterpartFranco = fix.counterpartFranco
                    item.word.counterpartPronunciation = fix.counterpartPronunciation
                    item.word.counterpartArabicScript = fix.counterpartArabicScript
                }
                count += 1
            }
        }
        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()
        Haptics.success()
        banner = "Fixed \(count) word(s) to verified Egyptian Arabic spelling!"
        runAudit()
    }
}
