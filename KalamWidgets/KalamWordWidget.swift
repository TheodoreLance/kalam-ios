import AppIntents
import SwiftUI
import WidgetKit

struct KalamWordWidget: Widget {
    let kind: String = "KalamWordWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: KalamWidgetProvider()) { entry in
            KalamWordWidgetEntryView(entry: entry)
        }
        .contentMarginsDisabled()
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
        return min(1, max(0, Double(entry.masteredCount) / Double(entry.totalCount)))
    }

    private var wordDeepLinkURL: URL? {
        URL(string: "kalam://word/\(entry.wordID)")
    }

    var body: some View {
        Group {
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
        .widgetURL(wordDeepLinkURL)
    }

    // MARK: - Home Screen (Small)
    private var smallHomeView: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 4) {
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
                Spacer(minLength: 2)
                Button(intent: ToggleMeaningIntent()) {
                    Image(systemName: entry.hideMeaning ? "eye.slash.fill" : "eye.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(secondaryText)
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 2)

            if entry.direction == .enToAr {
                Text(entry.meaning)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(primaryText)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)

                if entry.hideMeaning {
                    Text("Tap eye for Arabic")
                        .font(.caption2.italic())
                        .foregroundStyle(secondaryText.opacity(0.8))
                } else {
                    Text("\(entry.franco) \(entry.showArabic ? entry.arabicScript : "")")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(accentHighlight)
                        .lineLimit(2)
                }
            } else {
                if entry.showArabic && !entry.arabicScript.isEmpty {
                    Text(entry.arabicScript)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(primaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .environment(\.layoutDirection, .rightToLeft)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }

                Text(entry.franco)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(primaryText)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)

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
            }

            Spacer(minLength: 2)

            HStack(spacing: 6) {
                Button(intent: WidgetStillLearningIntent(wordID: entry.wordID, direction: entry.direction)) {
                    Label("Study", systemImage: "arrow.counterclockwise")
                        .font(.system(size: 10, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .foregroundStyle(primaryText)
                        .background(
                            Capsule()
                                .fill(isFullColor ? .white.opacity(0.18) : .primary.opacity(0.14))
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(isFullColor ? .white.opacity(0.28) : .primary.opacity(0.45), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)

                Button(intent: WidgetKnowItIntent(wordID: entry.wordID, direction: entry.direction)) {
                    Label("Know", systemImage: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .frame(maxWidth: .infinity)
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
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) {
            widgetBackground
        }
    }

    // MARK: - Home Screen (Medium)
    private var mediumHomeView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Label(WordCategory.shortLabel(for: entry.category), systemImage: WordCategory.icon(for: entry.category))
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(accentHighlight)
                    .widgetAccentable()
                    .lineLimit(1)

                if entry.gender != .neutral {
                    Text(entry.gender.shortLabel)
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.primary.opacity(0.14))
                        .foregroundStyle(primaryText)
                        .clipShape(Capsule())
                }

                Spacer(minLength: 4)

                wordMasteryDots

                Button(intent: ToggleMeaningIntent()) {
                    Image(systemName: entry.hideMeaning ? "eye.slash.fill" : "eye.fill")
                        .font(.caption)
                        .foregroundStyle(secondaryText)
                        .padding(.leading, 4)
                }
                .buttonStyle(.plain)
            }

            if entry.direction == .enToAr {
                Text(entry.meaning)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(primaryText)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)

                if entry.hideMeaning {
                    Text("Arabic hidden — tap eye to check")
                        .font(.caption.italic())
                        .foregroundStyle(secondaryText.opacity(0.8))
                        .lineLimit(1)
                } else {
                    HStack(spacing: 8) {
                        Text(entry.franco)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(accentHighlight)
                        if entry.showArabic && !entry.arabicScript.isEmpty {
                            Text(entry.arabicScript)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(primaryText)
                                .environment(\.layoutDirection, .rightToLeft)
                        }
                    }
                    .lineLimit(1)
                }
            } else {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.franco)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(primaryText)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)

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
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(primaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .environment(\.layoutDirection, .rightToLeft)
                    }
                }

                if entry.hideMeaning {
                    Text("Meaning hidden — tap eye to check")
                        .font(.caption.italic())
                        .foregroundStyle(secondaryText.opacity(0.8))
                        .lineLimit(1)
                } else {
                    Text(entry.meaning)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(secondaryText)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 2)

            HStack(spacing: 10) {
                Button(intent: WidgetStillLearningIntent(wordID: entry.wordID, direction: entry.direction)) {
                    Label("Keep Studying", systemImage: "arrow.counterclockwise.circle.fill")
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

                Button(intent: WidgetKnowItIntent(wordID: entry.wordID, direction: entry.direction)) {
                    Label("I Know", systemImage: "checkmark.circle.fill")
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
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) {
            widgetBackground
        }
    }

    // MARK: - Home Screen (Large — Balanced Full Square Study Card)
    private var largeHomeView: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Top bar: Category + Gender + Quick Add + Eye toggle
            HStack(spacing: 8) {
                Label(WordCategory.shortLabel(for: entry.category), systemImage: WordCategory.icon(for: entry.category))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(accentHighlight)
                    .widgetAccentable()
                    .lineLimit(1)

                if entry.gender != .neutral {
                    Text(entry.gender.shortLabel)
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(isFullColor ? .white.opacity(0.16) : .primary.opacity(0.16))
                        .foregroundStyle(primaryText)
                        .clipShape(Capsule())
                }

                Spacer(minLength: 4)

                wordMasteryDots

                Link(destination: URL(string: "kalam://quick-add")!) {
                    Image(systemName: "plus.circle.fill")
                        .font(.body)
                        .foregroundStyle(secondaryText)
                }

                Button(intent: ToggleMeaningIntent()) {
                    Image(systemName: entry.hideMeaning ? "eye.slash.fill" : "eye.fill")
                        .font(.subheadline)
                        .foregroundStyle(secondaryText)
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 2)

            // Centered Arabic + Franco + Pronunciation
            VStack(spacing: 8) {
                if entry.showArabic && !entry.arabicScript.isEmpty {
                    Text(entry.arabicScript)
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(primaryText)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.6)
                        .lineLimit(2)
                        .environment(\.layoutDirection, .rightToLeft)
                }

                Text(entry.franco)
                    .font(.system(size: 23, weight: .bold))
                    .foregroundStyle(primaryText)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7)
                    .lineLimit(2)

                if entry.showPronunciation && !entry.pronunciation.isEmpty {
                    Text(entry.pronunciation)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(accentHighlight)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(isFullColor ? .black.opacity(0.24) : .primary.opacity(0.12))
                        .clipShape(Capsule())
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .frame(maxWidth: .infinity)

            // Meaning & Notes box
            VStack(spacing: 4) {
                if entry.hideMeaning {
                    Text("Meaning hidden — tap the eye to check")
                        .font(.subheadline.italic())
                        .foregroundStyle(secondaryText.opacity(0.8))
                        .multilineTextAlignment(.center)
                } else {
                    Text(entry.meaning)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(primaryText)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.8)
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
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(isFullColor ? .white.opacity(0.10) : .primary.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            Spacer(minLength: 2)

            // Compact custom progress bar (avoids ProgressView's extra vertical bloat)
            VStack(spacing: 5) {
                HStack {
                    Text("Mastery")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(secondaryText)
                    Spacer()
                    Text("\(entry.masteredCount) / \(entry.totalCount)")
                        .font(.caption2.monospacedDigit().weight(.bold))
                        .foregroundStyle(accentHighlight)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(isFullColor ? .white.opacity(0.18) : .primary.opacity(0.18))
                        Capsule()
                            .fill(accentHighlight)
                            .frame(width: max(6, geo.size.width * masteryProgress))
                    }
                }
                .frame(height: 6)
            }

            // Bottom flashcard-style action buttons
            HStack(spacing: 10) {
                Button(intent: WidgetStillLearningIntent(wordID: entry.wordID, direction: entry.direction)) {
                    Label("Keep Studying", systemImage: "arrow.counterclockwise.circle.fill")
                        .font(.caption.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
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

                Button(intent: WidgetKnowItIntent(wordID: entry.wordID, direction: entry.direction)) {
                    Label("I Know", systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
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
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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

            if entry.hideMeaning {
                Text(entry.showPronunciation && !entry.pronunciation.isEmpty ? entry.pronunciation : "Tap to reveal in Kalam")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            } else {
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
        }
        .padding(.horizontal, 2)
        .containerBackground(for: .widget) {
            Color.clear
        }
    }

    // MARK: - Lock Screen (Accessory Inline)
    private var lockScreenInlineView: some View {
        Text(entry.hideMeaning ? "\(entry.franco) \(entry.arabicScript)" : "\(entry.franco) • \(entry.meaning)")
            .containerBackground(for: .widget) {
                Color.clear
            }
    }

    @ViewBuilder
    private var wordMasteryDots: some View {
        let ar = entry.isMastered ? 3 : min(max(entry.arToEnStreak, 0), 3)
        let en = entry.isMastered ? 3 : min(max(entry.enToArStreak, 0), 3)
        Text("AR \(ar)/3 • EN \(en)/3")
            .font(.system(size: 9, weight: .bold, design: .rounded))
            .foregroundStyle(accentHighlight)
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
