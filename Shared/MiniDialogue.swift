import Foundation
import SwiftData

/// A single turn in a real-life Egyptian Arabic mini-conversation.
struct DialogueLine: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var speaker: String       // e.g. "You" or "Her"
    var franco: String
    var pronunciation: String
    var arabicScript: String
    var meaning: String
}

/// 2–4 line combo phrases and call-and-response mini-dialogues.
@Model
final class MiniDialogue {
    var id: UUID
    var title: String
    var situation: String
    var iconName: String
    var linesJSON: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        situation: String,
        iconName: String = "bubble.left.and.bubble.right.fill",
        lines: [DialogueLine],
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.situation = situation
        self.iconName = iconName
        let encoded = (try? JSONEncoder().encode(lines)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
        self.linesJSON = encoded
        self.createdAt = createdAt
    }

    var lines: [DialogueLine] {
        get {
            guard let data = linesJSON.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode([DialogueLine].self, from: data) else {
                return []
            }
            return decoded
        }
        set {
            if let data = try? JSONEncoder().encode(newValue),
               let json = String(data: data, encoding: .utf8) {
                linesJSON = json
            }
        }
    }
}

enum DialogueSeedData {
    static let hasSeededDialoguesKey = "kalam.database.hasSeededDialogues.v1"

    @MainActor
    static func seedIfNeeded(in context: ModelContext) {
        let existingCount = (try? context.fetchCount(FetchDescriptor<MiniDialogue>())) ?? 0
        guard existingCount == 0 && !AppGroup.sharedDefaults.bool(forKey: hasSeededDialoguesKey) else {
            return
        }

        let base = Date()
        for (idx, dialogue) in starterDialogues.enumerated() {
            dialogue.createdAt = base.addingTimeInterval(Double(-idx))
            context.insert(dialogue)
        }
        try? context.save()
        AppGroup.sharedDefaults.set(true, forKey: hasSeededDialoguesKey)
    }

    static var starterDialogues: [MiniDialogue] {
        [
            MiniDialogue(
                title: "Safe Travels & Welcome Back",
                situation: "Before and after a trip",
                iconName: "airplane",
                lines: [
                    DialogueLine(
                        speaker: "You",
                        franco: "Tewsaly bel salama 😚",
                        pronunciation: "Tew-sa-lee bel sa-la-ma",
                        arabicScript: "توصلي بالسلامة",
                        meaning: "Arrive safely (to her)"
                    ),
                    DialogueLine(
                        speaker: "Her",
                        franco: "Allah yesalemek!",
                        pronunciation: "Al-lah ye-sal-lem-ek",
                        arabicScript: "الله يسلمك",
                        meaning: "May God keep you safe"
                    ),
                    DialogueLine(
                        speaker: "You (on arrival)",
                        franco: "7amdellah 3al salama!",
                        pronunciation: "Ham-del-lah al sa-la-ma",
                        arabicScript: "الحمد لله على السلامة",
                        meaning: "Welcome back / glad you arrived safely!"
                    )
                ]
            ),
            MiniDialogue(
                title: "Morning Check-In",
                situation: "Everyday Egyptian greeting",
                iconName: "sun.max.fill",
                lines: [
                    DialogueLine(
                        speaker: "You",
                        franco: "Saba7 el kheir! 3amla eh?",
                        pronunciation: "Sa-bah el khayr! Am-la eh?",
                        arabicScript: "صباح الخير! عاملة إيه؟",
                        meaning: "Good morning! How are you? (to a girl)"
                    ),
                    DialogueLine(
                        speaker: "Her",
                        franco: "El7amdulillah, enta 3amil eh?",
                        pronunciation: "El-ham-du-lil-lah, en-ta aa-mil eh?",
                        arabicScript: "الحمد لله، إنت عامل إيه؟",
                        meaning: "Thank God, how are you? (to a guy)"
                    ),
                    DialogueLine(
                        speaker: "You",
                        franco: "El7amdulillah, wana kaman!",
                        pronunciation: "El-ham-du-lil-lah, wa-na ka-man",
                        arabicScript: "الحمد لله، وأنا كمان",
                        meaning: "Doing well, me too!"
                    )
                ]
            ),
            MiniDialogue(
                title: "Dinner Compliments",
                situation: "Eating together",
                iconName: "fork.knife",
                lines: [
                    DialogueLine(
                        speaker: "Her",
                        franco: "Sa7a w hana!",
                        pronunciation: "Sa-ha wa ha-na",
                        arabicScript: "صحة وهنا",
                        meaning: "Bon appétit / health and happiness!"
                    ),
                    DialogueLine(
                        speaker: "You",
                        franco: "Shukran! El akl 7elw awi!",
                        pronunciation: "Shuk-ran! El akl helw a-wee",
                        arabicScript: "شكراً! الأكل حلو أوي",
                        meaning: "Thank you! The food is really delicious!"
                    ),
                    DialogueLine(
                        speaker: "Her",
                        franco: "Yalla, kol!",
                        pronunciation: "Yal-la, kol",
                        arabicScript: "يلا، كُل",
                        meaning: "Come on, eat!"
                    )
                ]
            ),
            MiniDialogue(
                title: "Sweet Compliment",
                situation: "Flirting & romance",
                iconName: "heart.fill",
                lines: [
                    DialogueLine(
                        speaker: "You",
                        franco: "Enty gamila ya amira",
                        pronunciation: "En-tee ga-mee-la ya a-mee-ra",
                        arabicScript: "إنتي جميلة يا أميرة",
                        meaning: "You're beautiful, princess"
                    ),
                    DialogueLine(
                        speaker: "Her",
                        franco: "Shukran ya 7abibi!",
                        pronunciation: "Shuk-ran ya ha-bee-bee",
                        arabicScript: "شكراً يا حبيبي",
                        meaning: "Thank you my love!"
                    ),
                    DialogueLine(
                        speaker: "You",
                        franco: "Ba7ebik! Momken boosa?",
                        pronunciation: "Ba-heb-ik! Mom-ken boo-sa?",
                        arabicScript: "بحبك! ممكن بوسة؟",
                        meaning: "I love you! Can I have a kiss?"
                    )
                ]
            ),
            MiniDialogue(
                title: "After a Haircut or Shower",
                situation: "Classic Egyptian blessing",
                iconName: "scissors",
                lines: [
                    DialogueLine(
                        speaker: "You",
                        franco: "Na3eeman!",
                        pronunciation: "Na-ee-man",
                        arabicScript: "نعيماً",
                        meaning: "Looking fresh! (after haircut/shower)"
                    ),
                    DialogueLine(
                        speaker: "Her",
                        franco: "Allah yen3em 3aleik!",
                        pronunciation: "Al-lah yen-em a-layk",
                        arabicScript: "الله ينعم عليك",
                        meaning: "May God bless you too!"
                    )
                ]
            ),
            MiniDialogue(
                title: "Checking In When Tired",
                situation: "Being caring",
                iconName: "moon.stars.fill",
                lines: [
                    DialogueLine(
                        speaker: "You",
                        franco: "Malik? Enty kwayesa?",
                        pronunciation: "Ma-lik? En-tee kwa-ye-sa?",
                        arabicScript: "مالك؟ إنتي كويسة؟",
                        meaning: "What's wrong (girl)? Are you okay?"
                    ),
                    DialogueLine(
                        speaker: "Her",
                        franco: "Ana ta3bana shwaya",
                        pronunciation: "A-na ta-ba-na shwa-ya",
                        arabicScript: "أنا تعبانة شوية",
                        meaning: "I'm a little tired"
                    ),
                    DialogueLine(
                        speaker: "You",
                        franco: "Ana asif, ta3ali hena",
                        pronunciation: "A-na aa-sif, ta-aa-lee he-na",
                        arabicScript: "أنا آسف، تعالي هنا",
                        meaning: "I'm sorry, come here (to a girl)"
                    )
                ]
            ),
            MiniDialogue(
                title: "Playful Teasing",
                situation: "Joking around",
                iconName: "face.smiling.inverse",
                lines: [
                    DialogueLine(
                        speaker: "You",
                        franco: "El bint dee magnoona!",
                        pronunciation: "El bint dee mag-noo-na",
                        arabicScript: "البنت دي مجنونة",
                        meaning: "This girl is crazy!"
                    ),
                    DialogueLine(
                        speaker: "Her",
                        franco: "Bas! Khalas kefaya!",
                        pronunciation: "Bas! Kha-las ke-fa-ya",
                        arabicScript: "بس! خلاص كفاية",
                        meaning: "Stop! Enough already!"
                    ),
                    DialogueLine(
                        speaker: "You",
                        franco: "Mashi mashi, akeed!",
                        pronunciation: "Ma-shee ma-shee, a-keed",
                        arabicScript: "ماشي ماشي، أكيد",
                        meaning: "Okay okay, definitely!"
                    )
                ]
            )
        ]
    }
}
