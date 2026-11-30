import Foundation
import SwiftData

/// Seeds the user's initial Egyptian Arabic vocabulary into SwiftData on first launch.
enum SeedData {
    struct Entry {
        let franco: String
        let pronunciation: String
        let arabicScript: String
        let meaning: String
        let notes: String
        let category: WordCategory
    }

    @MainActor
    static func seedIfNeeded(in context: ModelContext) {
        let defaults = AppGroup.sharedDefaults
        let existingCount = (try? context.fetchCount(FetchDescriptor<VocabWord>())) ?? 0

        if existingCount == 0 && !defaults.bool(forKey: AppGroup.hasSeededKey) {
            insertAllSeedWords(into: context)
            defaults.set(true, forKey: AppGroup.hasSeededKey)
        }

        backfillStarterGendersIfNeeded(in: context)
    }

    /// Ensures existing v1.0 databases automatically get Masculine/Feminine
    /// badges on starter words without overwriting custom user edits.
    @MainActor
    static func backfillStarterGendersIfNeeded(in context: ModelContext) {
        let key = "kalam.database.backfilledGenders.v1"
        guard !AppGroup.sharedDefaults.bool(forKey: key) else { return }

        let words = (try? context.fetch(FetchDescriptor<VocabWord>())) ?? []
        var changed = false
        for word in words where word.gender == .neutral {
            let normalized = word.franco.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            if let inferred = starterGenderMap[normalized] {
                word.gender = inferred
                changed = true
            }
        }
        if changed {
            try? context.save()
        }
        AppGroup.sharedDefaults.set(true, forKey: key)
    }

    static let starterGenderMap: [String: WordGender] = [
        "tewsaly bel salama": .feminine,
        "allah yesalemek": .feminine,
        "3amla eh": .feminine,
        "3amil eh": .masculine,
        "kefik": .feminine,
        "ana asif": .masculine,
        "ana ta3ban": .masculine,
        "malik": .feminine,
        "malak": .masculine,
        "enty gamila": .feminine,
        "gamil": .masculine,
        "gamila": .feminine,
        "lateefa": .feminine,
        "ba7ebik": .feminine,
        "amira": .feminine,
        "sa7bety": .feminine,
        "el bint dee magnoona": .feminine,
        "magnoon": .masculine,
        "ta3ala (m) / ta3ali (f)": .both,
        "ana raye7": .masculine,
        "ragel": .masculine,
        "akh": .masculine
    ]

    /// Re-adds any missing starter words without overwriting custom edits or recordings.
    @MainActor
    static func restoreMissingSeedWords(in context: ModelContext) -> Int {
        let existing = (try? context.fetch(FetchDescriptor<VocabWord>())) ?? []
        let existingKeys = Set(existing.map { $0.franco.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) })

        var added = 0
        for entry in allEntries {
            let key = entry.franco.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            if !existingKeys.contains(key) {
                let word = VocabWord(
                    franco: entry.franco,
                    pronunciation: entry.pronunciation,
                    arabicScript: entry.arabicScript,
                    meaning: entry.meaning,
                    notes: entry.notes,
                    category: entry.category.rawValue
                )
                context.insert(word)
                added += 1
            }
        }
        try? context.save()
        return added
    }

    @MainActor
    private static func insertAllSeedWords(into context: ModelContext) {
        let baseDate = Date()
        for (index, entry) in allEntries.enumerated() {
            let word = VocabWord(
                franco: entry.franco,
                pronunciation: entry.pronunciation,
                arabicScript: entry.arabicScript,
                meaning: entry.meaning,
                notes: entry.notes,
                category: entry.category.rawValue,
                createdAt: baseDate.addingTimeInterval(Double(-index))
            )
            context.insert(word)
        }
        try? context.save()
    }

    static let allEntries: [Entry] = [
        // MARK: - Greetings & Common Phrases
        Entry(
            franco: "7amdellah 3al salama",
            pronunciation: "Ham-del-lah al sa-la-ma",
            arabicScript: "الحمد لله على السلامة",
            meaning: "Welcome back / glad you arrived safely",
            notes: "For when someone travels 😚",
            category: .greetings
        ),
        Entry(
            franco: "Tewsaly bel salama",
            pronunciation: "Tew-sa-lee bel sa-la-ma",
            arabicScript: "توصلي بالسلامة",
            meaning: "Arrive safely (to a female)",
            notes: "Said before someone travels",
            category: .greetings
        ),
        Entry(
            franco: "Allah yesalemek",
            pronunciation: "Al-lah ye-sal-lem-ek",
            arabicScript: "الله يسلمك",
            meaning: "May God keep you safe",
            notes: "Response to travel/safety wishes 🙃",
            category: .greetings
        ),
        Entry(
            franco: "3amla eh",
            pronunciation: "Am-la eh",
            arabicScript: "عاملة إيه",
            meaning: "How are you? (girl)",
            notes: "Egyptian Arabic (feminine)",
            category: .greetings
        ),
        Entry(
            franco: "3amil eh",
            pronunciation: "Aa-mil eh",
            arabicScript: "عامل إيه",
            meaning: "How are you? (guy)",
            notes: "Egyptian Arabic (masculine)",
            category: .greetings
        ),
        Entry(
            franco: "Kefik",
            pronunciation: "Kay-fik",
            arabicScript: "كيفك",
            meaning: "How are you?",
            notes: "Typically Levantine; Egyptians use 3amla eh",
            category: .greetings
        ),
        Entry(
            franco: "Saba7 el kheir",
            pronunciation: "Sa-bah el khayr",
            arabicScript: "صباح الخير",
            meaning: "Good morning",
            notes: "",
            category: .greetings
        ),
        Entry(
            franco: "El7amdulillah",
            pronunciation: "El-ham-du-lil-lah",
            arabicScript: "الحمد لله",
            meaning: "Thank God / doing well",
            notes: "(Ehmdilallah)",
            category: .greetings
        ),
        Entry(
            franco: "Shukran",
            pronunciation: "Shuk-ran",
            arabicScript: "شكراً",
            meaning: "Thank you",
            notes: "",
            category: .greetings
        ),
        Entry(
            franco: "Aywa",
            pronunciation: "Ay-wa",
            arabicScript: "أيوه",
            meaning: "Exactly / yeah",
            notes: "",
            category: .greetings
        ),
        Entry(
            franco: "Mashi",
            pronunciation: "Ma-shee",
            arabicScript: "ماشي",
            meaning: "Okay",
            notes: "",
            category: .greetings
        ),
        Entry(
            franco: "Akeed",
            pronunciation: "A-keed",
            arabicScript: "أكيد",
            meaning: "Definitely",
            notes: "",
            category: .greetings
        ),
        Entry(
            franco: "Wana kaman",
            pronunciation: "Wa-na ka-man",
            arabicScript: "وأنا كمان",
            meaning: "Me too",
            notes: "",
            category: .greetings
        ),
        Entry(
            franco: "Na3eeman",
            pronunciation: "Na-ee-man",
            arabicScript: "نعيماً",
            meaning: "Looking fresh / blessing",
            notes: "Said after a haircut or shower",
            category: .greetings
        ),
        Entry(
            franco: "Sa7a w hana",
            pronunciation: "Sa-ha wa ha-na",
            arabicScript: "صحة وهنا",
            meaning: "Bon appétit / health and happiness",
            notes: "Said when someone's eating",
            category: .greetings
        ),
        Entry(
            franco: "Ana asif",
            pronunciation: "A-na aa-sif",
            arabicScript: "أنا آسف",
            meaning: "I'm sorry",
            notes: "",
            category: .greetings
        ),
        Entry(
            franco: "Ana ta3ban",
            pronunciation: "A-na ta-ban",
            arabicScript: "أنا تعبان",
            meaning: "I'm tired",
            notes: "",
            category: .greetings
        ),
        Entry(
            franco: "Malik",
            pronunciation: "Ma-lik",
            arabicScript: "مالك",
            meaning: "What's wrong? (woman)",
            notes: "Feminine form",
            category: .greetings
        ),
        Entry(
            franco: "Malak",
            pronunciation: "Ma-lak",
            arabicScript: "مالك",
            meaning: "What's wrong? (man)",
            notes: "Masculine form",
            category: .greetings
        ),

        // MARK: - Compliments & Romance
        Entry(
            franco: "Enty gamila",
            pronunciation: "En-tee ga-mee-la",
            arabicScript: "إنتي جميلة",
            meaning: "You're beautiful",
            notes: "",
            category: .romance
        ),
        Entry(
            franco: "Gamil",
            pronunciation: "Ga-meel",
            arabicScript: "جميل",
            meaning: "Beautiful / handsome (male)",
            notes: "Masculine form",
            category: .romance
        ),
        Entry(
            franco: "Gamila",
            pronunciation: "Ga-mee-la",
            arabicScript: "جميلة",
            meaning: "Beautiful (female)",
            notes: "Feminine form",
            category: .romance
        ),
        Entry(
            franco: "Lateefa",
            pronunciation: "La-tee-fa",
            arabicScript: "لطيفة",
            meaning: "Cute / nice",
            notes: "",
            category: .romance
        ),
        Entry(
            franco: "Sanya",
            pronunciation: "San-ya",
            arabicScript: "ثانية",
            meaning: "One second / brilliant (note)",
            notes: "In Egyptian Arabic, \"sanya\" means \"one second\" — for brilliant/smart, use Shater (m) / Shatra (f)",
            category: .romance
        ),
        Entry(
            franco: "Bravo",
            pronunciation: "Bra-vo",
            arabicScript: "برافو",
            meaning: "Good job",
            notes: "",
            category: .romance
        ),
        Entry(
            franco: "Boosa",
            pronunciation: "Boo-sa",
            arabicScript: "بوسة",
            meaning: "Kiss",
            notes: "",
            category: .romance
        ),
        Entry(
            franco: "Ba7ebik",
            pronunciation: "Ba-heb-ik",
            arabicScript: "بحبك",
            meaning: "I love you (to a female)",
            notes: "",
            category: .romance
        ),
        Entry(
            franco: "Amira",
            pronunciation: "A-mee-ra",
            arabicScript: "أميرة",
            meaning: "Princess",
            notes: "",
            category: .romance
        ),
        Entry(
            franco: "Sa7bety",
            pronunciation: "Sah-be-tee",
            arabicScript: "صاحبتي",
            meaning: "Girlfriend",
            notes: "",
            category: .romance
        ),
        Entry(
            franco: "El bint dee magnoona",
            pronunciation: "El bint dee mag-noo-na",
            arabicScript: "البنت دي مجنونة",
            meaning: "This girl is crazy",
            notes: "",
            category: .romance
        ),
        Entry(
            franco: "Magnoon",
            pronunciation: "Mag-noon",
            arabicScript: "مجنون",
            meaning: "Crazy (boy / male)",
            notes: "",
            category: .romance
        ),

        // MARK: - Actions & Directions
        Entry(
            franco: "Yalla",
            pronunciation: "Yal-la",
            arabicScript: "يلا",
            meaning: "Let's go",
            notes: "",
            category: .actions
        ),
        Entry(
            franco: "Khalas",
            pronunciation: "Kha-las",
            arabicScript: "خلاص",
            meaning: "Enough / done",
            notes: "",
            category: .actions
        ),
        Entry(
            franco: "Bas",
            pronunciation: "Bas",
            arabicScript: "بس",
            meaning: "Stop / just",
            notes: "",
            category: .actions
        ),
        Entry(
            franco: "Kefaya",
            pronunciation: "Ke-fa-ya",
            arabicScript: "كفاية",
            meaning: "Stop, enough",
            notes: "",
            category: .actions
        ),
        Entry(
            franco: "Ta3ala (m) / Ta3ali (f)",
            pronunciation: "Ta-aa-la / Ta-aa-lee",
            arabicScript: "تعالى / تعالي",
            meaning: "Come",
            notes: "Ta3ala (masculine), Ta3ali (feminine)",
            category: .actions
        ),
        Entry(
            franco: "Ana raye7",
            pronunciation: "A-na ra-yeh",
            arabicScript: "أنا رايح",
            meaning: "I'm going",
            notes: "",
            category: .actions
        ),
        Entry(
            franco: "Atkalem",
            pronunciation: "At-kal-lem",
            arabicScript: "أتكلم",
            meaning: "To speak",
            notes: "",
            category: .actions
        ),
        Entry(
            franco: "Bat3alem",
            pronunciation: "Bat-al-lem",
            arabicScript: "بتعلم",
            meaning: "Learning / I'm learning",
            notes: "",
            category: .actions
        ),
        Entry(
            franco: "Bashrab",
            pronunciation: "Bash-rab",
            arabicScript: "بشرب",
            meaning: "I drink",
            notes: "",
            category: .actions
        ),
        Entry(
            franco: "Bakol",
            pronunciation: "Ba-kol",
            arabicScript: "باكل",
            meaning: "I eat",
            notes: "",
            category: .actions
        ),
        Entry(
            franco: "Momken",
            pronunciation: "Mom-ken",
            arabicScript: "ممكن",
            meaning: "Can / possible",
            notes: "",
            category: .actions
        ),

        // MARK: - Body Parts
        Entry(
            franco: "Ras",
            pronunciation: "Ras",
            arabicScript: "راس",
            meaning: "Head",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Sha3r",
            pronunciation: "Sha-ar",
            arabicScript: "شعر",
            meaning: "Hair",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "3eyn",
            pronunciation: "Ayn",
            arabicScript: "عين",
            meaning: "Eye",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "3eynein",
            pronunciation: "Ay-nayn",
            arabicScript: "عينين",
            meaning: "Eyes",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "7awageb",
            pronunciation: "Ha-wa-geb",
            arabicScript: "حواجب",
            meaning: "Eyebrows",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Romoosh",
            pronunciation: "Ro-moosh",
            arabicScript: "رموش",
            meaning: "Eyelash / eyelashes",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Manakheer",
            pronunciation: "Ma-na-kheer",
            arabicScript: "مناخير",
            meaning: "Nose",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Widn",
            pronunciation: "Widn",
            arabicScript: "ودن",
            meaning: "Ear",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Widan",
            pronunciation: "Wi-dan",
            arabicScript: "ودان",
            meaning: "Ears",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Khad",
            pronunciation: "Khad",
            arabicScript: "خد",
            meaning: "Cheek",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Bo2",
            pronunciation: "Bo'",
            arabicScript: "بُق",
            meaning: "Mouth",
            notes: "The \"2\" represents a glottal stop, like the pause in \"uh-oh\"",
            category: .bodyParts
        ),
        Entry(
            franco: "Shafayef",
            pronunciation: "Sha-fa-yef",
            arabicScript: "شفايف",
            meaning: "Lips",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Senan",
            pronunciation: "Se-nan",
            arabicScript: "سنان",
            meaning: "Teeth",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Shanab",
            pronunciation: "Sha-nab",
            arabicScript: "شنب",
            meaning: "Moustache",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Da2n",
            pronunciation: "Da'n",
            arabicScript: "دقن",
            meaning: "Chin",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Ra2aba",
            pronunciation: "Ra-a-ba",
            arabicScript: "رقبة",
            meaning: "Neck",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Eed",
            pronunciation: "Eed",
            arabicScript: "إيد",
            meaning: "Hand",
            notes: "",
            category: .bodyParts
        ),

        // MARK: - Food & Drink
        Entry(
            franco: "Akl",
            pronunciation: "Akl",
            arabicScript: "أكل",
            meaning: "Food",
            notes: "",
            category: .food
        ),
        Entry(
            franco: "El akl 7elw",
            pronunciation: "El akl helw",
            arabicScript: "الأكل حلو",
            meaning: "The food is delicious",
            notes: "Food compliment",
            category: .food
        ),
        Entry(
            franco: "Mayya",
            pronunciation: "May-ya",
            arabicScript: "مية",
            meaning: "Water",
            notes: "",
            category: .food
        ),
        Entry(
            franco: "3eish",
            pronunciation: "Aysh",
            arabicScript: "عيش",
            meaning: "Bread",
            notes: "Work on pronunciation",
            category: .food
        ),
        Entry(
            franco: "Gibna",
            pronunciation: "Gib-na",
            arabicScript: "جبنة",
            meaning: "Cheese",
            notes: "",
            category: .food
        ),
        Entry(
            franco: "Gibna Roomi",
            pronunciation: "Gib-na Roo-mee",
            arabicScript: "جبنة رومي",
            meaning: "Roomi cheese",
            notes: "Classic Egyptian aged cheese",
            category: .food
        ),
        Entry(
            franco: "Laban",
            pronunciation: "La-ban",
            arabicScript: "لبن",
            meaning: "Milk",
            notes: "",
            category: .food
        ),
        Entry(
            franco: "Sokar",
            pronunciation: "Sok-kar",
            arabicScript: "سكر",
            meaning: "Sugar",
            notes: "",
            category: .food
        ),
        Entry(
            franco: "Tamatem",
            pronunciation: "Ta-ma-tem",
            arabicScript: "طماطم",
            meaning: "Tomato",
            notes: "",
            category: .food
        ),
        Entry(
            franco: "Shokolata",
            pronunciation: "Sho-ko-la-ta",
            arabicScript: "شوكولاتة",
            meaning: "Chocolate",
            notes: "",
            category: .food
        ),
        Entry(
            franco: "Krema",
            pronunciation: "Kray-ma",
            arabicScript: "كريمة",
            meaning: "Cream / crema",
            notes: "",
            category: .food
        ),
        Entry(
            franco: "Erfa",
            pronunciation: "Er-fa",
            arabicScript: "قرفة",
            meaning: "Cinnamon",
            notes: "",
            category: .food
        ),
        Entry(
            franco: "Kobbaya",
            pronunciation: "Kob-ba-ya",
            arabicScript: "كوباية",
            meaning: "Cup",
            notes: "",
            category: .food
        ),
        Entry(
            franco: "Shoka",
            pronunciation: "Sho-ka",
            arabicScript: "شوكة",
            meaning: "Fork",
            notes: "",
            category: .food
        ),
        Entry(
            franco: "Ma3la2a",
            pronunciation: "Ma-la-a",
            arabicScript: "معلقة",
            meaning: "Spoon",
            notes: "",
            category: .food
        ),

        // MARK: - Clothing & Items
        Entry(
            franco: "2amees",
            pronunciation: "A-mees",
            arabicScript: "قميص",
            meaning: "Button-up shirt",
            notes: "",
            category: .clothing
        ),
        Entry(
            franco: "Bluza",
            pronunciation: "Bloo-za",
            arabicScript: "بلوزة",
            meaning: "Blouse",
            notes: "",
            category: .clothing
        ),
        Entry(
            franco: "Bantalon",
            pronunciation: "Ban-ta-lon",
            arabicScript: "بنطلون",
            meaning: "Pants",
            notes: "",
            category: .clothing
        ),
        Entry(
            franco: "Gezma",
            pronunciation: "Gez-ma",
            arabicScript: "جزمة",
            meaning: "Shoes",
            notes: "",
            category: .clothing
        ),
        Entry(
            franco: "Jacket",
            pronunciation: "Ja-ket",
            arabicScript: "جاكيت",
            meaning: "Jacket",
            notes: "Borrowed English word, keeps the J sound",
            category: .clothing
        ),
        Entry(
            franco: "Sharab",
            pronunciation: "Sha-rab",
            arabicScript: "شراب",
            meaning: "Socks",
            notes: "",
            category: .clothing
        ),
        Entry(
            franco: "7ala2",
            pronunciation: "Ha-la'",
            arabicScript: "حلق",
            meaning: "Piercing / earring",
            notes: "",
            category: .clothing
        ),
        Entry(
            franco: "Borneita",
            pronunciation: "Bor-nay-ta",
            arabicScript: "برنيطة",
            meaning: "Hat",
            notes: "",
            category: .clothing
        ),
        Entry(
            franco: "Ghata",
            pronunciation: "Gha-ta",
            arabicScript: "غطا",
            meaning: "Blanket",
            notes: "\"Gh\" is a gargling R sound in the back of the throat",
            category: .clothing
        ),
        Entry(
            franco: "Makhadda",
            pronunciation: "Ma-khad-da",
            arabicScript: "مخدة",
            meaning: "Pillow",
            notes: "Makhadda = pillow; Melaaya (ملاية) = bedsheet",
            category: .clothing
        ),

        // MARK: - People, Animals & Places
        Entry(
            franco: "Ragel",
            pronunciation: "Ra-gel",
            arabicScript: "راجل",
            meaning: "Man",
            notes: "",
            category: .peoplePlaces
        ),
        Entry(
            franco: "Akh",
            pronunciation: "Akh",
            arabicScript: "أخ",
            meaning: "Brother",
            notes: "",
            category: .peoplePlaces
        ),
        Entry(
            franco: "Otta",
            pronunciation: "Ot-ta",
            arabicScript: "قطة",
            meaning: "Cat",
            notes: "",
            category: .peoplePlaces
        ),
        Entry(
            franco: "2ird",
            pronunciation: "Ird",
            arabicScript: "قرد",
            meaning: "Monkey",
            notes: "",
            category: .peoplePlaces
        ),
        Entry(
            franco: "Masr",
            pronunciation: "Masr",
            arabicScript: "مصر",
            meaning: "Egypt",
            notes: "",
            category: .peoplePlaces
        ),
        Entry(
            franco: "Muslim",
            pronunciation: "Mus-lim",
            arabicScript: "مسلم",
            meaning: "Muslim",
            notes: "",
            category: .peoplePlaces
        ),
        Entry(
            franco: "Islam",
            pronunciation: "Is-lam",
            arabicScript: "إسلام",
            meaning: "Islam",
            notes: "",
            category: .peoplePlaces
        ),
        Entry(
            franco: "Habel",
            pronunciation: "Ha-bel",
            arabicScript: "هابل",
            meaning: "Silly",
            notes: "",
            category: .peoplePlaces
        ),

        // MARK: - Grammar, Time & Connectors
        Entry(
            franco: "Feyn",
            pronunciation: "Fayn",
            arabicScript: "فين",
            meaning: "Where",
            notes: "",
            category: .grammar
        ),
        Entry(
            franco: "Eh",
            pronunciation: "Eh",
            arabicScript: "إيه",
            meaning: "What",
            notes: "",
            category: .grammar
        ),
        Entry(
            franco: "3ashan",
            pronunciation: "A-shan",
            arabicScript: "عشان",
            meaning: "Because",
            notes: "",
            category: .grammar
        ),
        Entry(
            franco: "El",
            pronunciation: "El",
            arabicScript: "ال",
            meaning: "The",
            notes: "",
            category: .grammar
        ),
        Entry(
            franco: "W",
            pronunciation: "Wa / W",
            arabicScript: "و",
            meaning: "And",
            notes: "",
            category: .grammar
        ),
        Entry(
            franco: "Wel",
            pronunciation: "Wel",
            arabicScript: "وال",
            meaning: "And the",
            notes: "",
            category: .grammar
        ),
        Entry(
            franco: "Lel",
            pronunciation: "Lel",
            arabicScript: "لل",
            meaning: "To the",
            notes: "",
            category: .grammar
        ),
        Entry(
            franco: "Le",
            pronunciation: "Le",
            arabicScript: "لـ",
            meaning: "To",
            notes: "",
            category: .grammar
        ),
        Entry(
            franco: "Enaharda",
            pronunciation: "E-na-har-da",
            arabicScript: "النهاردة",
            meaning: "Today",
            notes: "",
            category: .grammar
        ),
        Entry(
            franco: "Bokra",
            pronunciation: "Bok-ra",
            arabicScript: "بكرة",
            meaning: "Tomorrow",
            notes: "",
            category: .grammar
        )
    ]
}
