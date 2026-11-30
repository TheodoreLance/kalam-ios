import SwiftData
import SwiftUI

/// Quick slide-up reference sheet for Egyptian Franco-Arabic (Arabizi) numbers & sounds,
/// pulling live examples straight from the user's own vocabulary vault.
struct FrancoCheatSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AudioManager.self) private var audioManager
    @Environment(AppSettings.self) private var settings
    @Query private var words: [VocabWord]

    private struct FrancoRule: Identifiable {
        let id: String
        let symbol: String
        let arabicLetter: String
        let soundTitle: String
        let tip: String
        let matchTokens: [String]
        let fallbackExamples: [(String, String)]
    }

    private let rules: [FrancoRule] = [
        FrancoRule(
            id: "2",
            symbol: "2",
            arabicLetter: "ق / أ",
            soundTitle: "Glottal Stop (Pause)",
            tip: "A quick catch in your throat—exactly like the pause in \"uh-oh\". In Egyptian Arabic, classical Qaf (ق) turns into this stop.",
            matchTokens: ["2"],
            fallbackExamples: [("Bo2", "Mouth"), ("Da2n", "Chin"), ("2amees", "Shirt")]
        ),
        FrancoRule(
            id: "3",
            symbol: "3",
            arabicLetter: "ع",
            soundTitle: "Deep Throat \"A\"",
            tip: "Tighten the back of your throat while saying \"ah\"—imagine the doctor saying \"say ah\" from deep in the throat.",
            matchTokens: ["3"],
            fallbackExamples: [("3amla eh", "How are you?"), ("3eyn", "Eye"), ("3ashan", "Because")]
        ),
        FrancoRule(
            id: "7",
            symbol: "7",
            arabicLetter: "ح",
            soundTitle: "Sharp Breathy \"H\"",
            tip: "Stronger than an English H—like breathing warm air onto glasses to fog them up, or sighing after spicy food.",
            matchTokens: ["7"],
            fallbackExamples: [("Ba7ebik", "I love you"), ("Saba7 el kheir", "Good morning"), ("7ala2", "Piercing")]
        ),
        FrancoRule(
            id: "kh",
            symbol: "5 / kh",
            arabicLetter: "خ",
            soundTitle: "Raspy \"Kh\"",
            tip: "Gentle throat-clearing sound, like the \"ch\" in Bach or Scottish \"loch\".",
            matchTokens: ["kh", "5"],
            fallbackExamples: [("Khalas", "Enough"), ("Khad", "Cheek"), ("Akh", "Brother")]
        ),
        FrancoRule(
            id: "gh",
            symbol: "gh / 8",
            arabicLetter: "غ",
            soundTitle: "Gargled \"R\"",
            tip: "Like a soft French R or gentle gargle at the back of your throat—the voiced twin of \"kh\".",
            matchTokens: ["gh", "8"],
            fallbackExamples: [("Ghata", "Blanket"), ("Ghalat", "Wrong")]
        ),
        FrancoRule(
            id: "g",
            symbol: "G",
            arabicLetter: "ج",
            soundTitle: "Egyptian Hard \"G\"",
            tip: "Egypt's signature sound! While other dialects say \"J\" (Jamil), Egyptians pronounce ج as a hard \"G\" (Gamil, Gezma, Gibna).",
            matchTokens: ["g"],
            fallbackExamples: [("Gamila", "Beautiful"), ("Gibna", "Cheese"), ("Gezma", "Shoes")]
        )
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Text("Egyptians use numbers in text to represent Arabic sounds that don't exist in the English alphabet.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)

                    ForEach(rules) { rule in
                        ruleCard(rule)
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Franco-Arabic Guide")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func ruleCard(_ rule: FrancoRule) -> some View {
        let matchingWords = matchingVaultWords(for: rule)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                VStack(spacing: 2) {
                    Text(rule.symbol)
                        .font(.system(size: settings.scaled(22), weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    Text(rule.arabicLetter)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white.opacity(0.85))
                }
                .frame(width: 72, height: 60)
                .background(settings.colorTheme.cardGradient)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(rule.soundTitle)
                        .font(.system(size: settings.scaled(17), weight: .bold))
                    Text(rule.tip)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Text("From Your Word Vault")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)

                if !matchingWords.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(matchingWords) { word in
                                Button {
                                    if let file = word.audioFileName, word.hasAudio {
                                        Haptics.tap()
                                        audioManager.play(fileName: file)
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(word.franco)
                                                .font(.subheadline.weight(.bold))
                                                .foregroundStyle(.primary)
                                            Text(word.meaning)
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                        if word.hasAudio {
                                            Image(systemName: "speaker.wave.2.fill")
                                                .font(.caption)
                                                .foregroundStyle(settings.colorTheme.accentColor)
                                        }
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Color(.tertiarySystemGroupedBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                } else {
                    HStack(spacing: 8) {
                        ForEach(rule.fallbackExamples, id: \.0) { example in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(example.0)
                                    .font(.subheadline.weight(.bold))
                                Text(example.1)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color(.tertiarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func matchingVaultWords(for rule: FrancoRule) -> [VocabWord] {
        let hits = words.filter { word in
            let lower = word.franco.lowercased()
            if rule.id == "g" {
                return lower.contains("g") && !lower.contains("gh")
            }
            return rule.matchTokens.contains { lower.contains($0) }
        }
        return Array(hits.prefix(5))
    }
}
