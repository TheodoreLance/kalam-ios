import Foundation
import SwiftData
import UserNotifications
import WidgetKit

/// Pure value-type snapshot so async notification scheduling never touches SwiftData `@Model` objects across `await`.
private struct QuizWordSnapshot: Sendable {
    let id: UUID
    let franco: String
    let arabicScript: String
    let meaning: String
    let isMastered: Bool
    let weight: Int
}

/// Schedules multiple Egyptian Arabic quiz notifications per day (up to 60 queued ahead),
/// instant on-demand quiz bursts, and daily Streak Saver reminders.
@MainActor
final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()

    static let quizCategoryID = "KALAM_DAILY_QUIZ"
    static let revealActionID = "KALAM_REVEAL_ACTION"
    static let masteredActionID = "KALAM_MASTERED_ACTION"

    private static let maxQueuedDaily = 50

    private weak var modelContainer: ModelContainer?
    var onOpenWordID: ((UUID) -> Void)?

    func configure(modelContainer: ModelContainer? = nil) {
        if let modelContainer {
            self.modelContainer = modelContainer
        }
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

    func pendingQuizCount() async -> Int {
        let requests = await UNUserNotificationCenter.current().pendingNotificationRequests()
        return requests.filter { $0.identifier.hasPrefix("kalam.daily.") || $0.identifier.hasPrefix("kalam.burst.") }.count
    }

    private func snapshotWords(_ words: [VocabWord]) -> [QuizWordSnapshot] {
        words.map { word in
            QuizWordSnapshot(
                id: word.id,
                franco: word.franco,
                arabicScript: word.arabicScript,
                meaning: word.meaning,
                isMastered: word.isMastered,
                weight: max(1, word.selectionWeight)
            )
        }
    }

    private func pickWeighted(from pool: [QuizWordSnapshot]) -> QuizWordSnapshot? {
        guard !pool.isEmpty else { return nil }
        let total = pool.reduce(0) { $0 + max(1, $1.weight) }
        guard total > 0 else { return pool.randomElement() }
        var roll = Int.random(in: 0..<total)
        for item in pool {
            let w = max(1, item.weight)
            if roll < w { return item }
            roll -= w
        }
        return pool.last
    }

    /// Schedules up to 50 upcoming quiz notifications spaced evenly between
    /// `startHour:startMinute` and `endHour:endMinute`, `perDay` times per day.
    func rescheduleDailyQuiz(
        enabled: Bool,
        perDay: Int,
        startHour: Int,
        startMinute: Int,
        endHour: Int,
        endMinute: Int,
        words: [VocabWord]
    ) async -> (granted: Bool, scheduledCount: Int) {
        // Snapshot synchronously before any await
        let snapshots = snapshotWords(words)

        let center = UNUserNotificationCenter.current()
        let existing = await center.pendingNotificationRequests()
        let dailyIDs = existing.map(\.identifier).filter { $0.hasPrefix("kalam.daily.") }
        center.removePendingNotificationRequests(withIdentifiers: dailyIDs)

        guard enabled else { return (true, 0) }
        let granted = await requestPermission()
        guard granted else { return (false, 0) }

        let learning = snapshots.filter { !$0.isMastered }
        let candidates = learning.isEmpty ? snapshots : learning
        guard !candidates.isEmpty else { return (true, 0) }

        let clampedPerDay = max(1, min(12, perDay))
        let startTotalMinutes = startHour * 60 + startMinute
        var endTotalMinutes = endHour * 60 + endMinute
        if endTotalMinutes <= startTotalMinutes {
            endTotalMinutes = min(23 * 60 + 45, startTotalMinutes + 600)
        }

        var dailySlots: [Int] = []
        if clampedPerDay == 1 {
            dailySlots = [startTotalMinutes]
        } else {
            let span = max(clampedPerDay - 1, endTotalMinutes - startTotalMinutes)
            for i in 0..<clampedPerDay {
                let minuteOfDay = startTotalMinutes + (span * i) / (clampedPerDay - 1)
                dailySlots.append(minuteOfDay)
            }
        }

        var remaining = candidates
        let calendar = Calendar.current
        let now = Date()
        var scheduled = 0
        var dayOffset = 0

        while scheduled < Self.maxQueuedDaily && dayOffset < 35 {
            guard let targetDay = calendar.date(byAdding: .day, value: dayOffset, to: now) else { break }
            let dayBase = calendar.dateComponents([.year, .month, .day], from: targetDay)

            for slotMinute in dailySlots {
                guard scheduled < Self.maxQueuedDaily else { break }

                var comps = dayBase
                comps.hour = slotMinute / 60
                comps.minute = slotMinute % 60

                guard let fireDate = calendar.date(from: comps), fireDate > now.addingTimeInterval(15) else {
                    continue
                }

                guard let word = pickWeighted(from: remaining) ?? candidates.randomElement() else {
                    continue
                }
                remaining.removeAll { $0.id == word.id }
                if remaining.isEmpty { remaining = candidates }

                let content = makeQuizContent(for: word)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                let request = UNNotificationRequest(
                    identifier: "kalam.daily.\(scheduled)",
                    content: content,
                    trigger: trigger
                )
                try? await center.add(request)
                scheduled += 1
            }

            dayOffset += 1
        }

        return (true, scheduled)
    }

    /// Sends 1 test notification in 5 seconds.
    func sendTestNotification(words: [VocabWord]) async -> Bool {
        let snapshots = snapshotWords(words)
        let learning = snapshots.filter { !$0.isMastered }
        let candidates = learning.isEmpty ? snapshots : learning
        guard let word = pickWeighted(from: candidates) else { return false }

        let granted = await requestPermission()
        guard granted else { return false }

        let content = makeQuizContent(for: word)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        let request = UNNotificationRequest(
            identifier: "kalam.burst.\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )
        try? await UNUserNotificationCenter.current().add(request)
        return true
    }

    /// Sends an on-demand burst of `count` quiz notifications spaced `intervalSeconds` apart.
    func sendQuizBurst(count: Int, intervalSeconds: TimeInterval, words: [VocabWord]) async -> (granted: Bool, sent: Int) {
        let snapshots = snapshotWords(words)
        let learning = snapshots.filter { !$0.isMastered }
        let candidates = learning.isEmpty ? snapshots : learning
        guard !candidates.isEmpty else { return (true, 0) }

        let granted = await requestPermission()
        guard granted else { return (false, 0) }

        let center = UNUserNotificationCenter.current()
        var remaining = candidates
        var sent = 0

        for i in 0..<max(1, min(10, count)) {
            guard let word = pickWeighted(from: remaining) ?? candidates.randomElement() else {
                break
            }
            remaining.removeAll { $0.id == word.id }
            if remaining.isEmpty { remaining = candidates }

            let delay = max(5, TimeInterval(i) * intervalSeconds + 5)
            let content = makeQuizContent(for: word)
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
            let request = UNNotificationRequest(
                identifier: "kalam.burst.\(UUID().uuidString)",
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
            sent += 1
        }

        return (true, sent)
    }

    /// Schedules daily evening Streak Saver reminders for the next 7 days,
    /// skipping today automatically if the user already completed today's streak goal.
    func rescheduleStreakReminder(
        enabled: Bool,
        hour: Int,
        minute: Int,
        currentStreak: Int,
        goalMetToday: Bool,
        remainingToday: Int
    ) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let existing = await center.pendingNotificationRequests()
        let streakIDs = existing.map(\.identifier).filter { $0.hasPrefix("kalam.streak.") }
        center.removePendingNotificationRequests(withIdentifiers: streakIDs)

        guard enabled else { return true }
        let granted = await requestPermission()
        guard granted else { return false }

        let calendar = Calendar.current
        let now = Date()
        let startOffset = goalMetToday ? 1 : 0

        for dayOffset in startOffset..<(startOffset + 7) {
            guard let targetDay = calendar.date(byAdding: .day, value: dayOffset, to: now) else { continue }
            var comps = calendar.dateComponents([.year, .month, .day], from: targetDay)
            comps.hour = hour
            comps.minute = minute

            guard let fireDate = calendar.date(from: comps), fireDate > now.addingTimeInterval(15) else {
                continue
            }

            let content = UNMutableNotificationContent()
            if dayOffset == 0 && currentStreak > 0 {
                content.title = "🔥 Protect your \(currentStreak)-day Kalam streak!"
                content.body = "Yalla! Just \(max(1, remainingToday)) quick word(s) left today to keep your streak alive and earn XP."
            } else if currentStreak > 0 {
                content.title = "🔥 Keep your \(currentStreak)-day streak going!"
                content.body = "Take 2 minutes to practice Egyptian Arabic today and unlock custom app icons & themes."
            } else {
                content.title = "🇪🇬 Start a new Kalam streak today!"
                content.body = "Yalla — review a few words to earn XP and start unlocking custom app icons."
            }
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(
                identifier: "kalam.streak.\(dayOffset)",
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }

        return true
    }

    private func makeQuizContent(for word: QuizWordSnapshot) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "Kalam Quiz 🇪🇬"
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

    // MARK: - UNUserNotificationCenterDelegate (Completion-handler signatures avoid Swift 6 / iOS 18 actor assertion crashes)

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        let wordIDString = userInfo["wordID"] as? String
        let actionID = response.actionIdentifier

        Task { @MainActor in
            defer { completionHandler() }
            guard let wordIDString, let uuid = UUID(uuidString: wordIDString) else { return }

            if actionID == Self.masteredActionID {
                let container = self.modelContainer ?? AppGroup.makeModelContainer()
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
