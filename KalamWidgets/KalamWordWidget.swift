import AppIntents
import SwiftUI
import WidgetKit

struct KalamWordWidget: Widget {
    let kind: String = "KalamWordWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: KalamWidgetProvider()) { entry in
            KalamWordWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Kalam Word")
        .description("Practice Egyptian Arabic right from your Home Screen or Lock Screen.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}

struct KalamWordWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: KalamWordEntry

    var body: some View {
        switch family {
        case .systemSmall:
            smallHomeView
        case .systemMedium:
            mediumHomeView
        case .accessoryRectangular:
            lockScreenRectangularView
        case .accessoryInline:
            lockScreenInlineView
        default:
            smallHomeView
        }
    }

    // MARK: - Home Screen (Small)
    private var smallHomeView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(WordCategory.shortLabel(for: entry.category).uppercased())
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Color(red: 0.90, green: 0.72, blue: 0.32))
                    .lineLimit(1)
                Spacer()
                Button(intent: ToggleMeaningIntent()) {
                    Image(systemName: entry.hideMeaning ? "eye.slash.fill" : "eye.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.75))
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 0)

            if !entry.arabicScript.isEmpty {
                Text(entry.arabicScript)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .environment(\.layoutDirection, .rightToLeft)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }

            Text(entry.franco)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.8)

            if entry.hideMeaning {
                Text("Tap eye to reveal")
                    .font(.caption2.italic())
                    .foregroundStyle(.white.opacity(0.6))
            } else {
                Text(entry.meaning)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white.opacity(0.86))
                    .lineLimit(2)
            }

            Spacer(minLength: 2)

            HStack(spacing: 6) {
                Button(intent: NextWordIntent()) {
                    Label("Next", systemImage: "arrow.right")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(.white.opacity(0.18))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                Button(intent: MarkMasteredIntent(wordID: entry.wordID)) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color(red: 0.32, green: 0.58, blue: 0.40))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.33, blue: 0.37),
                    Color(red: 0.05, green: 0.19, blue: 0.24)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    // MARK: - Home Screen (Medium)
    private var mediumHomeView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(WordCategory.shortLabel(for: entry.category), systemImage: WordCategory.icon(for: entry.category))
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color(red: 0.90, green: 0.72, blue: 0.32))

                Spacer()

                Text("\(entry.learningRemaining) left")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white.opacity(0.65))

                Button(intent: ToggleMeaningIntent()) {
                    Image(systemName: entry.hideMeaning ? "eye.slash.fill" : "eye.fill")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.leading, 4)
                }
                .buttonStyle(.plain)
            }

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.franco)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)

                    if !entry.pronunciation.isEmpty {
                        Text(entry.pronunciation)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color(red: 0.92, green: 0.75, blue: 0.38))
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 4)

                if !entry.arabicScript.isEmpty {
                    Text(entry.arabicScript)
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .environment(\.layoutDirection, .rightToLeft)
                }
            }

            if entry.hideMeaning {
                Text("Meaning hidden — tap eye to check")
                    .font(.caption.italic())
                    .foregroundStyle(.white.opacity(0.6))
            } else {
                Text(entry.meaning)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.92))
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            HStack(spacing: 10) {
                Button(intent: NextWordIntent()) {
                    Label("Next Word", systemImage: "arrow.triangle.2.circlepath")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(.white.opacity(0.18))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                Button(intent: MarkMasteredIntent(wordID: entry.wordID)) {
                    Label("Mastered", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Color(red: 0.32, green: 0.58, blue: 0.40))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.33, blue: 0.37),
                    Color(red: 0.05, green: 0.19, blue: 0.24)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    // MARK: - Lock Screen (Accessory Rectangular)
    private var lockScreenRectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Text(entry.franco)
                    .font(.headline.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 2)
                if !entry.arabicScript.isEmpty {
                    Text(entry.arabicScript)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .environment(\.layoutDirection, .rightToLeft)
                }
            }

            Text(entry.meaning)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            if !entry.pronunciation.isEmpty {
                Text(entry.pronunciation)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
        }
        .containerBackground(for: .widget) {
            Color.clear
        }
    }

    // MARK: - Lock Screen (Accessory Inline)
    private var lockScreenInlineView: some View {
        Text("\(entry.franco) • \(entry.meaning)")
            .containerBackground(for: .widget) {
                Color.clear
            }
    }
}
