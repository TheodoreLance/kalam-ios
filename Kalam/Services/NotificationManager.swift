import Foundation
import SwiftData
import UserNotifications
import WidgetKit

/// Schedules daily Egyptian Arabic quiz notifications with interactive long-press actions.
@MainActor
final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()

    static let quizCategoryID = "KALAM_DAILY_QUIZ"
    static let revealActionID = "KALAM_REVEAL_ACTION"
    static let masteredActionID = "KALAM_MASTERED_ACTION"

    var onOpenWordID: ((UUID) -> Void)?

    func configure() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self

        let revealAction = UNNotificationAction(
            identifier: Self.revealActionID,
            title: "Reveal Answer in App",
            options: [.foreground]
        )
        let masteredAction = UNNotificationAction(
            identifier: Self.masteredActionID,
            title: "Mark Mastered ✓",
            options: []
        )

        let category = UNNotificationCategory(
            identifier: Self.quizCategoryID,
            actions: [revealAction, masteredAction],
            intentIdentifiers: [],
            options: []
        )
        center.setNotificationCategories([category])
    }

    func requestPermission() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func rescheduleDailyQuiz(
        enabled: Bool,
        hour: Int,
        minute: Int,
        words: [VocabWord]
    ) async -> Bool {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: (0..<7).map { "kalam.daily.\($0)" })

        guard enabled else { return true }
        let granted = await requestPermission()
        guard granted else { return false }

        let pool = words.filter { !$0.isMastered }
        let candidates = pool.isEmpty ? words : pool
        guard !candidates.isEmpty else { return true }

        var remaining = candidates
        let calendar = Calendar.current
        let now = Date()

        for dayOffset in 0..<7 {
            guard let word = VocabWord.pickWeightedWord(from: remaining) ?? candidates.randomElement() else {
                continue
            }
            remaining.removeAll { $0.id == word.id }
            if remaining.isEmpty { remaining = candidates }

            guard let targetDay = calendar.date(byAdding: .day, value: dayOffset, to: now) else { continue }
            var comps = calendar.dateComponents([.year, .month, .day], from: targetDay)
            comps.hour = hour
            comps.minute = minute

            // Skip today's slot if time already passed
            if dayOffset == 0, let scheduledDate = calendar.date(from: comps), scheduledDate <= now {
                continue
            }

            let content = makeQuizContent(for: word)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(
                identifier: "kalam.daily.\(dayOffset)",
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }

        return true
    }

    func sendTestNotification(words: [VocabWord]) async -> Bool {
        let granted = await requestPermission()
        guard granted else { return false }

        guard let word = VocabWord.pickWeightedWord(from: words) else { return false }
        let content = makeQuizContent(for: word)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        let request = UNNotificationRequest(
            identifier: "kalam.test.\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )
        try? await UNUserNotificationCenter.current().add(request)
        return true
    }

    private func makeQuizContent(for word: VocabWord) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "Kalam Daily Quiz 🇪🇬"
        content.subtitle = "Long-press for actions • Tap to reveal"
        let arabicPart = word.arabicScript.isEmpty ? "" : " (\(word.arabicScript))"
        content.body = "What does \"\(word.franco)\"\(arabicPart) mean?"
        content.sound = .default
        content.categoryIdentifier = Self.quizCategoryID
        content.userInfo = [
            "wordID": word.id.uuidString,
            "meaning": word.meaning
        ]
        return content
    }

    // MARK: - UNUserNotificationCenterDelegate

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        let wordIDString = userInfo["wordID"] as? String
        let actionID = response.actionIdentifier

        await MainActor.run {
            guard let wordIDString, let uuid = UUID(uuidString: wordIDString) else { return }

            if actionID == Self.masteredActionID {
                let container = AppGroup.makeModelContainer()
                let context = container.mainContext
                let words = (try? context.fetch(FetchDescriptor<VocabWord>())) ?? []
                if let match = words.first(where: { $0.id == uuid }) {
                    match.setMastered(true)
                    try? context.save()
                    WidgetCenter.shared.reloadAllTimelines()
                }
            } else {
                self.onOpenWordID?(uuid)
            }
        }
    }
}
