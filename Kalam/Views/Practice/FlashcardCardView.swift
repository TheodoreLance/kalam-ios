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
        .animation(.spring(response: 0.42, dampingFraction: 0.78), value: isFlipped)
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

                if word.difficultyScore >= 5 {
                    Label("Focus", systemImage: "flame.fill")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(settings.colorTheme.accentColor)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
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
        .frame(maxWidth: .infinity, minHeight: 350, maxHeight: 420)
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

                Text("Streak: \(word.streak)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(settings.colorTheme.secondaryAccent)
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
        .frame(maxWidth: .infinity, minHeight: 350, maxHeight: 420)
        .background(Color(.secondarySystemGroupedBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(settings.colorTheme.accentColor.opacity(0.28), lineWidth: 1.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.1), radius: 12, y: 6)
    }

    @ViewBuilder
    private func audioButton(lightStyle: Bool) -> some View {
        if let fileName = word.audioFileName, word.hasAudio {
            let playingThis = audioManager.isPlaying && audioManager.activeFileName == fileName
            Button {
                Haptics.tap()
                audioManager.play(fileName: fileName)
            } label: {
                Label(
                    playingThis ? "Playing..." : "Listen",
                    systemImage: playingThis ? "stop.circle.fill" : "speaker.wave.2.fill"
                )
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(lightStyle ? .white.opacity(0.18) : settings.colorTheme.accentColor.opacity(0.14))
                .foregroundStyle(lightStyle ? .white : settings.colorTheme.accentColor)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
    }
}
