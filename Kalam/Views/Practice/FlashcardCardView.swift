import SwiftUI

struct FlashcardCardView: View {
    @Environment(AudioManager.self) private var audioManager
    @Environment(AppSettings.self) private var settings

    let word: VocabWord
    let isFlipped: Bool
    let englishFirst: Bool
    let dragOffset: CGSize
    let onTap: () -> Void

    private var rightProgress: Double {
        min(1, max(0, Double(dragOffset.width - 24) / 85.0))
    }

    private var leftProgress: Double {
        min(1, max(0, Double(-dragOffset.width - 24) / 85.0))
    }

    var body: some View {
        ZStack {
            frontFace
                .opacity(isFlipped ? 0 : 1)
                .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))

            backFace
                .opacity(isFlipped ? 1 : 0)
                .rotation3DEffect(.degrees(isFlipped ? 0 : -180), axis: (x: 0, y: 1, z: 0))

            // Swipe feedback stamps
            swipeStampOverlay
        }
        .onTapGesture {
            onTap()
        }
    }

    private var swipeStampOverlay: some View {
        ZStack {
            if rightProgress > 0.05 {
                VStack {
                    HStack {
                        Label("KNOW IT", systemImage: "checkmark.circle.fill")
                            .font(.headline.weight(.black))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(AppTheme.oliveSage)
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                            .rotationEffect(.degrees(-10))
                            .opacity(rightProgress)
                        Spacer()
                    }
                    Spacer()
                }
                .padding(22)
                .allowsHitTesting(false)
            }

            if leftProgress > 0.05 {
                VStack {
                    HStack {
                        Spacer()
                        Label("STILL LEARNING", systemImage: "arrow.counterclockwise.circle.fill")
                            .font(.headline.weight(.black))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(AppTheme.terracotta)
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                            .rotationEffect(.degrees(10))
                            .opacity(leftProgress)
                    }
                    Spacer()
                }
                .padding(22)
                .allowsHitTesting(false)
            }
        }
    }

    private var frontFace: some View {
        VStack(spacing: 16) {
            HStack {
                Label(WordCategory.shortLabel(for: word.category), systemImage: WordCategory.icon(for: word.category))
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.white.opacity(0.15))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())

                if word.gender != .neutral {
                    GenderBadgeView(gender: word.gender, onDarkCard: true)
                }

                Spacer()

                masteryProgressPill(onDarkCard: true)
            }

            Spacer()

            if englishFirst {
                Text(word.meaning)
                    .font(.system(size: settings.scaled(28), weight: .bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)

                Text("How do you say this in Egyptian Arabic?")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.75))
            } else {
                if settings.showArabicOnFront && !word.arabicScript.isEmpty {
                    Text(word.arabicScript)
                        .font(.system(size: settings.scaled(38), weight: .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .environment(\.layoutDirection, .rightToLeft)
                }

                Text(word.franco)
                    .font(.system(size: settings.scaled(26), weight: .bold))
                    .foregroundStyle(settings.colorTheme.highlightGold)
                    .multilineTextAlignment(.center)

                if settings.showPronunciationOnFront && !word.pronunciation.isEmpty {
                    Text(word.pronunciation)
                        .font(.system(size: settings.scaled(16), weight: .medium))
                        .foregroundStyle(.white.opacity(0.88))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(.black.opacity(0.22))
                        .clipShape(Capsule())
                }

                if word.hasCounterpart {
                    counterpartBanner(lightStyle: true)
                }

                audioButton(lightStyle: true)
            }

            Spacer()

            HStack(spacing: 14) {
                Label("Tap to flip", systemImage: "hand.tap")
                Text("•")
                Label("Swipe L / R", systemImage: "arrow.left.and.right")
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(.white.opacity(0.68))
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .frame(height: 385)
        .background(settings.colorTheme.cardGradient)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.16), radius: 14, y: 8)
    }

    private var backFace: some View {
        VStack(spacing: 14) {
            HStack {
                Text("Answer")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(Capsule())

                if word.gender != .neutral {
                    GenderBadgeView(gender: word.gender)
                }

                Spacer()

                masteryProgressPill(onDarkCard: false)
            }

            Spacer()

            if !word.arabicScript.isEmpty {
                Text(word.arabicScript)
                    .font(.system(size: settings.scaled(32), weight: .bold))
                    .multilineTextAlignment(.center)
                    .environment(\.layoutDirection, .rightToLeft)
            }

            Text(word.franco)
                .font(.system(size: settings.scaled(22), weight: .bold))
                .foregroundStyle(settings.colorTheme.secondaryAccent)
                .multilineTextAlignment(.center)

            if !word.pronunciation.isEmpty {
                Text(word.pronunciation)
                    .font(.system(size: settings.scaled(15), weight: .semibold))
                    .foregroundStyle(settings.colorTheme.accentColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(settings.colorTheme.accentColor.opacity(0.14))
                    .clipShape(Capsule())
            }

            if word.hasCounterpart {
                counterpartBanner(lightStyle: false)
            }

            Divider()
                .padding(.vertical, 4)

            Text(word.meaning)
                .font(.system(size: settings.scaled(21), weight: .bold))
                .multilineTextAlignment(.center)

            if !word.notes.isEmpty {
                Text(word.notes)
                    .font(.system(size: settings.scaled(14)))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }

            audioButton(lightStyle: false)

            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .frame(height: 385)
        .background(Color(.secondarySystemGroupedBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(settings.colorTheme.accentColor.opacity(0.28), lineWidth: 1.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.1), radius: 12, y: 6)
    }

    @ViewBuilder
    private func masteryProgressPill(onDarkCard: Bool) -> some View {
        if word.isMastered {
            Label("Mastered", systemImage: "checkmark.seal.fill")
                .font(.caption2.weight(.bold))
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(onDarkCard ? AppTheme.oliveSage : AppTheme.oliveSage.opacity(0.18))
                .foregroundStyle(onDarkCard ? .white : AppTheme.oliveSage)
                .clipShape(Capsule())
        } else {
            let arFilled = min(max(word.arToEnStreak, 0), 3)
            let enFilled = min(max(word.enToArStreak, 0), 3)
            HStack(spacing: 6) {
                Text("AR \(arFilled)/3")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(arFilled >= 3 ? (onDarkCard ? settings.colorTheme.highlightGold : AppTheme.oliveSage) : (onDarkCard ? .white.opacity(0.9) : .secondary))
                Text("•")
                    .font(.caption2)
                    .foregroundStyle(onDarkCard ? .white.opacity(0.45) : .secondary.opacity(0.5))
                Text("EN \(enFilled)/3")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(enFilled >= 3 ? (onDarkCard ? settings.colorTheme.highlightGold : AppTheme.oliveSage) : (onDarkCard ? .white.opacity(0.9) : .secondary))
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(onDarkCard ? Color.white.opacity(0.14) : Color(.tertiarySystemFill))
            .clipShape(Capsule())
        }
    }

    @ViewBuilder
    private func counterpartBanner(lightStyle: Bool) -> some View {
        let altKey = "card-alt-\(word.id.uuidString)-\(lightStyle ? "f" : "b")"
        let speakingAlt = audioManager.isSpeakingTTS && audioManager.activeTTSKey == altKey
        HStack(spacing: 8) {
            Text(word.counterpartGenderTag)
                .font(.caption2.weight(.bold))
                .foregroundStyle(lightStyle ? settings.colorTheme.highlightGold : settings.colorTheme.accentColor)
            Text(word.counterpartFranco)
                .font(.caption.weight(.bold))
                .foregroundStyle(lightStyle ? .white : .primary)
            if !word.counterpartPronunciation.isEmpty {
                Text("• \(word.counterpartPronunciation)")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(lightStyle ? .white.opacity(0.8) : .secondary)
                    .lineLimit(1)
            }
            Button {
                Haptics.tap()
                audioManager.speakArabic(
                    arabicScript: word.counterpartArabicScript,
                    franco: word.counterpartFranco,
                    key: altKey
                )
            } label: {
                Image(systemName: speakingAlt ? "stop.circle.fill" : "speaker.wave.2.fill")
                    .font(.caption)
                    .foregroundStyle(lightStyle ? .white : settings.colorTheme.accentColor)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(lightStyle ? .white.opacity(0.14) : Color(.tertiarySystemFill))
        .clipShape(Capsule())
    }

    @ViewBuilder
    private func audioButton(lightStyle: Bool) -> some View {
        let ttsKey = "card-\(word.id.uuidString)-\(lightStyle ? "f" : "b")"
        let slowKey = "card-slow-\(word.id.uuidString)-\(lightStyle ? "f" : "b")"
        let speakingNormal = audioManager.isSpeakingTTS && audioManager.activeTTSKey == ttsKey
        let speakingSlow = audioManager.isSpeakingTTS && audioManager.activeTTSKey == slowKey

        HStack(spacing: 8) {
            if let fileName = word.audioFileName, word.hasAudio {
                let playingThis = audioManager.isPlaying && audioManager.activeFileName == fileName
                Button {
                    Haptics.tap()
                    audioManager.play(fileName: fileName)
                } label: {
                    Label(
                        playingThis ? "Playing..." : "Custom Audio",
                        systemImage: playingThis ? "stop.circle.fill" : "mic.fill"
                    )
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 13)
                    .padding(.vertical, 8)
                    .background(lightStyle ? .white.opacity(0.22) : AppTheme.oliveSage.opacity(0.16))
                    .foregroundStyle(lightStyle ? .white : AppTheme.oliveSage)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            Button {
                Haptics.tap()
                audioManager.speakArabic(
                    arabicScript: word.arabicScript,
                    franco: word.franco,
                    key: ttsKey,
                    slow: false
                )
            } label: {
                Label(
                    speakingNormal ? "Stop" : "Robot",
                    systemImage: speakingNormal ? "stop.circle.fill" : "speaker.wave.2.fill"
                )
                .font(.caption.weight(.bold))
                .padding(.horizontal, 13)
                .padding(.vertical, 8)
                .background(lightStyle ? .white.opacity(0.16) : settings.colorTheme.accentColor.opacity(0.14))
                .foregroundStyle(lightStyle ? .white : settings.colorTheme.accentColor)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Button {
                Haptics.tap()
                audioManager.speakArabic(
                    arabicScript: word.arabicScript,
                    franco: word.franco,
                    key: slowKey,
                    slow: true
                )
            } label: {
                Image(systemName: speakingSlow ? "stop.circle.fill" : "tortoise.fill")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8)
                    .background(lightStyle ? .white.opacity(0.14) : Color(.tertiarySystemFill))
                    .foregroundStyle(lightStyle ? .white.opacity(0.9) : .secondary)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Slow robot pronunciation")
        }
        .padding(.top, 4)
    }
}
