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
        upgradeStarterPronunciationsIfNeeded(in: context)
        backfillStarterCounterpartsIfNeeded(in: context)
        upgradeStarterSpellingsIfNeeded(in: context)
    }

    /// Fixes known starter misspellings on existing installs (preserving mastery, streak, and audio clips).
    @MainActor
    static func upgradeStarterSpellingsIfNeeded(in context: ModelContext) {
        let key = "kalam.database.upgradedSpellings.v3"
        guard !AppGroup.sharedDefaults.bool(forKey: key) else { return }

        struct SpellingFix {
            let newFranco: String
            let newPronunciation: String
            let newArabic: String
            let newMeaning: String?
            let newNotes: String?
        }

        let fixes: [String: SpellingFix] = [
            "habel": SpellingFix(
                newFranco: "Ahbal",
                newPronunciation: "AH-bal",
                newArabic: "أهبل",
                newMeaning: "Silly / goofy (m)",
                newNotes: "Feminine: Habla (HAB-lah / هبلة)"
            ),
            "gezma": SpellingFix(
                newFranco: "Gazma",
                newPronunciation: "GAZ-mah",
                newArabic: "جزمة",
                newMeaning: nil,
                newNotes: "Hard G like 'gas' — standard Egyptian spelling is Gazma"
            ),
            "enaharda": SpellingFix(
                newFranco: "Ennaharda",
                newPronunciation: "en-nah-HAR-dah",
                newArabic: "النهاردة",
                newMeaning: nil,
                newNotes: "Double 'n' because the 'l' in El blends into 'n'"
            ),
            "sokar": SpellingFix(
                newFranco: "Sokkar",
                newPronunciation: "SOK-kar",
                newArabic: "سكر",
                newMeaning: nil,
                newNotes: "'SOK' rhymes with 'sock' (stressed double k)"
            ),
            "erfa": SpellingFix(
                newFranco: "2erfa",
                newPronunciation: "ER-fah",
                newArabic: "قرفة",
                newMeaning: nil,
                newNotes: "'ER' sounds like 'air'; 2 = glottal stop for ق"
            ),
            "otta": SpellingFix(
                newFranco: "2otta",
                newPronunciation: "OT-tah",
                newArabic: "قطة",
                newMeaning: nil,
                newNotes: "'OT' rhymes with 'hot'; 2 = glottal stop for ق"
            ),
            "tewsaly bel salama": SpellingFix(
                newFranco: "Tewsali bel salama",
                newPronunciation: "tow-SAH-lee bes-sah-LAH-mah",
                newArabic: "توصلي بالسلامة",
                newMeaning: nil,
                newNotes: nil
            ),
            "3amil eh": SpellingFix(
                newFranco: "3amel eh",
                newPronunciation: "AA-mel ay",
                newArabic: "عامل إيه",
                newMeaning: nil,
                newNotes: nil
            ),
            "sa7bety": SpellingFix(
                newFranco: "Sa7beti",
                newPronunciation: "SAH-beh-tee",
                newArabic: "صاحبتي",
                newMeaning: nil,
                newNotes: nil
            ),
            "el bint dee magnoona": SpellingFix(
                newFranco: "El bent dee magnoona",
                newPronunciation: "el-BENT dee mag-NOO-nah",
                newArabic: "البنت دي مجنونة",
                newMeaning: nil,
                newNotes: nil
            ),
            "sanya": SpellingFix(
                newFranco: "Sanya",
                newPronunciation: "SAHN-yah",
                newArabic: "ثانية",
                newMeaning: "One second / wait a sec",
                newNotes: "For 'brilliant / smart', Egyptians use Shater (SHAH-ter, m) / Shatra (SHAHT-rah, f)"
            ),
            "malik": SpellingFix(
                newFranco: "Malik",
                newPronunciation: "MAH-lik",
                newArabic: "مَالِك",
                newMeaning: nil,
                newNotes: nil
            ),
            "malak": SpellingFix(
                newFranco: "Malak",
                newPronunciation: "MAH-lak",
                newArabic: "مَالَك",
                newMeaning: nil,
                newNotes: nil
            )
        ]

        let words = (try? context.fetch(FetchDescriptor<VocabWord>())) ?? []
        var changed = false
        for word in words {
            let norm = word.franco.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            if let fix = fixes[norm] {
                word.franco = fix.newFranco
                word.pronunciation = fix.newPronunciation
                word.arabicScript = fix.newArabic
                if let newMeaning = fix.newMeaning { word.meaning = newMeaning }
                if let newNotes = fix.newNotes { word.notes = newNotes }
                changed = true
            }
        }
        if changed {
            try? context.save()
        }
        AppGroup.sharedDefaults.set(true, forKey: key)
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

    /// Upgrades starter word pronunciations on existing installs to the clearer
    /// CAPS-stressed English phonetic guide, without overwriting custom user edits.
    @MainActor
    static func upgradeStarterPronunciationsIfNeeded(in context: ModelContext) {
        let key = "kalam.database.upgradedPronunciations.v2"
        guard !AppGroup.sharedDefaults.bool(forKey: key) else { return }

        let lookup = Dictionary(
            uniqueKeysWithValues: allEntries.map {
                ($0.franco.lowercased().trimmingCharacters(in: .whitespacesAndNewlines), $0.pronunciation)
            }
        )

        let words = (try? context.fetch(FetchDescriptor<VocabWord>())) ?? []
        var changed = false
        for word in words {
            let norm = word.franco.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            guard let upgraded = lookup[norm] else { continue }
            let current = word.pronunciation.trimmingCharacters(in: .whitespacesAndNewlines)
            if current.isEmpty || legacyPronunciations[norm] == current {
                word.pronunciation = upgraded
                changed = true
            }
        }
        if changed {
            try? context.save()
        }
        AppGroup.sharedDefaults.set(true, forKey: key)
    }

    /// Previous v1.0–v1.1 starter pronunciations so we only auto-upgrade unmodified entries.
    private static let legacyPronunciations: [String: String] = [
        "7amdellah 3al salama": "Ham-del-lah al sa-la-ma",
        "tewsaly bel salama": "Tew-sa-lee bel sa-la-ma",
        "allah yesalemek": "Al-lah ye-sal-lem-ek",
        "3amla eh": "Am-la eh",
        "3amil eh": "Aa-mil eh",
        "kefik": "Kay-fik",
        "saba7 el kheir": "Sa-bah el khayr",
        "el7amdulillah": "El-ham-du-lil-lah",
        "shukran": "Shuk-ran",
        "aywa": "Ay-wa",
        "mashi": "Ma-shee",
        "akeed": "A-keed",
        "wana kaman": "Wa-na ka-man",
        "na3eeman": "Na-ee-man",
        "sa7a w hana": "Sa-ha wa ha-na",
        "ana asif": "A-na aa-sif",
        "ana ta3ban": "A-na ta-ban",
        "malik": "Ma-lik",
        "malak": "Ma-lak",
        "enty gamila": "En-tee ga-mee-la",
        "gamil": "Ga-meel",
        "gamila": "Ga-mee-la",
        "lateefa": "La-tee-fa",
        "sanya": "San-ya",
        "bravo": "Bra-vo",
        "boosa": "Boo-sa",
        "ba7ebik": "Ba-heb-ik",
        "amira": "A-mee-ra",
        "sa7bety": "Sah-be-tee",
        "el bint dee magnoona": "El bint dee mag-noo-na",
        "magnoon": "Mag-noon",
        "yalla": "Yal-la",
        "khalas": "Kha-las",
        "bas": "Bas",
        "kefaya": "Ke-fa-ya",
        "ta3ala (m) / ta3ali (f)": "Ta-aa-la / Ta-aa-lee",
        "ana raye7": "A-na ra-yeh",
        "atkalem": "At-kal-lem",
        "bat3alem": "Bat-al-lem",
        "bashrab": "Bash-rab",
        "bakol": "Ba-kol",
        "momken": "Mom-ken",
        "ras": "Ras",
        "sha3r": "Sha-ar",
        "3eyn": "Ayn",
        "3eynein": "Ay-nayn",
        "7awageb": "Ha-wa-geb",
        "romoosh": "Ro-moosh",
        "manakheer": "Ma-na-kheer",
        "widn": "Widn",
        "widan": "Wi-dan",
        "khad": "Khad",
        "bo2": "Bo'",
        "shafayef": "Sha-fa-yef",
        "senan": "Se-nan",
        "shanab": "Sha-nab",
        "da2n": "Da'n",
        "ra2aba": "Ra-a-ba",
        "eed": "Eed",
        "akl": "Akl",
        "el akl 7elw": "El akl helw",
        "mayya": "May-ya",
        "3eish": "Aysh",
        "gibna": "Gib-na",
        "gibna roomi": "Gib-na Roo-mee",
        "laban": "La-ban",
        "sokar": "Sok-kar",
        "tamatem": "Ta-ma-tem",
        "shokolata": "Sho-ko-la-ta",
        "krema": "Kray-ma",
        "erfa": "Er-fa",
        "kobbaya": "Kob-ba-ya",
        "shoka": "Sho-ka",
        "ma3la2a": "Ma-la-a",
        "2amees": "A-mees",
        "bluza": "Bloo-za",
        "bantalon": "Ban-ta-lon",
        "gezma": "Gez-ma",
        "jacket": "Ja-ket",
        "sharab": "Sha-rab",
        "7ala2": "Ha-la'",
        "borneita": "Bor-nay-ta",
        "ghata": "Gha-ta",
        "makhadda": "Ma-khad-da",
        "ragel": "Ra-gel",
        "akh": "Akh",
        "otta": "Ot-ta",
        "2ird": "Ird",
        "masr": "Masr",
        "muslim": "Mus-lim",
        "islam": "Is-lam",
        "habel": "Ha-bel",
        "feyn": "Fayn",
        "eh": "Eh",
        "3ashan": "A-shan",
        "el": "El",
        "w": "Wa / W",
        "wel": "Wel",
        "lel": "Lel",
        "le": "Le",
        "enaharda": "E-na-har-da",
        "bokra": "Bok-ra"
    ]

    static let starterGenderMap: [String: WordGender] = [
        "tewsali bel salama": .feminine,
        "tewsaly bel salama": .feminine,
        "allah yesalemek": .feminine,
        "3amla eh": .feminine,
        "3amel eh": .masculine,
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
        "sa7beti": .feminine,
        "sa7bety": .feminine,
        "el bent dee magnoona": .feminine,
        "el bint dee magnoona": .feminine,
        "magnoon": .masculine,
        "ta3ala (m) / ta3ali (f)": .both,
        "ana raye7": .masculine,
        "ragel": .masculine,
        "akh": .masculine,
        "ahbal": .masculine,
        "habel": .masculine
    ]

    struct Counterpart {
        let franco: String
        let pronunciation: String
        let arabicScript: String
    }

    /// Paired opposite-gender forms (Girl ↔ Guy) shown together on the same flashcard.
    static let starterCounterpartMap: [String: Counterpart] = [
        "tewsali bel salama": Counterpart(franco: "Tewsal bel salama", pronunciation: "tow-SAHL bes-sah-LAH-mah", arabicScript: "توصل بالسلامة"),
        "tewsaly bel salama": Counterpart(franco: "Tewsal bel salama", pronunciation: "tow-SAHL bes-sah-LAH-mah", arabicScript: "توصل بالسلامة"),
        "allah yesalemek": Counterpart(franco: "Allah yesalemak", pronunciation: "al-LAH yeh-sal-LEM-ak", arabicScript: "الله يسلمك"),
        "3amla eh": Counterpart(franco: "3amel eh", pronunciation: "AA-mel ay", arabicScript: "عامل إيه"),
        "3amel eh": Counterpart(franco: "3amla eh", pronunciation: "AM-lah ay", arabicScript: "عاملة إيه"),
        "3amil eh": Counterpart(franco: "3amla eh", pronunciation: "AM-lah ay", arabicScript: "عاملة إيه"),
        "kefik": Counterpart(franco: "Kefak", pronunciation: "KAY-fak", arabicScript: "كيفك"),
        "ana asif": Counterpart(franco: "Ana asfa", pronunciation: "AH-nah AS-fah", arabicScript: "أنا آسفة"),
        "ana ta3ban": Counterpart(franco: "Ana ta3bana", pronunciation: "AH-nah tah-BAH-nah", arabicScript: "أنا تعبانة"),
        "malik": Counterpart(franco: "Malak", pronunciation: "MAH-lak", arabicScript: "مَالَك"),
        "malak": Counterpart(franco: "Malik", pronunciation: "MAH-lik", arabicScript: "مَالِك"),
        "enty gamila": Counterpart(franco: "Enta gamil", pronunciation: "EN-tah gah-MEEL", arabicScript: "إنت جميل"),
        "gamil": Counterpart(franco: "Gamila", pronunciation: "gah-MEE-lah", arabicScript: "جميلة"),
        "gamila": Counterpart(franco: "Gamil", pronunciation: "gah-MEEL", arabicScript: "جميل"),
        "lateefa": Counterpart(franco: "Lateef", pronunciation: "lah-TEEF", arabicScript: "لطيف"),
        "ba7ebik": Counterpart(franco: "Ba7ebak", pronunciation: "bah-HEB-bak", arabicScript: "بحبك"),
        "sa7beti": Counterpart(franco: "Sa7bi", pronunciation: "SAH-bee", arabicScript: "صاحبي"),
        "sa7bety": Counterpart(franco: "Sa7bi", pronunciation: "SAH-bee", arabicScript: "صاحبي"),
        "magnoon": Counterpart(franco: "Magnoona", pronunciation: "mag-NOO-nah", arabicScript: "مجنونة"),
        "ana raye7": Counterpart(franco: "Ana ray7a", pronunciation: "AH-nah RAY-hah", arabicScript: "أنا رايحة"),
        "ahbal": Counterpart(franco: "Habla", pronunciation: "HAB-lah", arabicScript: "هبلة"),
        "habel": Counterpart(franco: "Habla", pronunciation: "HAB-lah", arabicScript: "هبلة")
    ]

    /// Automatically pairs Girl & Guy forms onto existing starter flashcards without overwriting custom edits.
    @MainActor
    static func backfillStarterCounterpartsIfNeeded(in context: ModelContext) {
        let key = "kalam.database.backfilledCounterparts.v1"
        guard !AppGroup.sharedDefaults.bool(forKey: key) else { return }

        let words = (try? context.fetch(FetchDescriptor<VocabWord>())) ?? []
        var changed = false
        for word in words where !word.hasCounterpart {
            let norm = word.franco.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            if let pair = starterCounterpartMap[norm] {
                word.counterpartFranco = pair.franco
                word.counterpartPronunciation = pair.pronunciation
                word.counterpartArabicScript = pair.arabicScript
                if word.gender == .neutral, let g = starterGenderMap[norm] {
                    word.gender = g
                }
                changed = true
            }
        }
        if changed {
            try? context.save()
        }
        AppGroup.sharedDefaults.set(true, forKey: key)
    }

    /// Re-adds any missing starter words without overwriting custom edits or recordings.
    @MainActor
    static func restoreMissingSeedWords(in context: ModelContext) -> Int {
        let existing = (try? context.fetch(FetchDescriptor<VocabWord>())) ?? []
        let existingKeys = Set(existing.map { $0.franco.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) })

        var added = 0
        for entry in allEntries {
            let key = entry.franco.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            if !existingKeys.contains(key) {
                let pair = starterCounterpartMap[key]
                let word = VocabWord(
                    franco: entry.franco,
                    pronunciation: entry.pronunciation,
                    arabicScript: entry.arabicScript,
                    meaning: entry.meaning,
                    notes: entry.notes,
                    category: entry.category.rawValue,
                    gender: starterGenderMap[key] ?? .neutral,
                    counterpartFranco: pair?.franco ?? "",
                    counterpartPronunciation: pair?.pronunciation ?? "",
                    counterpartArabicScript: pair?.arabicScript ?? ""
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
            let key = entry.franco.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            let pair = starterCounterpartMap[key]
            let word = VocabWord(
                franco: entry.franco,
                pronunciation: entry.pronunciation,
                arabicScript: entry.arabicScript,
                meaning: entry.meaning,
                notes: entry.notes,
                category: entry.category.rawValue,
                gender: starterGenderMap[key] ?? .neutral,
                counterpartFranco: pair?.franco ?? "",
                counterpartPronunciation: pair?.pronunciation ?? "",
                counterpartArabicScript: pair?.arabicScript ?? "",
                createdAt: baseDate.addingTimeInterval(Double(-index))
            )
            context.insert(word)
        }
        try? context.save()
    }

    // CAPS = stressed syllable; ' = quick glottal pause (like "uh-oh");
    // "ay" = as in "say"; "ah" = as in "father"; "ee" = as in "see"; "oo" = as in "moon".
    static let allEntries: [Entry] = [
        // MARK: - Greetings & Common Phrases
        Entry(
            franco: "7amdellah 3al salama",
            pronunciation: "ham-DEL-lah as-sah-LAH-mah",
            arabicScript: "الحمد لله على السلامة",
            meaning: "Welcome back / glad you arrived safely",
            notes: "For when someone travels 😚 (the 'l' in 3al blends into 's': as-sah-LAH-mah)",
            category: .greetings
        ),
        Entry(
            franco: "Tewsali bel salama",
            pronunciation: "tow-SAH-lee bes-sah-LAH-mah",
            arabicScript: "توصلي بالسلامة",
            meaning: "Arrive safely (to a female)",
            notes: "Said before someone travels ('tow' rhymes with 'go')",
            category: .greetings
        ),
        Entry(
            franco: "Allah yesalemek",
            pronunciation: "al-LAH yeh-sal-LEM-ek",
            arabicScript: "الله يسلمك",
            meaning: "May God keep you safe",
            notes: "Response to travel/safety wishes 🙃 (to a guy: Allah yesalemak)",
            category: .greetings
        ),
        Entry(
            franco: "3amla eh",
            pronunciation: "AM-lah ay",
            arabicScript: "عاملة إيه",
            meaning: "How are you? (girl)",
            notes: "Egyptian Arabic (feminine) — 'eh' sounds like 'ay' in 'say'",
            category: .greetings
        ),
        Entry(
            franco: "3amel eh",
            pronunciation: "AA-mel ay",
            arabicScript: "عامل إيه",
            meaning: "How are you? (guy)",
            notes: "Egyptian Arabic (masculine) — 'eh' sounds like 'ay' in 'say'",
            category: .greetings
        ),
        Entry(
            franco: "Kefik",
            pronunciation: "KAY-fik",
            arabicScript: "كيفك",
            meaning: "How are you?",
            notes: "Typically Levantine; Egyptians use 3amla eh",
            category: .greetings
        ),
        Entry(
            franco: "Saba7 el kheir",
            pronunciation: "sah-BAH el-khayr",
            arabicScript: "صباح الخير",
            meaning: "Good morning",
            notes: "kh = raspy 'ch' like Bach; reply is Saba7 el noor (sah-BAH en-NOOR)",
            category: .greetings
        ),
        Entry(
            franco: "El7amdulillah",
            pronunciation: "el-HAM-doo-lil-LAH",
            arabicScript: "الحمد لله",
            meaning: "Thank God / doing well",
            notes: "In fast casual Egyptian it often sounds like 'el-ham-de-LAH'",
            category: .greetings
        ),
        Entry(
            franco: "Shukran",
            pronunciation: "SHUK-rahn",
            arabicScript: "شكراً",
            meaning: "Thank you",
            notes: "'Shuk' rhymes with 'book'",
            category: .greetings
        ),
        Entry(
            franco: "Aywa",
            pronunciation: "AY-wah",
            arabicScript: "أيوه",
            meaning: "Exactly / yeah",
            notes: "'Ay' rhymes with 'eye'",
            category: .greetings
        ),
        Entry(
            franco: "Mashi",
            pronunciation: "MAH-shee",
            arabicScript: "ماشي",
            meaning: "Okay",
            notes: "",
            category: .greetings
        ),
        Entry(
            franco: "Akeed",
            pronunciation: "ah-KEED",
            arabicScript: "أكيد",
            meaning: "Definitely",
            notes: "",
            category: .greetings
        ),
        Entry(
            franco: "Wana kaman",
            pronunciation: "WAH-nah kah-MAHN",
            arabicScript: "وأنا كمان",
            meaning: "Me too",
            notes: "",
            category: .greetings
        ),
        Entry(
            franco: "Na3eeman",
            pronunciation: "nah-EE-mahn",
            arabicScript: "نعيماً",
            meaning: "Looking fresh / blessing",
            notes: "Said after a haircut or shower",
            category: .greetings
        ),
        Entry(
            franco: "Sa7a w hana",
            pronunciation: "SAH-hah weh HAH-nah",
            arabicScript: "صحة وهنا",
            meaning: "Bon appétit / health and happiness",
            notes: "Said when someone's eating",
            category: .greetings
        ),
        Entry(
            franco: "Ana asif",
            pronunciation: "AH-nah AA-sif",
            arabicScript: "أنا آسف",
            meaning: "I'm sorry",
            notes: "Female speaker says: Ana asfa (AH-nah AS-fah)",
            category: .greetings
        ),
        Entry(
            franco: "Ana ta3ban",
            pronunciation: "AH-nah tah-BAHN",
            arabicScript: "أنا تعبان",
            meaning: "I'm tired",
            notes: "Female speaker says: Ana ta3bana (AH-nah tah-BAH-nah)",
            category: .greetings
        ),
        Entry(
            franco: "Malik",
            pronunciation: "MAH-lik",
            arabicScript: "مَالِك",
            meaning: "What's wrong? (woman)",
            notes: "Feminine form — ends with '-lik' (rhymes with 'lick')",
            category: .greetings
        ),
        Entry(
            franco: "Malak",
            pronunciation: "MAH-lak",
            arabicScript: "مَالَك",
            meaning: "What's wrong? (man)",
            notes: "Masculine form — ends with '-lak' (rhymes with 'back')",
            category: .greetings
        ),

        // MARK: - Compliments & Romance
        Entry(
            franco: "Enty gamila",
            pronunciation: "EN-tee gah-MEE-lah",
            arabicScript: "إنتي جميلة",
            meaning: "You're beautiful",
            notes: "Hard G like 'go'",
            category: .romance
        ),
        Entry(
            franco: "Gamil",
            pronunciation: "gah-MEEL",
            arabicScript: "جميل",
            meaning: "Beautiful / handsome (male)",
            notes: "Masculine form (hard G like 'go')",
            category: .romance
        ),
        Entry(
            franco: "Gamila",
            pronunciation: "gah-MEE-lah",
            arabicScript: "جميلة",
            meaning: "Beautiful (female)",
            notes: "Feminine form (hard G like 'go')",
            category: .romance
        ),
        Entry(
            franco: "Lateefa",
            pronunciation: "lah-TEE-fah",
            arabicScript: "لطيفة",
            meaning: "Cute / nice",
            notes: "",
            category: .romance
        ),
        Entry(
            franco: "Sanya",
            pronunciation: "SAHN-yah",
            arabicScript: "ثانية",
            meaning: "One second / wait a sec",
            notes: "For 'brilliant / smart', Egyptians use Shater (SHAH-ter, m) / Shatra (SHAHT-rah, f)",
            category: .romance
        ),
        Entry(
            franco: "Bravo",
            pronunciation: "BRAH-voh",
            arabicScript: "برافو",
            meaning: "Good job",
            notes: "",
            category: .romance
        ),
        Entry(
            franco: "Boosa",
            pronunciation: "BOO-sah",
            arabicScript: "بوسة",
            meaning: "Kiss",
            notes: "",
            category: .romance
        ),
        Entry(
            franco: "Ba7ebik",
            pronunciation: "bah-HEB-bik",
            arabicScript: "بحبك",
            meaning: "I love you (to a female)",
            notes: "Double the 'b' slightly; to a guy: Ba7ebak (bah-HEB-bak)",
            category: .romance
        ),
        Entry(
            franco: "Amira",
            pronunciation: "ah-MEE-rah",
            arabicScript: "أميرة",
            meaning: "Princess",
            notes: "",
            category: .romance
        ),
        Entry(
            franco: "Sa7beti",
            pronunciation: "SAH-beh-tee",
            arabicScript: "صاحبتي",
            meaning: "Girlfriend",
            notes: "Breathy 'h' in 'SAH'",
            category: .romance
        ),
        Entry(
            franco: "El bent dee magnoona",
            pronunciation: "el-BENT dee mag-NOO-nah",
            arabicScript: "البنت دي مجنونة",
            meaning: "This girl is crazy",
            notes: "Hard G in 'mag-NOO-nah'",
            category: .romance
        ),
        Entry(
            franco: "Magnoon",
            pronunciation: "mag-NOON",
            arabicScript: "مجنون",
            meaning: "Crazy (boy / male)",
            notes: "Hard G like 'magnet'",
            category: .romance
        ),

        // MARK: - Actions & Directions
        Entry(
            franco: "Yalla",
            pronunciation: "YAH-lah",
            arabicScript: "يلا",
            meaning: "Let's go",
            notes: "",
            category: .actions
        ),
        Entry(
            franco: "Khalas",
            pronunciation: "khah-LAHS",
            arabicScript: "خلاص",
            meaning: "Enough / done",
            notes: "kh = raspy 'ch' like Bach",
            category: .actions
        ),
        Entry(
            franco: "Bas",
            pronunciation: "bahss",
            arabicScript: "بس",
            meaning: "Stop / just",
            notes: "Rhymes with 'bus'",
            category: .actions
        ),
        Entry(
            franco: "Kefaya",
            pronunciation: "keh-FAH-yah",
            arabicScript: "كفاية",
            meaning: "Stop, enough",
            notes: "",
            category: .actions
        ),
        Entry(
            franco: "Ta3ala (m) / Ta3ali (f)",
            pronunciation: "tah-AA-lah / tah-AA-lee",
            arabicScript: "تعالى / تعالي",
            meaning: "Come",
            notes: "Ta3ala (masculine), Ta3ali (feminine)",
            category: .actions
        ),
        Entry(
            franco: "Ana raye7",
            pronunciation: "AH-nah RAH-yeh",
            arabicScript: "أنا رايح",
            meaning: "I'm going",
            notes: "Female speaker says: Ana ray7a (AH-nah RAY-hah)",
            category: .actions
        ),
        Entry(
            franco: "Atkalem",
            pronunciation: "at-KAL-lem",
            arabicScript: "أتكلم",
            meaning: "To speak",
            notes: "",
            category: .actions
        ),
        Entry(
            franco: "Bat3alem",
            pronunciation: "bat-AL-lem",
            arabicScript: "بتعلم",
            meaning: "Learning / I'm learning",
            notes: "3 = deep throat 'A' on AL",
            category: .actions
        ),
        Entry(
            franco: "Bashrab",
            pronunciation: "BASH-rahb",
            arabicScript: "بشرب",
            meaning: "I drink",
            notes: "",
            category: .actions
        ),
        Entry(
            franco: "Bakol",
            pronunciation: "BAH-kohl",
            arabicScript: "باكل",
            meaning: "I eat",
            notes: "'kohl' rhymes with 'coal'",
            category: .actions
        ),
        Entry(
            franco: "Momken",
            pronunciation: "MOM-kin",
            arabicScript: "ممكن",
            meaning: "Can / possible",
            notes: "",
            category: .actions
        ),

        // MARK: - Body Parts
        Entry(
            franco: "Ras",
            pronunciation: "rahss",
            arabicScript: "راس",
            meaning: "Head",
            notes: "Rhymes with 'moss'",
            category: .bodyParts
        ),
        Entry(
            franco: "Sha3r",
            pronunciation: "SHAH-ar",
            arabicScript: "شعر",
            meaning: "Hair",
            notes: "Said smoothly in almost one beat with a slight throat catch",
            category: .bodyParts
        ),
        Entry(
            franco: "3eyn",
            pronunciation: "ayn",
            arabicScript: "عين",
            meaning: "Eye",
            notes: "Rhymes with 'pain', starting from the back of the throat",
            category: .bodyParts
        ),
        Entry(
            franco: "3eynein",
            pronunciation: "eh-NAYN",
            arabicScript: "عينين",
            meaning: "Eyes",
            notes: "'nayn' rhymes with 'rain'",
            category: .bodyParts
        ),
        Entry(
            franco: "7awageb",
            pronunciation: "hah-WAH-gib",
            arabicScript: "حواجب",
            meaning: "Eyebrows",
            notes: "Hard G like 'give'",
            category: .bodyParts
        ),
        Entry(
            franco: "Romoosh",
            pronunciation: "roh-MOOSH",
            arabicScript: "رموش",
            meaning: "Eyelash / eyelashes",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Manakheer",
            pronunciation: "mah-nah-KHEER",
            arabicScript: "مناخير",
            meaning: "Nose",
            notes: "kh = raspy 'ch' like Bach",
            category: .bodyParts
        ),
        Entry(
            franco: "Widn",
            pronunciation: "widn",
            arabicScript: "ودن",
            meaning: "Ear",
            notes: "Like 'hidden' without the 'h' — quick 'wid-n'",
            category: .bodyParts
        ),
        Entry(
            franco: "Widan",
            pronunciation: "weh-DAHN",
            arabicScript: "ودان",
            meaning: "Ears",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Khad",
            pronunciation: "khahd",
            arabicScript: "خد",
            meaning: "Cheek",
            notes: "kh = raspy 'ch' like Bach + 'ahd'",
            category: .bodyParts
        ),
        Entry(
            franco: "Bo2",
            pronunciation: "bo'",
            arabicScript: "بُق",
            meaning: "Mouth",
            notes: "Rhymes with 'book' without the k — end with a quick pause like 'uh-oh'",
            category: .bodyParts
        ),
        Entry(
            franco: "Shafayef",
            pronunciation: "shah-FAH-yef",
            arabicScript: "شفايف",
            meaning: "Lips",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Senan",
            pronunciation: "seh-NAHN",
            arabicScript: "سنان",
            meaning: "Teeth",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Shanab",
            pronunciation: "SHAH-nahb",
            arabicScript: "شنب",
            meaning: "Moustache",
            notes: "",
            category: .bodyParts
        ),
        Entry(
            franco: "Da2n",
            pronunciation: "da'n",
            arabicScript: "دقن",
            meaning: "Chin",
            notes: "'dah' + quick pause (uh-oh) + 'n'",
            category: .bodyParts
        ),
        Entry(
            franco: "Ra2aba",
            pronunciation: "RAH-'ah-bah",
            arabicScript: "رقبة",
            meaning: "Neck",
            notes: "Quick glottal pause between RAH and ah",
            category: .bodyParts
        ),
        Entry(
            franco: "Eed",
            pronunciation: "eed",
            arabicScript: "إيد",
            meaning: "Hand",
            notes: "Rhymes with 'need'",
            category: .bodyParts
        ),

        // MARK: - Food & Drink
        Entry(
            franco: "Akl",
            pronunciation: "ahkl",
            arabicScript: "أكل",
            meaning: "Food",
            notes: "Like 'buckle' without the 'b'",
            category: .food
        ),
        Entry(
            franco: "El akl 7elw",
            pronunciation: "el-AHKL helw",
            arabicScript: "الأكل حلو",
            meaning: "The food is delicious",
            notes: "Food compliment ('helw' = 'hel-oo' said fast)",
            category: .food
        ),
        Entry(
            franco: "Mayya",
            pronunciation: "MY-yah",
            arabicScript: "مية",
            meaning: "Water",
            notes: "Sounds like the name 'Maya'",
            category: .food
        ),
        Entry(
            franco: "3eish",
            pronunciation: "aysh",
            arabicScript: "عيش",
            meaning: "Bread",
            notes: "Sounds like 'ay' (as in say) + 'sh', from the back of the throat",
            category: .food
        ),
        Entry(
            franco: "Gibna",
            pronunciation: "GIB-nah",
            arabicScript: "جبنة",
            meaning: "Cheese",
            notes: "Hard G like 'give'",
            category: .food
        ),
        Entry(
            franco: "Gibna Roomi",
            pronunciation: "GIB-nah ROO-mee",
            arabicScript: "جبنة رومي",
            meaning: "Roomi cheese",
            notes: "Classic Egyptian aged cheese (hard G)",
            category: .food
        ),
        Entry(
            franco: "Laban",
            pronunciation: "LAH-bahn",
            arabicScript: "لبن",
            meaning: "Milk",
            notes: "",
            category: .food
        ),
        Entry(
            franco: "Sokkar",
            pronunciation: "SOK-kar",
            arabicScript: "سكر",
            meaning: "Sugar",
            notes: "'SOK' rhymes with 'sock' (stressed double k)",
            category: .food
        ),
        Entry(
            franco: "Tamatem",
            pronunciation: "tah-MAH-tem",
            arabicScript: "طماطم",
            meaning: "Tomato",
            notes: "",
            category: .food
        ),
        Entry(
            franco: "Shokolata",
            pronunciation: "sho-ko-LAH-tah",
            arabicScript: "شوكولاتة",
            meaning: "Chocolate",
            notes: "",
            category: .food
        ),
        Entry(
            franco: "Krema",
            pronunciation: "keh-REE-mah",
            arabicScript: "كريمة",
            meaning: "Cream / crema",
            notes: "Also sometimes said 'KRAY-mah'",
            category: .food
        ),
        Entry(
            franco: "2erfa",
            pronunciation: "ER-fah",
            arabicScript: "قرفة",
            meaning: "Cinnamon",
            notes: "'ER' sounds like 'air'; 2 = glottal stop for ق",
            category: .food
        ),
        Entry(
            franco: "Kobbaya",
            pronunciation: "kob-BAH-yah",
            arabicScript: "كوباية",
            meaning: "Cup",
            notes: "",
            category: .food
        ),
        Entry(
            franco: "Shoka",
            pronunciation: "SHOH-kah",
            arabicScript: "شوكة",
            meaning: "Fork",
            notes: "'SHOH' rhymes with 'show'",
            category: .food
        ),
        Entry(
            franco: "Ma3la2a",
            pronunciation: "mah-LAH-'ah",
            arabicScript: "معلقة",
            meaning: "Spoon",
            notes: "Quick glottal pause before the final 'ah'",
            category: .food
        ),

        // MARK: - Clothing & Items
        Entry(
            franco: "2amees",
            pronunciation: "ah-MEESS",
            arabicScript: "قميص",
            meaning: "Button-up shirt",
            notes: "",
            category: .clothing
        ),
        Entry(
            franco: "Bluza",
            pronunciation: "BLOO-zah",
            arabicScript: "بلوزة",
            meaning: "Blouse",
            notes: "",
            category: .clothing
        ),
        Entry(
            franco: "Bantalon",
            pronunciation: "bahn-tah-LOHN",
            arabicScript: "بنطلون",
            meaning: "Pants",
            notes: "'LOHN' rhymes with 'loan'",
            category: .clothing
        ),
        Entry(
            franco: "Gazma",
            pronunciation: "GAZ-mah",
            arabicScript: "جزمة",
            meaning: "Shoes",
            notes: "Hard G like 'gas' — standard Egyptian spelling is Gazma",
            category: .clothing
        ),
        Entry(
            franco: "Jacket",
            pronunciation: "JAH-ket",
            arabicScript: "جاكيت",
            meaning: "Jacket",
            notes: "Borrowed English word, keeps the J sound",
            category: .clothing
        ),
        Entry(
            franco: "Sharab",
            pronunciation: "shah-RAHB",
            arabicScript: "شراب",
            meaning: "Socks",
            notes: "",
            category: .clothing
        ),
        Entry(
            franco: "7ala2",
            pronunciation: "HAH-lah'",
            arabicScript: "حلق",
            meaning: "Piercing / earring",
            notes: "Ends with a quick glottal stop",
            category: .clothing
        ),
        Entry(
            franco: "Borneita",
            pronunciation: "bor-NAY-tah",
            arabicScript: "برنيطة",
            meaning: "Hat",
            notes: "'NAY' rhymes with 'say'",
            category: .clothing
        ),
        Entry(
            franco: "Ghata",
            pronunciation: "GHAH-tah",
            arabicScript: "غطا",
            meaning: "Blanket",
            notes: "\"Gh\" is a gargling French R sound in the back of the throat",
            category: .clothing
        ),
        Entry(
            franco: "Makhadda",
            pronunciation: "mah-KHAH-dah",
            arabicScript: "مخدة",
            meaning: "Pillow",
            notes: "Makhadda = pillow; Melaaya (meh-LAH-yah / ملاية) = bedsheet",
            category: .clothing
        ),

        // MARK: - People, Animals & Places
        Entry(
            franco: "Ragel",
            pronunciation: "RAH-gil",
            arabicScript: "راجل",
            meaning: "Man",
            notes: "Hard G like 'gill'",
            category: .peoplePlaces
        ),
        Entry(
            franco: "Akh",
            pronunciation: "ahkh",
            arabicScript: "أخ",
            meaning: "Brother",
            notes: "kh = raspy 'ch' like Bach",
            category: .peoplePlaces
        ),
        Entry(
            franco: "2otta",
            pronunciation: "OT-tah",
            arabicScript: "قطة",
            meaning: "Cat",
            notes: "'OT' rhymes with 'hot'; 2 = glottal stop for ق",
            category: .peoplePlaces
        ),
        Entry(
            franco: "2ird",
            pronunciation: "erd",
            arabicScript: "قرد",
            meaning: "Monkey",
            notes: "Like 'aired' said quickly with a crisp start",
            category: .peoplePlaces
        ),
        Entry(
            franco: "Masr",
            pronunciation: "mahsr",
            arabicScript: "مصر",
            meaning: "Egypt",
            notes: "Like 'moss' + quick 'r'",
            category: .peoplePlaces
        ),
        Entry(
            franco: "Muslim",
            pronunciation: "MOS-lim",
            arabicScript: "مسلم",
            meaning: "Muslim",
            notes: "",
            category: .peoplePlaces
        ),
        Entry(
            franco: "Islam",
            pronunciation: "is-LAHM",
            arabicScript: "إسلام",
            meaning: "Islam",
            notes: "",
            category: .peoplePlaces
        ),
        Entry(
            franco: "Ahbal",
            pronunciation: "AH-bal",
            arabicScript: "أهبل",
            meaning: "Silly / goofy (m)",
            notes: "Feminine: Habla (HAB-lah / هبلة)",
            category: .peoplePlaces
        ),

        // MARK: - Grammar, Time & Connectors
        Entry(
            franco: "Feyn",
            pronunciation: "fayn",
            arabicScript: "فين",
            meaning: "Where",
            notes: "Rhymes with 'rain'",
            category: .grammar
        ),
        Entry(
            franco: "Eh",
            pronunciation: "ay",
            arabicScript: "إيه",
            meaning: "What",
            notes: "Rhymes with 'say' (not 'meh')",
            category: .grammar
        ),
        Entry(
            franco: "3ashan",
            pronunciation: "ah-SHAHN",
            arabicScript: "عشان",
            meaning: "Because",
            notes: "",
            category: .grammar
        ),
        Entry(
            franco: "El",
            pronunciation: "el",
            arabicScript: "ال",
            meaning: "The",
            notes: "",
            category: .grammar
        ),
        Entry(
            franco: "W",
            pronunciation: "weh",
            arabicScript: "و",
            meaning: "And",
            notes: "In casual Egyptian, 'and' sounds like a quick 'weh' or 'oo'",
            category: .grammar
        ),
        Entry(
            franco: "Wel",
            pronunciation: "wel",
            arabicScript: "وال",
            meaning: "And the",
            notes: "",
            category: .grammar
        ),
        Entry(
            franco: "Lel",
            pronunciation: "lel",
            arabicScript: "لل",
            meaning: "To the",
            notes: "",
            category: .grammar
        ),
        Entry(
            franco: "Le",
            pronunciation: "leh",
            arabicScript: "لـ",
            meaning: "To",
            notes: "",
            category: .grammar
        ),
        Entry(
            franco: "Ennaharda",
            pronunciation: "en-nah-HAR-dah",
            arabicScript: "النهاردة",
            meaning: "Today",
            notes: "Double 'n' because the 'l' in El blends into 'n'",
            category: .grammar
        ),
        Entry(
            franco: "Bokra",
            pronunciation: "BOK-rah",
            arabicScript: "بكرة",
            meaning: "Tomorrow",
            notes: "'BOK' rhymes with 'box' without the s",
            category: .grammar
        )
    ]
}
