import SwiftData
import SwiftUI
import WidgetKit

@main
struct KalamApp: App {
    @Environment(\.scenePhase) private var scenePhase
    let modelContainer: ModelContainer
    @State private var audioManager = AudioManager()
    @State private var settings = AppSettings()

    @State private var quickAddSheetPresented = false
    @State private var quickAddAutoRecord = false
    @State private var deepLinkedWordID: UUID?

    init() {
        let container = AppGroup.makeModelContainer()
        self.modelContainer = container
        SeedData.seedIfNeeded(in: container.mainContext)
        DialogueSeedData.seedIfNeeded(in: container.mainContext)
        NotificationManager.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            MainTabView(
                showingQuickAdd: $quickAddSheetPresented,
                quickAddAutoRecord: $quickAddAutoRecord,
                deepLinkedWordID: $deepLinkedWordID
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
                        deepLinkedWordID = uuid
                    }
                    consumePendingShortcutAction()
                    WidgetCenter.shared.reloadAllTimelines()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        consumePendingShortcutAction()
                        settings.refreshDayBoundaryIfNeeded()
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
        switch url.host?.lowercased() {
        case "quick-add":
            let comps = URLComponents(url: url, resolvingAgainstBaseURL: false)
            let recordFlag = comps?.queryItems?.first(where: { $0.name == "record" })?.value == "1"
            quickAddAutoRecord = recordFlag
            quickAddSheetPresented = true
        case "word":
            if let idStr = url.pathComponents.dropFirst().first,
               let uuid = UUID(uuidString: idStr) {
                deepLinkedWordID = uuid
            }
        default:
            break
        }
    }
}
