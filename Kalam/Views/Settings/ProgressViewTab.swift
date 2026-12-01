import SwiftData
import SwiftUI
import WidgetKit

// MARK: - Root Settings Hub

struct ProgressViewTab: View {
    @Environment(AppSettings.self) private var settings
    @Query private var words: [VocabWord]

    @Binding var activeAppLockTarget: AppLockTarget?

    private var masteredCount: Int {
        words.filter(\.isMastered).count
    }

    private var seenLearningCount: Int {
        words.filter { !$0.isMastered && $0.timesReviewed > 0 }.count
    }

    private var masteryPercent: Double {
        guard !words.isEmpty else { return 0 }
        return Double(masteredCount) / Double(words.count)
    }

    var body: some View {
        NavigationStack {
            List {
                // Compact Summary Card
                Section {
                    VStack(spacing: 14) {
                        HStack(alignment: .center) {
                            HStack(spacing: 10) {
                                Image(systemName: "flame.fill")
                                    .font(.system(size: 32))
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
                            VStack(alignment: .trailing, spacing: 4) {
                                HStack(spacing: 4) {
                                    ForEach(0..<3, id: \.self) { index in
                                        Image(systemName: index < settings.dailyHearts ? "heart.fill" : "heart")
                                            .font(.caption)
                                            .foregroundStyle(index < settings.dailyHearts ? Color(red: 1.0, green: 0.42, blue: 0.42) : .white.opacity(0.32))
                                    }
                                }
                                Text("\(masteredCount)/\(words.count) mastered")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.84))
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(
                                    settings.isGoalMetToday
                                        ? "Today's Goal Complete"
                                        : "Words \(settings.todayReviewsCount)/\(settings.dailyStreakGoal) • Quizzes \(settings.todayQuizzesCount)/\(settings.dailyQuizGoal)"
                                )
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.92))
                                Spacer()
                                Text("\(Int(settings.dailyGoalProgress * 100))%")
                                    .font(.caption.monospacedDigit().weight(.bold))
                                    .foregroundStyle(settings.colorTheme.highlightGold)
                            }
                            ProgressView(value: settings.dailyGoalProgress)
                                .tint(settings.isGoalMetToday ? AppTheme.oliveSage : Color.orange)
                                .scaleEffect(y: 1.25)
                        }

                        HStack(spacing: 10) {
                            SummaryMetric(title: "Mastery", value: "\(Int(masteryPercent * 100))%")
                            SummaryMetric(title: "Learning", value: "\(seenLearningCount)")
                            SummaryMetric(title: "Freezes", value: "\(settings.streakFreezeCount)")
                        }
                    }
                    .padding(18)
                    .background(settings.colorTheme.cardGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 6, trailing: 16))
                    .listRowBackground(Color.clear)
                }

                // Group 1: Personalize & Study
                Section("Personalize & Study") {
                    NavigationLink {
                        AppearanceSettingsView()
                    } label: {
                        SettingsRowLabel(
                            title: "Appearance & Icons",
                            subtitle: "\(settings.colorTheme.displayName) • \(settings.appearanceMode.displayName) • \(settings.selectedAppIcon.displayName)",
                            icon: "paintbrush.fill",
                            tint: settings.colorTheme.accentColor
                        )
                    }

                    NavigationLink {
                        StudySettingsView()
                    } label: {
                        SettingsRowLabel(
                            title: "Study & Quizzes",
                            subtitle: "\(settings.quizSprintMode.displayName) • Decay after \(settings.masteryDecayDays)d",
                            icon: "rectangle.portrait.on.rectangle.portrait.fill",
                            tint: AppTheme.oliveSage
                        )
                    }
                }

                // Group 2: Habits & Focus
                Section("Habits & Focus") {
                    NavigationLink {
                        NotificationsSettingsView()
                    } label: {
                        SettingsRowLabel(
                            title: "Streaks & Notifications",
                            subtitle: "Goal \(settings.dailyStreakGoal) words + \(settings.dailyQuizGoal) quizzes/day",
                            icon: "bell.badge.fill",
                            tint: .orange
                        )
                    }

                    NavigationLink {
                        AppLockSettingsView(activeAppLockTarget: $activeAppLockTarget)
                    } label: {
                        let activeCount = settings.lockedApps.filter(\.isEnabled).count
                        SettingsRowLabel(
                            title: "App Lock & Focus",
                            subtitle: settings.appLockEnabled
                                ? "\(activeCount) apps • \(settings.appLockQuestionsCount) words -> \(settings.appLockUnlockMinutes)m"
                                : "Off — tap to configure",
                            icon: "lock.shield.fill",
                            tint: .indigo
                        )
                    }
                }

                // Group 3: Tools & Data
                Section("Tools & Data") {
                    NavigationLink {
                        AIDictionarySettingsView()
                    } label: {
                        SettingsRowLabel(
                            title: "AI & Dictionary",
                            subtitle: KeychainHelper.hasGeminiAPIKey && settings.geminiEnabled
                                ? "Gemini AI connected • Spell-Check & 2-3-7"
                                : "Offline dictionary • Spell-Check & 2-3-7",
                            icon: "sparkles",
                            tint: .purple
                        )
                    }

                    NavigationLink {
                        DataSettingsView()
                    } label: {
                        SettingsRowLabel(
                            title: "Data & Widgets",
                            subtitle: "\(words.count) words • Category stats & JSON backup",
                            icon: "externaldrive.fill",
                            tint: .teal
                        )
                    }
                }
            }
            .navigationTitle("Settings")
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
                ToolbarItem(placement: .topBarTrailing) {
                    DailyHeartsToolbarBadge(hearts: settings.dailyHearts)
                }
            }
        }
    }
}

private struct SettingsRowLabel: View {
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(tint)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - 1. Appearance & Icons

struct AppearanceSettingsView: View {
    @Environment(AppSettings.self) private var settings
    @State private var statusBanner: String?

    var body: some View {
        @Bindable var bindableSettings = settings

        List {
            Section("Color Theme") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(KalamColorTheme.allCases) { theme in
                            let unlocked = theme.isUnlocked(longestStreak: settings.longestStreak, totalXP: settings.totalXP)
                            let selected = settings.colorTheme == theme
                            Button {
                                Haptics.tap()
                                if unlocked {
                                    settings.colorTheme = theme
                                    statusBanner = nil
                                } else {
                                    statusBanner = "\(theme.displayName) unlocks at \(theme.unlockDescription)."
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
                                        statusBanner = "App icon switched to \(icon.displayName)."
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
                Text("Custom App Icons")
            } footer: {
                Text("Keep up your streak or earn XP from flashcards and quizzes to unlock custom Home Screen icons and themes.")
            }

            if let statusBanner {
                Section {
                    Text(statusBanner)
                        .font(.footnote)
                        .foregroundStyle(settings.colorTheme.accentColor)
                }
            }
        }
        .navigationTitle("Appearance & Icons")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 2. Study & Quizzes

struct StudySettingsView: View {
    @Environment(AppSettings.self) private var settings

    @State private var showingSpeakingBeta = false

    private let quizTimerOptions = [30, 45, 60, 90]
    private let decayDayOptions = [7, 14, 30]

    var body: some View {
        @Bindable var bindableSettings = settings

        List {
            Section {
                Picker("Max Decay Window", selection: $bindableSettings.masteryDecayDays) {
                    ForEach(decayDayOptions, id: \.self) { days in
                        Text("\(days) days").tag(days)
                    }
                }
            } header: {
                Text("FSRS Spaced Repetition & Retention")
            } footer: {
                Text("Powered by FSRS (Free Spaced Repetition Scheduler). Every word tracks Stability, Difficulty, and live Retrievability. Recalling a word 3 times promotes it to Mastered; if its estimated retention drops below 85% or exceeds \(settings.masteryDecayDays) days without review, it automatically returns to Learning.")
            }

            Section {
                Toggle("Enable Speaking Tests (Beta)", isOn: $bindableSettings.speakingTestBetaEnabled)

                Button {
                    Haptics.tap()
                    showingSpeakingBeta = true
                } label: {
                    Label("Try Speaking Test Now (Beta)", systemImage: "waveform.badge.mic")
                        .fontWeight(.semibold)
                }
            } header: {
                Text("Beta Lab")
            } footer: {
                Text("Practice speaking Egyptian Arabic aloud using Apple's built-in ar-EG speech recognition. Enabling this also adds a quick Speaking Test mic button to the Practice tab.")
            }

            Section("5-Word Quiz Sprint") {
                Picker("Quiz Mode", selection: $bindableSettings.quizSprintMode) {
                    ForEach(QuizSprintMode.allCases) { mode in
                        Label(mode.displayName, systemImage: mode.systemImage).tag(mode)
                    }
                }

                Picker("Quiz Timer", selection: $bindableSettings.quizTimerSeconds) {
                    ForEach(quizTimerOptions, id: \.self) { secs in
                        Text("\(secs) seconds").tag(secs)
                    }
                }
            }

            Section("Flashcards & Haptics") {
                Toggle("Show Arabic Script on Card Front", isOn: $bindableSettings.showArabicOnFront)
                Toggle("Show Pronunciation on Card Front", isOn: $bindableSettings.showPronunciationOnFront)
                Toggle("Haptic Feedback on Swipes & Taps", isOn: $bindableSettings.hapticsEnabled)
            }

            Section("Widgets") {
                Toggle("Show Arabic Script on Widgets", isOn: $bindableSettings.widgetShowArabic)
                Toggle("Show Pronunciation on Widgets", isOn: $bindableSettings.widgetShowPronunciation)
            }
        }
        .navigationTitle("Study & Quizzes")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingSpeakingBeta) {
            SpeakingTestBetaView()
        }
    }
}

// MARK: - 3. Streaks & Notifications

struct NotificationsSettingsView: View {
    @Environment(AppSettings.self) private var settings
    @Query private var words: [VocabWord]

    @State private var queuedNotificationCount = 0
    @State private var statusBanner: String?

    private let frequencyOptions = [1, 2, 3, 4, 6, 8, 12]
    private let dailyGoalOptions = [5, 10, 15, 20, 30, 50]
    private let dailyQuizGoalOptions = [1, 3, 5, 8, 10, 12]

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

        List {
            Section {
                Picker("Daily Word Goal", selection: $bindableSettings.dailyStreakGoal) {
                    ForEach(dailyGoalOptions, id: \.self) { goal in
                        Text("\(goal) words / day").tag(goal)
                    }
                }

                Picker("Daily Quiz Goal", selection: $bindableSettings.dailyQuizGoal) {
                    ForEach(dailyQuizGoalOptions, id: \.self) { goal in
                        Text("\(goal) quizzes / day").tag(goal)
                    }
                }

                HStack {
                    Label("Today's Progress", systemImage: "chart.bar.fill")
                    Spacer()
                    Text("\(settings.todayReviewsCount)/\(settings.dailyStreakGoal) words • \(settings.todayQuizzesCount)/\(settings.dailyQuizGoal) quizzes")
                        .font(.caption.monospacedDigit().weight(.bold))
                        .foregroundStyle(settings.colorTheme.accentColor)
                }

                HStack {
                    Label("Daily Hearts", systemImage: "heart.fill")
                        .foregroundStyle(.primary)
                    Spacer()
                    HStack(spacing: 4) {
                        ForEach(0..<3, id: \.self) { index in
                            Image(systemName: index < settings.dailyHearts ? "heart.fill" : "heart")
                                .font(.caption)
                                .foregroundStyle(index < settings.dailyHearts ? .red : .secondary.opacity(0.4))
                        }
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
                Text("Daily Goal & Hearts")
            } footer: {
                Text("Complete both \(settings.dailyStreakGoal) word reviews and \(settings.dailyQuizGoal) quizzes each day to extend your streak and protect your 3 Daily Hearts. Missing your daily goal deducts 1 Heart; hitting 0 Hearts releases 1 random collected Animal Card and resets Hearts to 3.")
            }

            Section {
                Toggle("Scheduled Quiz Notifications", isOn: $bindableSettings.dailyQuizEnabled)
                    .onChange(of: settings.dailyQuizEnabled) { _, _ in
                        rescheduleNotifications()
                    }

                if settings.dailyQuizEnabled {
                    Picker("Quizzes Per Day", selection: $bindableSettings.dailyQuizPerDay) {
                        ForEach(frequencyOptions, id: \.self) { count in
                            Text("\(count)x / day").tag(count)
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
            } header: {
                Text("Scheduled Quiz Notifications")
            } footer: {
                Text("Schedule up to 12 quizzes per day evenly spaced across your active hours. Long-press any notification to reveal or mark mastered.")
            }

            Section("Instant Quiz Bursts") {
                Button {
                    Haptics.tap()
                    Task {
                        let ok = await NotificationManager.shared.sendTestNotification(words: words)
                        queuedNotificationCount = await NotificationManager.shared.pendingQuizCount()
                        statusBanner = ok
                            ? "1 quiz coming in 5 seconds."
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
                            ? "Queued \(res.sent) rapid quizzes (starting in 5s, then every 1 min)."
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
                            ? "Queued \(res.sent) quizzes spaced every 15 minutes."
                            : "Enable notifications for Kalam in iOS Settings first."
                    }
                } label: {
                    Label("Send 5 Quizzes (15m apart)", systemImage: "sparkles.rectangle.stack.fill")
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
        .navigationTitle("Streaks & Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            queuedNotificationCount = await NotificationManager.shared.pendingQuizCount()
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
                    ? "Scheduled \(settings.dailyQuizPerDay)x/day (\(result.scheduledCount) upcoming quizzes queued)."
                    : "Notification permission denied. Enable it in iOS Settings."
            } else {
                statusBanner = "Scheduled quiz notifications turned off."
            }
        }
    }
}

// MARK: - 4. AI & Dictionary

struct AIDictionarySettingsView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(AudioManager.self) private var audioManager

    @State private var geminiKeyInput = KeychainHelper.loadGeminiAPIKey()
    @State private var isTestingGemini = false
    @State private var statusBanner: String?
    @State private var showingCheatSheet = false
    @State private var showingSpellCheckSheet = false
    @State private var cachedClipsCount = 0

    private let neuralVoiceOptions = ["Kore", "Puck", "Fenrir", "Aoede", "Charon"]

    var body: some View {
        @Bindable var bindableSettings = settings

        List {
            Section {
                Toggle("Use Gemini Neural Egyptian Voice", isOn: $bindableSettings.geminiTTSEnabled)

                Picker("Neural Voice", selection: $bindableSettings.geminiTTSVoice) {
                    ForEach(neuralVoiceOptions, id: \.self) { voice in
                        Text(voice).tag(voice)
                    }
                }

                HStack {
                    Text("Active Voice Engine")
                    Spacer()
                    Text(audioManager.activeArabicVoiceName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                HStack {
                    Text("Cached Offline Egyptian Clips")
                    Spacer()
                    Text("\(cachedClipsCount)")
                        .font(.caption.monospacedDigit().weight(.bold))
                        .foregroundStyle(settings.colorTheme.accentColor)
                }

                if cachedClipsCount > 0 {
                    Button(role: .destructive) {
                        audioManager.clearEgyptianTTSCache()
                        cachedClipsCount = audioManager.cachedEgyptianTTSCount
                        statusBanner = "Cleared cached Egyptian Arabic voice clips."
                    } label: {
                        Label("Clear Voice Cache", systemImage: "trash")
                    }
                }
            } header: {
                Text("Authentic Egyptian Arabic Voice (TTS)")
            } footer: {
                Text("Uses Gemini 3.8 Flash TTS with your free API key to speak authentic Cairene Egyptian Arabic (hard G for ج, glottal stop for ق) and caches each clip locally for instant offline playback. Falls back to phonetic on-device Arabic when offline.")
            }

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
                Text("Get a free personal API key at aistudio.google.com/apikey. Stored securely in your iPhone Keychain for native Egyptian Arabic spell-checking, vocalized TTS harakat, and Did you mean suggestions.")
            }

            Section("Dictionary & Reference") {
                Button {
                    Haptics.tap()
                    showingSpellCheckSheet = true
                } label: {
                    Label("Spell-Check All My Words", systemImage: "checkmark.shield.fill")
                }

                Button {
                    Haptics.tap()
                    showingCheatSheet = true
                } label: {
                    Label("Franco-Arabic (2-3-7) Cheat Sheet", systemImage: "character.book.closed.fill")
                }
            }

            Section("Shortcuts & Action Button") {
                VStack(alignment: .leading, spacing: 6) {
                    Label("1-Tap Action Button / Control Center", systemImage: "bolt.circle.fill")
                        .font(.subheadline.weight(.semibold))
                    Text("Open iOS Shortcuts -> pick Kalam -> \"Quick Add Arabic Word\" or \"Record Arabic Word\", or add the Kalam button directly to your Control Center.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            if let statusBanner {
                Section {
                    Text(statusBanner)
                        .font(.footnote)
                        .foregroundStyle(settings.colorTheme.accentColor)
                }
            }
        }
        .navigationTitle("AI & Dictionary")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            cachedClipsCount = audioManager.cachedEgyptianTTSCount
        }
        .sheet(isPresented: $showingCheatSheet) {
            FrancoCheatSheetView()
        }
        .sheet(isPresented: $showingSpellCheckSheet) {
            VaultSpellCheckSheet()
        }
    }
}

// MARK: - 5. Data & Widgets

struct DataSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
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

    var body: some View {
        List {
            Section("Vault Summary") {
                HStack {
                    Label("Total Words", systemImage: "books.vertical.fill")
                    Spacer()
                    Text("\(words.count)")
                        .font(.subheadline.monospacedDigit().weight(.bold))
                }
                HStack {
                    Label("Mastered", systemImage: "checkmark.seal.fill")
                    Spacer()
                    Text("\(masteredCount)")
                        .font(.subheadline.monospacedDigit().weight(.bold))
                        .foregroundStyle(AppTheme.oliveSage)
                }
                HStack {
                    Label("Custom Voice Recordings", systemImage: "mic.fill")
                    Spacer()
                    Text("\(audioCount)")
                        .font(.subheadline.monospacedDigit().weight(.bold))
                }
                HStack {
                    Label("Total Reviews", systemImage: "arrow.triangle.2.circlepath")
                    Spacer()
                    Text("\(totalReviews)")
                        .font(.subheadline.monospacedDigit().weight(.bold))
                }
            }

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
        .navigationTitle("Data & Widgets")
        .navigationBarTitleDisplayMode(.inline)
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

// MARK: - 6. Screen Time App Lock Settings Screen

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
                                copiedNotice = "Copied shortcut URL for \(rule.appName)."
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
                    Text("5. While unlocked (for \(settings.appLockUnlockMinutes) min), Instagram stays open without switching to Kalam.")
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
                                            Text("\(item.word.franco) -> \(fix.franco)")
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
                        Label("Every matched word in your Vault has verified Egyptian Arabic spelling.", systemImage: "checkmark.seal.fill")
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
                hits = [SpellCheckCandidate(result: gem.outcome.primary, matchReason: "Gemini Egyptian Arabic", score: 0.98)] + gem.outcome.candidates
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
        banner = "Fixed \(count) word(s) to verified Egyptian Arabic spelling."
        runAudit()
    }
}

// MARK: - Egyptian Arabic Speaking Test (Beta)

struct SpeakingTestBetaView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Environment(AudioManager.self) private var audioManager
    @Query private var allWords: [VocabWord]

    @State private var speechManager = SpeechTestManager()
    @State private var sessionWords: [VocabWord] = []
    @State private var currentIndex = 0
    @State private var recallMode = false // false = Read Aloud, true = English-Only Recall
    @State private var evaluation: SpeakingTestEvaluation?
    @State private var passedCount = 0
    @State private var finished = false

    private var currentWord: VocabWord? {
        guard currentIndex >= 0 && currentIndex < sessionWords.count else { return nil }
        return sessionWords[currentIndex]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                settings.colorTheme.cardGradient
                    .ignoresSafeArea()

                if finished {
                    summaryView
                } else if let word = currentWord {
                    practiceView(for: word)
                } else {
                    ProgressView()
                        .tint(.white)
                }
            }
            .navigationTitle("Speaking Test (Beta)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        speechManager.stopListening()
                        audioManager.stopAllAudio()
                        dismiss()
                    }
                    .foregroundStyle(.white)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.tap()
                        recallMode.toggle()
                    } label: {
                        Text(recallMode ? "Recall Mode" : "Read Aloud")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(.white.opacity(0.18))
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                }
            }
            .onAppear {
                if sessionWords.isEmpty {
                    startSession()
                }
            }
            .onDisappear {
                speechManager.stopListening()
                audioManager.stopAllAudio()
            }
        }
    }

    private func practiceView(for word: VocabWord) -> some View {
        VStack(spacing: 18) {
            HStack {
                Text("Word \(currentIndex + 1) of \(sessionWords.count)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                Text("Locale: \(speechManager.activeRecognizerLocale)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.7))
            }
            .padding(.horizontal)

            // Prompt Card
            VStack(spacing: 10) {
                Text(recallMode ? "SAY THIS IN EGYPTIAN ARABIC" : "READ ALOUD IN EGYPTIAN ARABIC")
                    .font(.caption2.weight(.heavy))
                    .foregroundStyle(settings.colorTheme.highlightGold)

                Text(word.meaning)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                if !recallMode || evaluation != nil {
                    if !word.arabicScript.isEmpty {
                        Text(word.arabicScript)
                            .font(.system(size: 32, weight: .bold))
                            .foregroundStyle(.white)
                            .environment(\.layoutDirection, .rightToLeft)
                    }
                    Text(word.franco)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(settings.colorTheme.highlightGold)
                    if !word.pronunciation.isEmpty {
                        Text(word.pronunciation)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(.black.opacity(0.22))
                            .clipShape(Capsule())
                    }
                }

                Button {
                    Haptics.tap()
                    audioManager.speakArabic(
                        arabicScript: word.arabicScript,
                        franco: word.franco,
                        vocalizedArabic: word.vocalizedArabicScript,
                        key: "speak-beta-\(word.id.uuidString)"
                    )
                } label: {
                    Label("Hear Egyptian Pronunciation", systemImage: "speaker.wave.2.fill")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(.white.opacity(0.18))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .padding(22)
            .frame(maxWidth: .infinity)
            .background(.white.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal)

            // Live transcript / feedback box
            VStack(spacing: 8) {
                if let error = speechManager.statusError {
                    Text(error)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.yellow)
                        .multilineTextAlignment(.center)
                } else if let eval = evaluation {
                    HStack(spacing: 6) {
                        Image(systemName: eval.passed ? "checkmark.circle.fill" : "arrow.counterclockwise.circle.fill")
                            .foregroundStyle(eval.passed ? Color(red: 0.45, green: 0.88, blue: 0.56) : .orange)
                        Text(eval.passed ? "Great pronunciation! (\(eval.similarityPercent)% match)" : "Almost! (\(eval.similarityPercent)% match) — try again or continue")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                    }
                    if !eval.heardTranscript.isEmpty {
                        Text("Heard: \(eval.heardTranscript)")
                            .font(.headline)
                            .foregroundStyle(settings.colorTheme.highlightGold)
                            .environment(\.layoutDirection, .rightToLeft)
                    }
                } else if speechManager.isListening {
                    Text(speechManager.liveTranscript.isEmpty ? "Listening in Egyptian Arabic..." : speechManager.liveTranscript)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                } else {
                    Text("Tap the microphone, speak the phrase, then tap Stop to grade.")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.78))
                        .multilineTextAlignment(.center)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 74)
            .background(.black.opacity(0.22))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .padding(.horizontal)

            Spacer(minLength: 4)

            // Mic button
            Button {
                Haptics.tap()
                if speechManager.isListening {
                    let transcript = speechManager.liveTranscript
                    speechManager.stopListening()
                    gradeTranscript(transcript, for: word)
                } else {
                    audioManager.stopAllAudio()
                    evaluation = nil
                    Task {
                        await speechManager.startListening()
                    }
                }
            } label: {
                VStack(spacing: 6) {
                    Image(systemName: speechManager.isListening ? "stop.circle.fill" : "mic.circle.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(speechManager.isListening ? Color.red : settings.colorTheme.highlightGold)
                    Text(speechManager.isListening ? "Tap to Stop & Grade" : "Tap to Speak")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                }
            }
            .buttonStyle(.plain)

            // Next / Skip controls
            HStack(spacing: 12) {
                Button {
                    advanceWord()
                } label: {
                    Text(evaluation == nil ? "Skip" : "Next Word")
                        .font(.headline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(.white)
                        .foregroundStyle(settings.colorTheme.secondaryAccent)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 12)
        }
        .padding(.top, 10)
    }

    private var summaryView: some View {
        VStack(spacing: 18) {
            Image(systemName: "waveform.badge.mic")
                .font(.system(size: 56))
                .foregroundStyle(settings.colorTheme.highlightGold)

            Text("Speaking Test Complete")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)

            Text("You passed \(passedCount) of \(sessionWords.count) spoken phrases (+25 XP & +1 Quiz toward today's goal).")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.86))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            Button {
                Haptics.tap()
                startSession()
            } label: {
                Text("Practice 5 More Words")
                    .font(.headline.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(.white)
                    .foregroundStyle(settings.colorTheme.secondaryAccent)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .padding(.horizontal, 24)

            Button("Done") {
                dismiss()
            }
            .foregroundStyle(.white.opacity(0.85))
        }
    }

    private func startSession() {
        speechManager.stopListening()
        finished = false
        currentIndex = 0
        passedCount = 0
        evaluation = nil

        let pool = allWords.filter { !$0.arabicScript.isEmpty }
        var remaining = pool
        var picked: [VocabWord] = []
        while picked.count < min(5, pool.count), !remaining.isEmpty {
            if let next = VocabWord.pickWeightedWord(from: remaining) {
                picked.append(next)
                remaining.removeAll { $0.id == next.id }
            } else {
                break
            }
        }
        sessionWords = picked
    }

    private func gradeTranscript(_ transcript: String, for word: VocabWord) {
        let result = SpeechTestManager.evaluate(transcript: transcript, against: word)
        evaluation = result
        if result.passed {
            Haptics.success()
            passedCount += 1
            _ = word.markCorrectInQuiz()
            try? modelContext.save()
            settings.recordPracticeActivity(xp: 15, countsTowardGoal: true)
        } else {
            Haptics.learning()
        }
    }

    private func advanceWord() {
        speechManager.stopListening()
        evaluation = nil
        if currentIndex + 1 < sessionWords.count {
            currentIndex += 1
        } else {
            settings.recordQuizCompleted(xp: 25)
            finished = true
        }
    }
}
