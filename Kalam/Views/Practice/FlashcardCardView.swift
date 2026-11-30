import SwiftUI

struct FlashcardCardView: View {
    @Environment(AudioManager.self) private var audioManager

    let word: VocabWord
    let isFlipped: Bool
    let englishFirst: Bool
    let onTap: () -> Void

    var body: some View {
        ZStack {
            frontFace
                .opacity(isFlipped ? 0 : 1)
                .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))

            backFace
                .opacity(isFlipped ? 1 : 0)
                .rotation3DEffect(.degrees(isFlipped ? 0 : -180), axis: (x: 0, y: 1, z: 0))
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.78), value: isFlipped)
        .onTapGesture {
            onTap()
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

                Spacer()

                if word.difficultyScore >= 5 {
                    Label("Focus", systemImage: "flame.fill")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(AppTheme.terracotta)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
            }

            Spacer()

            if englishFirst {
                Text(word.meaning)
                    .font(.title.weight(.bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)

                Text("How do you say this in Egyptian Arabic?")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
            } else {
                if !word.arabicScript.isEmpty {
                    Text(word.arabicScript)
                        .font(.system(size: 40, weight: .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .environment(\.layoutDirection, .rightToLeft)
                }

                Text(word.franco)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(AppTheme.desertGold)
                    .multilineTextAlignment(.center)

                audioButton(lightStyle: true)
            }

            Spacer()

            Label("Tap card to flip", systemImage: "hand.tap")
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.65))
        }
        .padding(24)
        .frame(maxWidth: .infinity, minHeight: 340, maxHeight: 400)
        .background(AppTheme.cardGradient)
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

                Spacer()

                Text("Streak: \(word.streak)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.nileTeal)
            }

            Spacer()

            if !word.arabicScript.isEmpty {
                Text(word.arabicScript)
                    .font(.system(size: 32, weight: .bold))
                    .multilineTextAlignment(.center)
                    .environment(\.layoutDirection, .rightToLeft)
            }

            Text(word.franco)
                .font(.title3.weight(.bold))
                .foregroundStyle(AppTheme.nileTeal)
                .multilineTextAlignment(.center)

            if !word.pronunciation.isEmpty {
                Text(word.pronunciation)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.terracotta)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(AppTheme.terracotta.opacity(0.12))
                    .clipShape(Capsule())
            }

            Divider()
                .padding(.vertical, 4)

            Text(word.meaning)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)

            if !word.notes.isEmpty {
                Text(word.notes)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }

            audioButton(lightStyle: false)

            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, minHeight: 340, maxHeight: 400)
        .background(Color(.secondarySystemGroupedBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(AppTheme.nileTeal.opacity(0.2), lineWidth: 1.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.1), radius: 12, y: 6)
    }

    @ViewBuilder
    private func audioButton(lightStyle: Bool) -> some View {
        if let fileName = word.audioFileName, word.hasAudio {
            let playingThis = audioManager.isPlaying && audioManager.activeFileName == fileName
            Button {
                audioManager.play(fileName: fileName)
            } label: {
                Label(
                    playingThis ? "Playing..." : "Listen",
                    systemImage: playingThis ? "stop.circle.fill" : "speaker.wave.2.fill"
                )
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(lightStyle ? .white.opacity(0.18) : AppTheme.nileTeal.opacity(0.14))
                .foregroundStyle(lightStyle ? .white : AppTheme.nileTeal)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
    }
}
