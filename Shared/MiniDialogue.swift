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
        if existingCount == 0 && !AppGroup.sharedDefaults.bool(forKey: hasSeededDialoguesKey) {
            let base = Date()
            for (idx, dialogue) in starterDialogues.enumerated() {
                dialogue.createdAt = base.addingTimeInterval(Double(-idx))
                context.insert(dialogue)
            }
            try? context.save()
            AppGroup.sharedDefaults.set(true, forKey: hasSeededDialoguesKey)
        }

        upgradeStarterDialoguePronunciationsIfNeeded(in: context)
    }

    /// Updates starter dialogue lines to the clearer CAPS-stressed phonetic guides.
    @MainActor
    static func upgradeStarterDialoguePronunciationsIfNeeded(in context: ModelContext) {
        let key = "kalam.database.upgradedDialoguePronunciations.v2"
        guard !AppGroup.sharedDefaults.bool(forKey: key) else { return }

        let starterByTitle = Dictionary(uniqueKeysWithValues: starterDialogues.map { ($0.title, $0.lines) })
        let existing = (try? context.fetch(FetchDescriptor<MiniDialogue>())) ?? []
        var changed = false
        for dialogue in existing {
            if let updatedLines = starterByTitle[dialogue.title] {
                dialogue.lines = updatedLines
                changed = true
            }
        }
        if changed {
            try? context.save()
        }
        AppGroup.sharedDefaults.set(true, forKey: key)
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
                        pronunciation: "tow-SAH-lee bes-sah-LAH-mah",
                        arabicScript: "توصلي بالسلامة",
                        meaning: "Arrive safely (to her)"
                    ),
                    DialogueLine(
                        speaker: "Her",
                        franco: "Allah yesalemek!",
                        pronunciation: "al-LAH yeh-sal-LEM-ek",
                        arabicScript: "الله يسلمك",
                        meaning: "May God keep you safe"
                    ),
                    DialogueLine(
                        speaker: "You (on arrival)",
                        franco: "7amdellah 3al salama!",
                        pronunciation: "ham-DEL-lah as-sah-LAH-mah",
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
                        pronunciation: "sah-BAH el-khayr! AM-lah ay?",
                        arabicScript: "صباح الخير! عاملة إيه؟",
                        meaning: "Good morning! How are you? (to a girl)"
                    ),
                    DialogueLine(
                        speaker: "Her",
                        franco: "El7amdulillah, enta 3amil eh?",
                        pronunciation: "el-HAM-doo-lil-LAH, EN-tah AA-mil ay?",
                        arabicScript: "الحمد لله، إنت عامل إيه؟",
                        meaning: "Thank God, how are you? (to a guy)"
                    ),
                    DialogueLine(
                        speaker: "You",
                        franco: "El7amdulillah, wana kaman!",
                        pronunciation: "el-HAM-doo-lil-LAH, WAH-nah kah-MAHN",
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
                        pronunciation: "SAH-hah weh HAH-nah",
                        arabicScript: "صحة وهنا",
                        meaning: "Bon appétit / health and happiness!"
                    ),
                    DialogueLine(
                        speaker: "You",
                        franco: "Shukran! El akl 7elw awi!",
                        pronunciation: "SHUK-rahn! el-AHKL helw AH-wee",
                        arabicScript: "شكراً! الأكل حلو أوي",
                        meaning: "Thank you! The food is really delicious!"
                    ),
                    DialogueLine(
                        speaker: "Her",
                        franco: "Yalla, kol!",
                        pronunciation: "YAH-lah, kohl",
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
                        pronunciation: "EN-tee gah-MEE-lah yah ah-MEE-rah",
                        arabicScript: "إنتي جميلة يا أميرة",
                        meaning: "You're beautiful, princess"
                    ),
                    DialogueLine(
                        speaker: "Her",
                        franco: "Shukran ya 7abibi!",
                        pronunciation: "SHUK-rahn yah hah-BEE-bee",
                        arabicScript: "شكراً يا حبيبي",
                        meaning: "Thank you my love!"
                    ),
                    DialogueLine(
                        speaker: "You",
                        franco: "Ba7ebik! Momken boosa?",
                        pronunciation: "bah-HEB-bik! MOM-kin BOO-sah?",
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
                        pronunciation: "nah-EE-mahn",
                        arabicScript: "نعيماً",
                        meaning: "Looking fresh! (after haircut/shower)"
                    ),
                    DialogueLine(
                        speaker: "Her",
                        franco: "Allah yen3em 3aleik!",
                        pronunciation: "al-LAH YEN-em ah-LAYK",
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
                        pronunciation: "MAH-lik? EN-tee kwah-YEH-sah?",
                        arabicScript: "مالك؟ إنتي كويسة؟",
                        meaning: "What's wrong (girl)? Are you okay?"
                    ),
                    DialogueLine(
                        speaker: "Her",
                        franco: "Ana ta3bana shwaya",
                        pronunciation: "AH-nah tah-BAH-nah shwah-YAH",
                        arabicScript: "أنا تعبانة شوية",
                        meaning: "I'm a little tired"
                    ),
                    DialogueLine(
                        speaker: "You",
                        franco: "Ana asif, ta3ali hena",
                        pronunciation: "AH-nah AA-sif, tah-AA-lee HEH-nah",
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
                        pronunciation: "el-BINT dee mag-NOO-nah",
                        arabicScript: "البنت دي مجنونة",
                        meaning: "This girl is crazy!"
                    ),
                    DialogueLine(
                        speaker: "Her",
                        franco: "Bas! Khalas kefaya!",
                        pronunciation: "bahss! khah-LAHS keh-FAH-yah",
                        arabicScript: "بس! خلاص كفاية",
                        meaning: "Stop! Enough already!"
                    ),
                    DialogueLine(
                        speaker: "You",
                        franco: "Mashi mashi, akeed!",
                        pronunciation: "MAH-shee MAH-shee, ah-KEED",
                        arabicScript: "ماشي ماشي، أكيد",
                        meaning: "Okay okay, definitely!"
                    )
                ]
            )
        ]
    }
}
