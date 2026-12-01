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
    let totalXP: Int
    let freezes: Int
    let goalMetToday: Bool
    let mascotName: String?
    let theme: KalamColorTheme

    var progress: Double {
        guard dailyGoal > 0 else { return 1 }
        return min(1.0, Double(todayReviews) / Double(dailyGoal))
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
            todayReviews: 3,
            dailyGoal: 5,
            totalXP: 240,
            freezes: 1,
            goalMetToday: false,
            mascotName: "2otta",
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
        let lastDoneDay = d.string(forKey: ThemeStore.lastStreakDayKey) ?? ""
        let dailyGoal = d.object(forKey: ThemeStore.dailyStreakGoalKey) == nil ? 5 : max(1, d.integer(forKey: ThemeStore.dailyStreakGoalKey))

        return StreakWidgetEntry(
            date: .now,
            currentStreak: d.integer(forKey: ThemeStore.currentStreakKey),
            longestStreak: d.integer(forKey: ThemeStore.longestStreakKey),
            todayReviews: todayReviews,
            dailyGoal: dailyGoal,
            totalXP: d.integer(forKey: ThemeStore.totalXPKey),
            freezes: d.object(forKey: ThemeStore.streakFreezeCountKey) == nil ? 1 : d.integer(forKey: ThemeStore.streakFreezeCountKey),
            goalMetToday: lastDoneDay == todayStr,
            mascotName: AnimalCardStore.equippedMascot?.franco,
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
        .description("Track your daily Egyptian Arabic streak, goal progress, and XP at a glance.")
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

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(entry.currentStreak > 0 ? .orange : .white.opacity(0.45))
                    Text("STREAK")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.white.opacity(0.75))
                }
                Spacer()
                if let mascot = entry.mascotName {
                    Text(mascot)
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.white.opacity(0.16))
                        .foregroundStyle(entry.theme.highlightGold)
                        .clipShape(Capsule())
                }
                if entry.goalMetToday {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.caption)
                        .foregroundStyle(Color(red: 0.45, green: 0.85, blue: 0.55))
                }
            }

            Spacer(minLength: 0)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(entry.currentStreak)")
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.7)
                Text(entry.currentStreak == 1 ? "day" : "days")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(entry.theme.highlightGold)
            }

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(entry.goalMetToday ? "Goal done!" : "\(entry.todayReviews)/\(entry.dailyGoal) today")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white.opacity(0.92))
                    Spacer()
                    Text("\(entry.totalXP) XP")
                        .font(.system(size: 10, weight: .bold))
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
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: "flame.fill")
                        .font(.headline)
                        .foregroundStyle(entry.currentStreak > 0 ? .orange : .white.opacity(0.45))
                    Text("KALAM STREAK")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.white.opacity(0.75))
                }

                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text("\(entry.currentStreak)")
                        .font(.system(size: 42, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Text(entry.currentStreak == 1 ? "day" : "days")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(entry.theme.highlightGold)
                }

                Spacer(minLength: 0)

                HStack(spacing: 10) {
                    Label("\(entry.totalXP) XP", systemImage: "star.fill")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(entry.theme.highlightGold)
                    Text("•")
                        .foregroundStyle(.white.opacity(0.4))
                    Label("Best \(entry.longestStreak)d", systemImage: "trophy.fill")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.8))
                }
            }

            Spacer(minLength: 0)

            // Circular progress ring for today's goal
            ZStack {
                Circle()
                    .stroke(.white.opacity(0.16), lineWidth: 9)
                Circle()
                    .trim(from: 0, to: entry.progress)
                    .stroke(
                        entry.goalMetToday ? Color(red: 0.45, green: 0.85, blue: 0.55) : Color.orange,
                        style: StrokeStyle(lineWidth: 9, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 1) {
                    if entry.goalMetToday {
                        Image(systemName: "checkmark")
                            .font(.title3.weight(.black))
                            .foregroundStyle(Color(red: 0.45, green: 0.85, blue: 0.55))
                        Text("DONE")
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(.white.opacity(0.85))
                    } else {
                        Text("\(entry.todayReviews)/\(entry.dailyGoal)")
                            .font(.system(size: 17, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        Text("TODAY")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.white.opacity(0.75))
                    }
                }
            }
            .frame(width: 86, height: 86)
        }
        .padding(16)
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
            }
            ProgressView(value: entry.progress)
            Text(entry.goalMetToday ? "Goal met! • \(entry.totalXP) XP" : "\(entry.todayReviews)/\(entry.dailyGoal) today • \(entry.totalXP) XP")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}
