import SwiftUI
import WidgetKit

@main
struct KalamWidgetsBundle: WidgetBundle {
    var body: some Widget {
        KalamWordWidget()
        KalamStreakWidget()
        if #available(iOS 18.0, *) {
            QuickAddControlWidget()
            RecordWordControlWidget()
        }
    }
}

// MARK: - Streak & Daily Progress Widget

struct StreakWidgetEntry: TimelineEntry {
    let date: Date
    let currentStreak: Int
    let longestStreak: Int
    let todayReviews: Int
    let dailyGoal: Int
    let todayQuizzes: Int
    let dailyQuizGoal: Int
    let totalXP: Int
    let freezes: Int
    let dailyHearts: Int
    let goalMetToday: Bool
    let mascotName: String?
    let mascotAssetName: String?
    let theme: KalamColorTheme

    var wordProgress: Double {
        guard dailyGoal > 0 else { return 1 }
        return min(1.0, Double(todayReviews) / Double(dailyGoal))
    }

    var quizProgress: Double {
        guard dailyQuizGoal > 0 else { return 1 }
        return min(1.0, Double(todayQuizzes) / Double(dailyQuizGoal))
    }

    var progress: Double {
        (wordProgress + quizProgress) / 2.0
    }

    var remaining: Int {
        max(0, dailyGoal - todayReviews)
    }
}

struct StreakWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> StreakWidgetEntry {
        StreakWidgetEntry(
            date: .now,
            currentStreak: 7,
            longestStreak: 12,
            todayReviews: 12,
            dailyGoal: 20,
            todayQuizzes: 4,
            dailyQuizGoal: 8,
            totalXP: 240,
            freezes: 1,
            dailyHearts: 3,
            goalMetToday: false,
            mascotName: "2otta",
            mascotAssetName: "Animal-cat",
            theme: ThemeStore.currentTheme
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (StreakWidgetEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StreakWidgetEntry>) -> Void) {
        let entry = loadEntry()
        // Refresh at midnight or in 30 minutes
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: .now) ?? .now.addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadEntry() -> StreakWidgetEntry {
        let d = AppGroup.sharedDefaults
        let todayStr = Self.dayString(for: Date())
        let storedDay = d.string(forKey: ThemeStore.todayReviewsDayKey) ?? ""
        let todayReviews = (storedDay == todayStr) ? d.integer(forKey: ThemeStore.todayReviewsKey) : 0
        let storedQuizDay = d.string(forKey: ThemeStore.todayQuizzesDayKey) ?? ""
        let todayQuizzes = (storedQuizDay == todayStr) ? d.integer(forKey: ThemeStore.todayQuizzesKey) : 0
        let lastDoneDay = d.string(forKey: ThemeStore.lastStreakDayKey) ?? ""
        let dailyGoal = d.object(forKey: ThemeStore.dailyStreakGoalKey) == nil ? 20 : max(1, d.integer(forKey: ThemeStore.dailyStreakGoalKey))
        let dailyQuizGoal = d.object(forKey: ThemeStore.dailyQuizGoalKey) == nil ? 8 : max(1, d.integer(forKey: ThemeStore.dailyQuizGoalKey))
        let hearts = d.object(forKey: ThemeStore.dailyHeartsKey) == nil ? 3 : max(0, min(3, d.integer(forKey: ThemeStore.dailyHeartsKey)))
        let equipped = AnimalCardStore.equippedMascot

        return StreakWidgetEntry(
            date: .now,
            currentStreak: d.integer(forKey: ThemeStore.currentStreakKey),
            longestStreak: d.integer(forKey: ThemeStore.longestStreakKey),
            todayReviews: todayReviews,
            dailyGoal: dailyGoal,
            todayQuizzes: todayQuizzes,
            dailyQuizGoal: dailyQuizGoal,
            totalXP: d.integer(forKey: ThemeStore.totalXPKey),
            freezes: d.object(forKey: ThemeStore.streakFreezeCountKey) == nil ? 1 : d.integer(forKey: ThemeStore.streakFreezeCountKey),
            dailyHearts: hearts,
            goalMetToday: lastDoneDay == todayStr,
            mascotName: equipped?.franco,
            mascotAssetName: equipped?.assetName,
            theme: ThemeStore.currentTheme
        )
    }

    private static func dayString(for date: Date) -> String {
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 0, comps.month ?? 0, comps.day ?? 0)
    }
}

struct KalamStreakWidget: Widget {
    let kind: String = "KalamStreakWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StreakWidgetProvider()) { entry in
            KalamStreakWidgetView(entry: entry)
        }
        .configurationDisplayName("Kalam Streak")
        .description("Track your daily Egyptian Arabic streak, hearts, equipped mascot, and XP at a glance.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryCircular,
            .accessoryRectangular
        ])
        .contentMarginsDisabled()
    }
}

struct KalamStreakWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: StreakWidgetEntry

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                smallView
            case .systemMedium:
                mediumView
            case .accessoryCircular:
                circularLockView
            case .accessoryRectangular:
                rectangularLockView
            default:
                smallView
            }
        }
        .widgetURL(URL(string: "kalam://practice"))
    }

    private var heartsRow: some View {
        HStack(spacing: 2) {
            ForEach(0..<3, id: \.self) { index in
                Image(systemName: index < entry.dailyHearts ? "heart.fill" : "heart")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(
                        index < entry.dailyHearts
                            ? Color(red: 1.0, green: 0.38, blue: 0.40)
                            : Color.white.opacity(0.32)
                    )
            }
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(entry.currentStreak > 0 ? .orange : .white.opacity(0.45))
                    Text("STREAK")
                        .font(.system(size: 9, weight: .heavy))
                        .foregroundStyle(.white.opacity(0.75))
                }
                Spacer()
                heartsRow
            }

            Spacer(minLength: 0)

            HStack(alignment: .center, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(entry.currentStreak)")
                        .font(.system(size: 36, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .minimumScaleFactor(0.7)
                    Text(entry.currentStreak == 1 ? "day" : "days")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(entry.theme.highlightGold)
                }

                Spacer(minLength: 0)

                if let assetName = entry.mascotAssetName {
                    VStack(spacing: 1) {
                        Image(assetName)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 40, height: 40)
                            .padding(3)
                            .background(.white.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

                        if let name = entry.mascotName {
                            Text(name)
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(entry.theme.highlightGold)
                                .lineLimit(1)
                        }
                    }
                }
            }

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(entry.goalMetToday ? "Goal done!" : "W \(entry.todayReviews)/\(entry.dailyGoal) • Q \(entry.todayQuizzes)/\(entry.dailyQuizGoal)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.92))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 2)
                    Text("\(entry.totalXP) XP")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(entry.theme.highlightGold)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.18))
                        Capsule()
                            .fill(entry.goalMetToday ? Color(red: 0.45, green: 0.85, blue: 0.55) : Color.orange)
                            .frame(width: max(6, geo.size.width * entry.progress))
                    }
                }
                .frame(height: 6)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) {
            entry.theme.cardGradient
        }
    }

    private var mediumView: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "flame.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(entry.currentStreak > 0 ? .orange : .white.opacity(0.45))
                    Text("STREAK")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer(minLength: 2)
                    heartsRow
                }

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(entry.currentStreak)")
                        .font(.system(size: 38, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Text(entry.currentStreak == 1 ? "day" : "days")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(entry.theme.highlightGold)
                }

                Spacer(minLength: 0)

                HStack(spacing: 8) {
                    Label("\(entry.totalXP) XP", systemImage: "star.fill")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(entry.theme.highlightGold)
                    Label("\(entry.longestStreak)d", systemImage: "trophy.fill")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.8))
                }
            }

            if let assetName = entry.mascotAssetName {
                VStack(spacing: 4) {
                    Image(assetName)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 54, height: 54)
                        .padding(6)
                        .background(.white.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                    if let name = entry.mascotName {
                        Text(name)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(entry.theme.highlightGold)
                            .lineLimit(1)
                    }
                }
            }

            // Circular progress ring for today's goal
            ZStack {
                Circle()
                    .stroke(.white.opacity(0.16), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: entry.progress)
                    .stroke(
                        entry.goalMetToday ? Color(red: 0.45, green: 0.85, blue: 0.55) : Color.orange,
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 1) {
                    if entry.goalMetToday {
                        Image(systemName: "checkmark")
                            .font(.headline.weight(.black))
                            .foregroundStyle(Color(red: 0.45, green: 0.85, blue: 0.55))
                        Text("DONE")
                            .font(.system(size: 8, weight: .heavy))
                            .foregroundStyle(.white.opacity(0.85))
                    } else {
                        Text("W \(entry.todayReviews)/\(entry.dailyGoal)")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Q \(entry.todayQuizzes)/\(entry.dailyQuizGoal)")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(entry.theme.highlightGold)
                    }
                }
            }
            .frame(width: 76, height: 76)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) {
            entry.theme.cardGradient
        }
    }

    private var circularLockView: some View {
        Gauge(value: entry.progress) {
            Image(systemName: "flame.fill")
        } currentValueLabel: {
            VStack(spacing: 0) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 10))
                Text("\(entry.currentStreak)")
                    .font(.system(size: 15, weight: .black, design: .rounded))
            }
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var rectangularLockView: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Image(systemName: "flame.fill")
                    .font(.caption.weight(.bold))
                Text("\(entry.currentStreak)-Day Streak")
                    .font(.headline.weight(.bold))
                Spacer()
                HStack(spacing: 1) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 9))
                    Text("\(entry.dailyHearts)")
                        .font(.caption2.monospacedDigit().weight(.bold))
                }
            }
            ProgressView(value: entry.progress)
            Text(entry.goalMetToday ? "Goal met! • \(entry.totalXP) XP" : "W \(entry.todayReviews)/\(entry.dailyGoal) • Q \(entry.todayQuizzes)/\(entry.dailyQuizGoal) • \(entry.totalXP) XP")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}
