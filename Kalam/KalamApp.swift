import SwiftData
import SwiftUI
import WidgetKit

struct AppLockTarget: Identifiable, Hashable {
    let id = UUID()
    let appName: String
}

struct QuizSprintLaunch: Identifiable, Hashable {
    let id = UUID()
    let seedWordID: UUID?
    let mode: QuizSprintMode
}

@main
struct KalamApp: App {
    @Environment(\.scenePhase) private var scenePhase
    let modelContainer: ModelContainer
    @State private var audioManager = AudioManager()
    @State private var settings = AppSettings()

    @State private var quickAddSheetPresented = false
    @State private var quickAddAutoRecord = false
    @State private var deepLinkedWordID: UUID?
    @State private var deepLinkedTab: Int?
    @State private var activeAppLockTarget: AppLockTarget?
    @State private var activeQuizSprint: QuizSprintLaunch?

    init() {
        let container = AppGroup.makeModelContainer()
        self.modelContainer = container
        SeedData.seedIfNeeded(in: container.mainContext)
        DialogueSeedData.seedIfNeeded(in: container.mainContext)
        NotificationManager.shared.configure(modelContainer: container)
    }

    var body: some Scene {
        WindowGroup {
            MainTabView(
                showingQuickAdd: $quickAddSheetPresented,
                quickAddAutoRecord: $quickAddAutoRecord,
                deepLinkedWordID: $deepLinkedWordID,
                deepLinkedTab: $deepLinkedTab,
                activeAppLockTarget: $activeAppLockTarget,
                activeQuizSprint: $activeQuizSprint
            )
            .environment(audioManager)
            .environment(settings)
            .tint(settings.colorTheme.accentColor)
            .preferredColorScheme(settings.appearanceMode.colorScheme)
            .onOpenURL { url in
                handleDeepLink(url)
            }
            .onAppear {
                NotificationManager.shared.onOpenWordID = { uuid in
                    // Tapping a Quiz Notification launches a 5-Word Quiz Sprint starting with that word!
                    activeQuizSprint = QuizSprintLaunch(seedWordID: uuid, mode: settings.quizSprintMode)
                }
                consumePendingShortcutAction()
                settings.refreshDayBoundaryIfNeeded()
                let decayedOnLaunch = VocabWord.applyMasteryDecayIfNeeded(
                    in: modelContainer.mainContext,
                    decayDays: settings.masteryDecayDays
                )
                if decayedOnLaunch > 0 {
                    WidgetCenter.shared.reloadAllTimelines()
                } else {
                    WidgetCenter.shared.reloadAllTimelines()
                }
                #if DEBUG
                let args = ProcessInfo.processInfo.arguments
                if args.contains("-kalam-purple-dark") {
                    settings.appearanceMode = .dark
                    settings.colorTheme = .alexandriaTwilight
                }
                if let idx = args.firstIndex(of: "-kalam-screen"), idx + 1 < args.count {
                    switch args[idx + 1] {
                    case "practice":
                        deepLinkedTab = 1
                    case "cards":
                        deepLinkedTab = 2
                    case "settings":
                        deepLinkedTab = 3
                    case "quick-add":
                        quickAddSheetPresented = true
                    case "app-lock":
                        activeAppLockTarget = AppLockTarget(appName: "Instagram")
                    default:
                        break
                    }
                }
                #endif
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    consumePendingShortcutAction()
                    settings.refreshDayBoundaryIfNeeded()
                    let decayed = VocabWord.applyMasteryDecayIfNeeded(
                        in: modelContainer.mainContext,
                        decayDays: settings.masteryDecayDays
                    )
                    if decayed > 0 {
                        WidgetCenter.shared.reloadAllTimelines()
                    }
                    #if DEBUG
                    if ProcessInfo.processInfo.arguments.contains("-kalam-screen") { return }
                    #endif
                    topUpNotificationsIfEnabled()
                }
            }
        }
        .modelContainer(modelContainer)
    }

    private func topUpNotificationsIfEnabled() {
        Task {
            _ = await NotificationManager.shared.rescheduleStreakReminder(
                enabled: settings.streakReminderEnabled,
                hour: settings.streakReminderHour,
                minute: settings.streakReminderMinute,
                currentStreak: settings.currentStreak,
                goalMetToday: settings.isGoalMetToday,
                remainingToday: settings.remainingForDailyGoal
            )
            if settings.dailyQuizEnabled {
                let words = (try? modelContainer.mainContext.fetch(FetchDescriptor<VocabWord>())) ?? []
                _ = await NotificationManager.shared.rescheduleDailyQuiz(
                    enabled: true,
                    perDay: settings.dailyQuizPerDay,
                    startHour: settings.dailyQuizHour,
                    startMinute: settings.dailyQuizMinute,
                    endHour: settings.dailyQuizEndHour,
                    endMinute: settings.dailyQuizEndMinute,
                    words: words
                )
            }
        }
    }

    private func consumePendingShortcutAction() {
        let defaults = AppGroup.sharedDefaults

        if let pendingApp = defaults.string(forKey: AppLockStore.pendingAppKey), !pendingApp.isEmpty {
            defaults.removeObject(forKey: AppLockStore.pendingAppKey)
            if AppLockStore.needsQuiz(for: pendingApp) {
                activeAppLockTarget = AppLockTarget(appName: pendingApp)
            }
        }

        guard let action = defaults.string(forKey: QuickAddLaunchKey.pendingAction) else { return }
        defaults.removeObject(forKey: QuickAddLaunchKey.pendingAction)

        switch action {
        case "add":
            quickAddAutoRecord = false
            quickAddSheetPresented = true
        case "record":
            quickAddAutoRecord = true
            quickAddSheetPresented = true
        default:
            break
        }
    }

    private func handleDeepLink(_ url: URL) {
        guard url.scheme?.lowercased() == "kalam" else { return }
        let host = url.host?.lowercased() ?? ""
        switch host {
        case "quick-add":
            let comps = URLComponents(url: url, resolvingAgainstBaseURL: false)
            let recordFlag = comps?.queryItems?.first(where: { $0.name == "record" })?.value == "1"
            quickAddAutoRecord = recordFlag
            quickAddSheetPresented = true
        case "word":
            let idStr = url.pathComponents.dropFirst().first
                ?? URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "id" })?.value
            if let idStr, let uuid = UUID(uuidString: idStr) {
                deepLinkedWordID = uuid
            }
        case "practice":
            deepLinkedTab = 1
        case "app-lock", "applock":
            let comps = URLComponents(url: url, resolvingAgainstBaseURL: false)
            let appName = comps?.queryItems?.first(where: { $0.name == "app" })?.value
                ?? url.pathComponents.dropFirst().first
                ?? "Locked App"
            if AppLockStore.needsQuiz(for: appName) {
                activeAppLockTarget = AppLockTarget(appName: appName)
            }
        default:
            break
        }
    }
}
