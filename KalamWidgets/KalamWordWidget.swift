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
        .description("Practice Egyptian Arabic right from your Home Screen (Small, Medium, or Large) or Lock Screen.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .systemLarge,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}

struct KalamWordWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: KalamWordEntry

    private var isFullColor: Bool {
        renderingMode == .fullColor
    }

    private var primaryText: Color {
        isFullColor ? .white : .primary
    }

    private var secondaryText: Color {
        isFullColor ? .white.opacity(0.86) : .secondary
    }

    private var accentHighlight: Color {
        isFullColor ? entry.theme.highlightGold : .primary
    }

    private var masteryProgress: Double {
        guard entry.totalCount > 0 else { return 0 }
        return Double(entry.masteredCount) / Double(entry.totalCount)
    }

    var body: some View {
        switch family {
        case .systemSmall:
            smallHomeView
        case .systemMedium:
            mediumHomeView
        case .systemLarge:
            largeHomeView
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
                    .foregroundStyle(accentHighlight)
                    .widgetAccentable()
                    .lineLimit(1)
                if entry.gender != .neutral {
                    Text(entry.gender.symbol)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(primaryText.opacity(0.85))
                }
                Spacer()
                Button(intent: ToggleMeaningIntent()) {
                    Image(systemName: entry.hideMeaning ? "eye.slash.fill" : "eye.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(secondaryText)
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 0)

            if entry.showArabic && !entry.arabicScript.isEmpty {
                Text(entry.arabicScript)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .environment(\.layoutDirection, .rightToLeft)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }

            Text(entry.franco)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(primaryText)
                .lineLimit(2)
                .minimumScaleFactor(0.8)

            if entry.hideMeaning {
                Text("Tap eye to reveal")
                    .font(.caption2.italic())
                    .foregroundStyle(secondaryText.opacity(0.8))
            } else {
                Text(entry.meaning)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(secondaryText)
                    .lineLimit(2)
            }

            Spacer(minLength: 2)

            HStack(spacing: 6) {
                Button(intent: NextWordIntent()) {
                    Label("Next", systemImage: "arrow.right")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .foregroundStyle(primaryText)
                        .background(
                            Capsule()
                                .fill(isFullColor ? .white.opacity(0.18) : .primary.opacity(0.14))
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(isFullColor ? .white.opacity(0.25) : .primary.opacity(0.45), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)

                Button(intent: MarkMasteredIntent(wordID: entry.wordID)) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .foregroundStyle(primaryText)
                        .widgetAccentable()
                        .background(
                            Capsule()
                                .fill(isFullColor ? Color(red: 0.25, green: 0.62, blue: 0.38) : .primary.opacity(0.22))
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(isFullColor ? .white.opacity(0.4) : .primary.opacity(0.7), lineWidth: 1.2)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .containerBackground(for: .widget) {
            widgetBackground
        }
    }

    // MARK: - Home Screen (Medium)
    private var mediumHomeView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Label(WordCategory.shortLabel(for: entry.category), systemImage: WordCategory.icon(for: entry.category))
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(accentHighlight)
                    .widgetAccentable()

                if entry.gender != .neutral {
                    Text(entry.gender.shortLabel)
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.primary.opacity(0.14))
                        .foregroundStyle(primaryText)
                        .clipShape(Capsule())
                }

                Spacer()

                Text("\(entry.learningRemaining) left")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(secondaryText.opacity(0.85))

                Button(intent: ToggleMeaningIntent()) {
                    Image(systemName: entry.hideMeaning ? "eye.slash.fill" : "eye.fill")
                        .font(.caption)
                        .foregroundStyle(secondaryText)
                        .padding(.leading, 4)
                }
                .buttonStyle(.plain)
            }

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.franco)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(primaryText)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)

                    if entry.showPronunciation && !entry.pronunciation.isEmpty {
                        Text(entry.pronunciation)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(accentHighlight)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 4)

                if entry.showArabic && !entry.arabicScript.isEmpty {
                    Text(entry.arabicScript)
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(primaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .environment(\.layoutDirection, .rightToLeft)
                }
            }

            if entry.hideMeaning {
                Text("Meaning hidden — tap eye to check")
                    .font(.caption.italic())
                    .foregroundStyle(secondaryText.opacity(0.8))
            } else {
                Text(entry.meaning)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(secondaryText)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            HStack(spacing: 10) {
                Button(intent: NextWordIntent()) {
                    Label("Next Word", systemImage: "arrow.triangle.2.circlepath")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .foregroundStyle(primaryText)
                        .background(
                            Capsule()
                                .fill(isFullColor ? .white.opacity(0.18) : .primary.opacity(0.14))
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(isFullColor ? .white.opacity(0.25) : .primary.opacity(0.45), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)

                Button(intent: MarkMasteredIntent(wordID: entry.wordID)) {
                    Label("Mastered", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .foregroundStyle(primaryText)
                        .widgetAccentable()
                        .background(
                            Capsule()
                                .fill(isFullColor ? Color(red: 0.25, green: 0.62, blue: 0.38) : .primary.opacity(0.22))
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(isFullColor ? .white.opacity(0.4) : .primary.opacity(0.7), lineWidth: 1.2)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .containerBackground(for: .widget) {
            widgetBackground
        }
    }

    // MARK: - Home Screen (Large — Full Square Study Card)
    private var largeHomeView: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top bar: Category + Gender + Quick Add + Eye toggle
            HStack(spacing: 8) {
                Label(WordCategory.shortLabel(for: entry.category), systemImage: WordCategory.icon(for: entry.category))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(accentHighlight)
                    .widgetAccentable()

                if entry.gender != .neutral {
                    Text(entry.gender.shortLabel)
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(.primary.opacity(0.16))
                        .foregroundStyle(primaryText)
                        .clipShape(Capsule())
                }

                Spacer()

                Link(destination: URL(string: "kalam://quick-add")!) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(secondaryText)
                }

                Button(intent: ToggleMeaningIntent()) {
                    Image(systemName: entry.hideMeaning ? "eye.slash.fill" : "eye.fill")
                        .font(.subheadline)
                        .foregroundStyle(secondaryText)
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 4)

            // Big centered Arabic + Franco + Pronunciation
            VStack(spacing: 10) {
                if entry.showArabic && !entry.arabicScript.isEmpty {
                    Text(entry.arabicScript)
                        .font(.system(size: 40, weight: .bold))
                        .foregroundStyle(primaryText)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.65)
                        .lineLimit(2)
                        .environment(\.layoutDirection, .rightToLeft)
                }

                Text(entry.franco)
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(primaryText)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.75)
                    .lineLimit(2)

                if entry.showPronunciation && !entry.pronunciation.isEmpty {
                    Text(entry.pronunciation)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(accentHighlight)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(isFullColor ? .black.opacity(0.22) : .primary.opacity(0.1))
                        .clipShape(Capsule())
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity)

            // Meaning & Notes card
            VStack(spacing: 6) {
                if entry.hideMeaning {
                    Text("Meaning hidden — tap the eye to check")
                        .font(.subheadline.italic())
                        .foregroundStyle(secondaryText.opacity(0.8))
                } else {
                    Text(entry.meaning)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(primaryText)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)

                    if !entry.notes.isEmpty {
                        Text(entry.notes)
                            .font(.caption)
                            .foregroundStyle(secondaryText)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(isFullColor ? .white.opacity(0.10) : .primary.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            Spacer(minLength: 4)

            // Mini mastery progress bar
            VStack(spacing: 4) {
                HStack {
                    Text("Mastery Progress")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(secondaryText)
                    Spacer()
                    Text("\(entry.masteredCount)/\(entry.totalCount) mastered")
                        .font(.caption2.monospacedDigit().weight(.semibold))
                        .foregroundStyle(accentHighlight)
                }
                ProgressView(value: masteryProgress)
                    .tint(accentHighlight)
            }

            // Big tactile Next + Mastered buttons
            HStack(spacing: 10) {
                Button(intent: NextWordIntent()) {
                    Label("Next Word", systemImage: "arrow.triangle.2.circlepath")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .foregroundStyle(primaryText)
                        .background(
                            Capsule()
                                .fill(isFullColor ? .white.opacity(0.18) : .primary.opacity(0.14))
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(isFullColor ? .white.opacity(0.28) : .primary.opacity(0.5), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)

                Button(intent: MarkMasteredIntent(wordID: entry.wordID)) {
                    Label("Mastered", systemImage: "checkmark.seal.fill")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .foregroundStyle(primaryText)
                        .widgetAccentable()
                        .background(
                            Capsule()
                                .fill(isFullColor ? Color(red: 0.25, green: 0.62, blue: 0.38) : .primary.opacity(0.22))
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(isFullColor ? .white.opacity(0.45) : .primary.opacity(0.75), lineWidth: 1.2)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .containerBackground(for: .widget) {
            widgetBackground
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
                if entry.showArabic && !entry.arabicScript.isEmpty {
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

            if entry.showPronunciation && !entry.pronunciation.isEmpty {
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

    @ViewBuilder
    private var widgetBackground: some View {
        if isFullColor {
            entry.theme.cardGradient
        } else {
            Color.clear
        }
    }
}
