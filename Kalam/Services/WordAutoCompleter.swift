import Foundation

struct AutoCompleteResult {
    var franco: String
    var pronunciation: String
    var arabicScript: String
    var meaning: String
    var category: String
    var gender: WordGender
    var notes: String
    var matchedKnownPhrase: Bool

    var isLexiconMatch: Bool { matchedKnownPhrase }
}

/// Offline Egyptian Arabic auto-completer:
/// Given just "how it sounds" (e.g., "habibti", "mish 3aref", "kwayesa")
/// and optionally "what it means", fills in standardized Franco-Arabic,
/// syllable pronunciation, Egyptian Arabic script, category, gender badge, and notes.
enum WordAutoCompleter {

    struct KnownPhrase {
        let keys: [String]
        let franco: String
        let pronunciation: String
        let arabicScript: String
        let meaning: String
        let category: WordCategory
        let gender: WordGender
        let notes: String
    }

    static func complete(soundInput: String, meaningInput: String) -> AutoCompleteResult {
        autoComplete(soundInput: soundInput, meaningInput: meaningInput)
    }

    static func autoComplete(soundInput: String, meaningInput: String) -> AutoCompleteResult {
        let rawSound = soundInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let rawMeaning = meaningInput.trimmingCharacters(in: .whitespacesAndNewlines)

        let normalizedSound = normalizeLookupKey(rawSound)
        let normalizedMeaning = rawMeaning.lowercased()

        // 1. Check exact or fuzzy match in Egyptian Arabic dictionary
        if let hit = findKnownPhrase(soundKey: normalizedSound, meaningLower: normalizedMeaning) {
            return AutoCompleteResult(
                franco: hit.franco,
                pronunciation: hit.pronunciation,
                arabicScript: hit.arabicScript,
                meaning: rawMeaning.isEmpty ? hit.meaning : rawMeaning,
                category: hit.category.rawValue,
                gender: hit.gender,
                notes: hit.notes,
                matchedKnownPhrase: true
            )
        }

        // 2. Fallback: smart rule-based Egyptian Arabic transliteration & tagging
        let cleanedFranco = formatFranco(rawSound)
        let generatedPronunciation = generatePronunciation(from: cleanedFranco)
        let generatedArabic = generateArabicScript(from: cleanedFranco)
        let detectedCategory = inferCategory(sound: cleanedFranco, meaning: rawMeaning)
        let detectedGender = inferGender(sound: cleanedFranco, meaning: rawMeaning)
        let generatedNotes = buildFrancoTipNote(for: cleanedFranco)

        return AutoCompleteResult(
            franco: cleanedFranco,
            pronunciation: generatedPronunciation,
            arabicScript: generatedArabic,
            meaning: rawMeaning,
            category: detectedCategory.rawValue,
            gender: detectedGender,
            notes: generatedNotes,
            matchedKnownPhrase: false
        )
    }

    // MARK: - Lookup
    private static func normalizeLookupKey(_ text: String) -> String {
        text.lowercased()
            .replacingOccurrences(of: "'", with: "2")
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "?", with: "")
            .replacingOccurrences(of: "!", with: "")
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    private static func findKnownPhrase(soundKey: String, meaningLower: String) -> KnownPhrase? {
        if !soundKey.isEmpty {
            if let exact = dictionary.first(where: { $0.keys.contains(soundKey) || normalizeLookupKey($0.franco) == soundKey }) {
                return exact
            }
            // Relaxed match ignoring numbers vs letters (e.g. "habibti" -> "7abibti")
            let relaxed = relaxFranco(soundKey)
            if let fuzzy = dictionary.first(where: { entry in
                entry.keys.contains { relaxFranco($0) == relaxed } || relaxFranco(normalizeLookupKey(entry.franco)) == relaxed
            }) {
                return fuzzy
            }
        }

        if soundKey.isEmpty && !meaningLower.isEmpty {
            return dictionary.first { $0.meaning.lowercased().contains(meaningLower) }
        }
        return nil
    }

    private static func relaxFranco(_ s: String) -> String {
        s.replacingOccurrences(of: "7", with: "h")
            .replacingOccurrences(of: "3", with: "a")
            .replacingOccurrences(of: "2", with: "a")
            .replacingOccurrences(of: "5", with: "kh")
            .replacingOccurrences(of: "ee", with: "i")
            .replacingOccurrences(of: "oo", with: "u")
            .replacingOccurrences(of: "ou", with: "u")
            .replacingOccurrences(of: "y", with: "i")
    }

    // MARK: - Formatting & Pronunciation Generator
    private static func formatFranco(_ input: String) -> String {
        guard !input.isEmpty else { return "" }
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return trimmed }
        return first.uppercased() + trimmed.dropFirst()
    }

    private static func generatePronunciation(from franco: String) -> String {
        let words = franco.split(separator: " ")
        let mappedWords = words.map { word -> String in
            var s = word.lowercased()
            s = s.replacingOccurrences(of: "7", with: "h")
            s = s.replacingOccurrences(of: "3", with: "a")
            s = s.replacingOccurrences(of: "2", with: "'")
            s = s.replacingOccurrences(of: "5", with: "kh")
            s = s.replacingOccurrences(of: "8", with: "gh")
            s = s.replacingOccurrences(of: "6", with: "t")
            s = s.replacingOccurrences(of: "9", with: "s")
            return syllabifyWord(s)
        }
        let joined = mappedWords.joined(separator: " ")
        guard let first = joined.first else { return joined }
        return first.uppercased() + joined.dropFirst()
    }

    private static func syllabifyWord(_ word: String) -> String {
        let chars = Array(word)
        guard chars.count > 4 else { return word }

        let vowels: Set<Character> = ["a", "e", "i", "o", "u"]
        var result = ""
        var i = 0

        while i < chars.count {
            result.append(chars[i])
            if vowels.contains(chars[i]) {
                // Consume consecutive vowels (ee, oo, ai, etc.)
                while i + 1 < chars.count && vowels.contains(chars[i + 1]) {
                    i += 1
                    result.append(chars[i])
                }
                // Insert hyphen before next CV syllable if enough chars remain
                if i + 2 < chars.count && !vowels.contains(chars[i + 1]) && vowels.contains(chars[i + 2]) {
                    result.append("-")
                } else if i + 3 < chars.count && !vowels.contains(chars[i + 1]) && !vowels.contains(chars[i + 2]) && vowels.contains(chars[i + 3]) {
                    // Keep digraphs (sh, kh, gh, th) together
                    let pair = String([chars[i + 1], chars[i + 2]])
                    if ["sh", "kh", "gh", "th", "ch"].contains(pair) {
                        result.append("-")
                    } else {
                        i += 1
                        result.append(chars[i])
                        result.append("-")
                    }
                }
            }
            i += 1
        }
        return result.trimmingCharacters(in: CharacterSet(charactersIn: "-"))
    }

    // MARK: - Rule-Based Egyptian Arabic Script Generator
    private static func generateArabicScript(from franco: String) -> String {
        let words = franco.lowercased().split(separator: " ")
        return words.map { transliterateWord(String($0)) }.joined(separator: " ")
    }

    private static func transliterateWord(_ word: String) -> String {
        // Common Egyptian function words
        switch word {
        case "el", "al": return "ال"
        case "w", "wa": return "و"
        case "fe", "fi", "fee": return "في"
        case "ya": return "يا"
        case "ana": return "أنا"
        case "enta": return "إنت"
        case "enty", "enti": return "إنتي"
        case "howa": return "هو"
        case "heya": return "هي"
        case "e7na", "ehna": return "إحنا"
        case "mish", "mesh": return "مش"
        case "awi", "awy", "2awi": return "أوي"
        case "eh", "eih": return "إيه"
        case "la", "la2": return "لأ"
        case "ah": return "آه"
        case "de", "di", "dee": return "دي"
        case "da": return "ده"
        default: break
        }

        let chars = Array(word)
        var out = ""
        var i = 0

        while i < chars.count {
            let remaining = chars.count - i
            let two = remaining >= 2 ? String([chars[i], chars[i + 1]]) : ""

            if two == "sh" { out += "ش"; i += 2; continue }
            if two == "kh" { out += "خ"; i += 2; continue }
            if two == "gh" { out += "غ"; i += 2; continue }
            if two == "th" { out += "ث"; i += 2; continue }
            if two == "ee" || two == "ei" { out += "ي"; i += 2; continue }
            if two == "oo" || two == "ou" { out += "و"; i += 2; continue }
            if two == "aa" { out += "ا"; i += 2; continue }
            if two == "ay" || two == "ai" { out += "اي"; i += 2; continue }

            let c = chars[i]
            let isFirst = (i == 0)
            let isLast = (i == chars.count - 1)

            switch c {
            case "2": out += isFirst ? "أ" : "ق"
            case "3": out += "ع"
            case "5": out += "خ"
            case "6": out += "ط"
            case "7": out += "ح"
            case "8": out += "غ"
            case "9": out += "ص"
            case "a":
                if isFirst { out += "أ" }
                else if isLast { out += "ة" }
                else { out += "ا" }
            case "b": out += "ب"
            case "c": out += "ك"
            case "d": out += "د"
            case "e":
                if isFirst { out += "إ" }
                else if isLast { out += "ي" }
                else { out += "ي" }
            case "f": out += "ف"
            case "g": out += "ج" // Egyptian hard G
            case "h": out += "ه"
            case "i": out += isFirst ? "إ" : "ي"
            case "j": out += "ج"
            case "k": out += "ك"
            case "l": out += "ل"
            case "m": out += "م"
            case "n": out += "ن"
            case "o": out += isFirst ? "أو" : "و"
            case "p": out += "ب"
            case "q": out += "ق"
            case "r": out += "ر"
            case "s": out += "س"
            case "t": out += "ت"
            case "u": out += "و"
            case "v": out += "ف"
            case "w": out += "و"
            case "x": out += "كس"
            case "y": out += "ي"
            case "z": out += "ز"
            default: break
            }
            i += 1
        }
        return out
    }

    // MARK: - Smart Category & Gender Inference
    private static func inferCategory(sound: String, meaning: String) -> WordCategory {
        let m = meaning.lowercased()
        let s = sound.lowercased()

        let romanceWords = ["love", "kiss", "cute", "beautiful", "handsome", "pretty", "miss you", "sweet", "babe", "baby", "darling", "princess", "girlfriend", "boyfriend", "heart", "sweetheart"]
        if romanceWords.contains(where: { m.contains($0) }) || s.contains("7abib") || s.contains("habib") || s.contains("ba7eb") {
            return .romance
        }

        let greetingWords = ["hello", "hi", "bye", "morning", "night", "evening", "thank", "sorry", "please", "welcome", "how are you", "good", "okay", "yes", "no", "fine", "excuse"]
        if greetingWords.contains(where: { m.contains($0) }) {
            return .greetings
        }

        let foodWords = ["food", "eat", "drink", "coffee", "tea", "water", "bread", "cheese", "milk", "sugar", "chicken", "meat", "rice", "fruit", "sweet", "hungry", "thirsty", "delicious", "dinner", "lunch", "breakfast", "restaurant"]
        if foodWords.contains(where: { m.contains($0) }) {
            return .food
        }

        let bodyWords = ["head", "hair", "eye", "nose", "ear", "mouth", "lip", "hand", "finger", "arm", "leg", "foot", "face", "neck", "shoulder", "back", "stomach"]
        if bodyWords.contains(where: { m.contains($0) }) {
            return .bodyParts
        }

        let clothingWords = ["shirt", "pants", "shoe", "dress", "jacket", "coat", "hat", "ring", "bag", "watch", "glasses", "sock", "blanket", "pillow", "bed", "phone", "car", "house", "room"]
        if clothingWords.contains(where: { m.contains($0) }) {
            return .clothing
        }

        let actionWords = ["go", "come", "walk", "run", "sleep", "wake", "speak", "talk", "listen", "look", "see", "want", "need", "know", "understand", "wait", "stop", "give", "take", "open", "close", "drive", "work", "study", "learn", "to "]
        if actionWords.contains(where: { m.contains($0) }) {
            return .actions
        }

        let grammarWords = ["where", "what", "when", "why", "who", "how", "because", "today", "tomorrow", "yesterday", "now", "later", "always", "never", "here", "there", "very", "little", "much"]
        if grammarWords.contains(where: { m.contains($0) }) {
            return .grammar
        }

        let peopleWords = ["man", "woman", "boy", "girl", "mom", "dad", "mother", "father", "brother", "sister", "friend", "family", "cat", "dog", "egypt", "cairo", "city"]
        if peopleWords.contains(where: { m.contains($0) }) {
            return .peoplePlaces
        }

        return .greetings
    }

    private static func inferGender(sound: String, meaning: String) -> WordGender {
        let m = meaning.lowercased()
        let s = sound.lowercased()

        let hasFemHint = m.contains("girl") || m.contains("woman") || m.contains("female") || m.contains("her") || m.contains("(f)") || s.contains("enty") || s.contains("enti") || s.hasSuffix("ik") || s.hasSuffix("ek") || s.hasSuffix("ti") || s.hasSuffix("ty")
        let hasMascHint = m.contains("guy") || m.contains("man") || m.contains("male") || m.contains("him") || m.contains("(m)") || s.contains("enta") || s.hasSuffix("ak")

        if hasFemHint && hasMascHint { return .both }
        if hasFemHint { return .feminine }
        if hasMascHint { return .masculine }
        return .neutral
    }

    private static func buildFrancoTipNote(for franco: String) -> String {
        var tips: [String] = []
        if franco.contains("2") { tips.append("2 = glottal stop (pause like 'uh-oh')") }
        if franco.contains("3") { tips.append("3 = deep throat 'A' (ع)") }
        if franco.contains("7") { tips.append("7 = breathy sharp 'H' (ح)") }
        if franco.contains("5") || franco.lowercased().contains("kh") { tips.append("kh/5 = raspy 'ch' like Bach (خ)") }
        if franco.lowercased().contains("gh") || franco.contains("8") { tips.append("gh = gargling French 'R' (غ)") }
        return tips.joined(separator: " • ")
    }

    // MARK: - Curated Egyptian Arabic Dictionary
    static let dictionary: [KnownPhrase] = [
        KnownPhrase(keys: ["habibi", "7abibi", "7abeebi", "habeebi"], franco: "7abibi", pronunciation: "Ha-bee-bee", arabicScript: "حبيبي", meaning: "My love / darling (to a guy)", category: .romance, gender: .masculine, notes: "Also used affectionately among friends"),
        KnownPhrase(keys: ["habibti", "7abibti", "7abeebti", "7abibty", "habibty"], franco: "7abibti", pronunciation: "Ha-beeb-tee", arabicScript: "حبيبتي", meaning: "My love / darling (to a girl)", category: .romance, gender: .feminine, notes: "Most common pet name for your girlfriend"),
        KnownPhrase(keys: ["bahebak", "ba7ebak"], franco: "Ba7ebak", pronunciation: "Ba-heb-ak", arabicScript: "بحبك", meaning: "I love you (to a guy)", category: .romance, gender: .masculine, notes: "Feminine form is Ba7ebik"),
        KnownPhrase(keys: ["bahebik", "ba7ebik", "ba7ebek"], franco: "Ba7ebik", pronunciation: "Ba-heb-ik", arabicScript: "بحبك", meaning: "I love you (to a girl)", category: .romance, gender: .feminine, notes: "Masculine form is Ba7ebak"),
        KnownPhrase(keys: ["wahashtini", "wa7ashtini", "wa7ashteny", "wahashteny"], franco: "Wa7ashtini", pronunciation: "Wa-hash-tee-nee", arabicScript: "وحشتيني", meaning: "I miss you (to a girl)", category: .romance, gender: .feminine, notes: "To a guy: Wa7ashteni (وحشتني)"),
        KnownPhrase(keys: ["ya albi", "ya 2albi", "albi", "2albi"], franco: "Ya 2albi", pronunciation: "Ya al-bee", arabicScript: "يا قلبي", meaning: "My heart", category: .romance, gender: .neutral, notes: "Sweet affectionate pet name"),
        KnownPhrase(keys: ["ya rohi", "ya ro7i", "ro7i", "rohi"], franco: "Ya ro7i", pronunciation: "Ya ro-hee", arabicScript: "يا روحي", meaning: "My soul", category: .romance, gender: .neutral, notes: "Deep romantic term of endearment"),
        KnownPhrase(keys: ["amar", "2amar", "qamar"], franco: "2amar", pronunciation: "A-mar", arabicScript: "قمر", meaning: "Moon / gorgeous", category: .romance, gender: .neutral, notes: "Huge Egyptian compliment (like calling someone radiant)"),
        KnownPhrase(keys: ["helw", "7elw"], franco: "7elw", pronunciation: "Helw", arabicScript: "حلو", meaning: "Nice / sweet / handsome", category: .romance, gender: .masculine, notes: "Feminine: 7elwa (حلوة)"),
        KnownPhrase(keys: ["helwa", "7elwa"], franco: "7elwa", pronunciation: "Hel-wa", arabicScript: "حلوة", meaning: "Pretty / sweet / nice (f)", category: .romance, gender: .feminine, notes: "Masculine: 7elw (حلو)"),
        KnownPhrase(keys: ["shater", "shatr"], franco: "Shater", pronunciation: "Sha-ter", arabicScript: "شاطر", meaning: "Smart / clever / well done (guy)", category: .romance, gender: .masculine, notes: "Feminine: Shatra (شاطرة)"),
        KnownPhrase(keys: ["shatra"], franco: "Shatra", pronunciation: "Shat-ra", arabicScript: "شاطرة", meaning: "Smart / clever / well done (girl)", category: .romance, gender: .feminine, notes: "Masculine: Shater (شاطر)"),
        KnownPhrase(keys: ["ezayak", "ezzayak", "izayak"], franco: "Ezayak", pronunciation: "Ez-za-yak", arabicScript: "إزيك", meaning: "How are you? (to a guy)", category: .greetings, gender: .masculine, notes: "To a girl: Ezayek (إزيك)"),
        KnownPhrase(keys: ["ezayek", "ezzayek", "izayek", "ezayik"], franco: "Ezayek", pronunciation: "Ez-za-yek", arabicScript: "إزيك", meaning: "How are you? (to a girl)", category: .greetings, gender: .feminine, notes: "To a guy: Ezayak (إزيك)"),
        KnownPhrase(keys: ["kwayes", "kowayes", "kwayis"], franco: "Kwayes", pronunciation: "Kwa-yes", arabicScript: "كويس", meaning: "Good / fine (masculine)", category: .greetings, gender: .masculine, notes: "Feminine: Kwayesa (كويسة)"),
        KnownPhrase(keys: ["kwayesa", "kowayesa", "kwayisa"], franco: "Kwayesa", pronunciation: "Kwa-ye-sa", arabicScript: "كويسة", meaning: "Good / fine (feminine)", category: .greetings, gender: .feminine, notes: "Masculine: Kwayes (كويس)"),
        KnownPhrase(keys: ["tamam"], franco: "Tamam", pronunciation: "Ta-mam", arabicScript: "تمام", meaning: "All good / perfect", category: .greetings, gender: .neutral, notes: "Very common response to '3amil eh?'"),
        KnownPhrase(keys: ["maalesh", "ma3lesh", "malesh"], franco: "Ma3lesh", pronunciation: "Ma-lesh", arabicScript: "معلش", meaning: "It's okay / never mind / sorry", category: .greetings, gender: .neutral, notes: "Classic all-purpose Egyptian comfort word"),
        KnownPhrase(keys: ["inshallah", "inshaallah", "enshallah"], franco: "Inshallah", pronunciation: "In-sha-al-lah", arabicScript: "إن شاء الله", meaning: "God willing / hopefully", category: .greetings, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["mashallah", "mashaallah"], franco: "Mashallah", pronunciation: "Ma-sha-al-lah", arabicScript: "ما شاء الله", meaning: "God has willed it (admiration)", category: .greetings, gender: .neutral, notes: "Used to admire something without giving evil eye"),
        KnownPhrase(keys: ["tesbah ala kheir", "tesba7 3ala kheir", "tisbah ala kheir"], franco: "Tesba7 3ala kheir", pronunciation: "Tes-bah a-la khayr", arabicScript: "تصبح على خير", meaning: "Good night (to a guy)", category: .greetings, gender: .masculine, notes: "To a girl: Tesba7i 3ala kheir"),
        KnownPhrase(keys: ["tesbahi ala kheir", "tesba7i 3ala kheir", "tesba7y 3ala kheir"], franco: "Tesba7i 3ala kheir", pronunciation: "Tes-ba-hee a-la khayr", arabicScript: "تصبحي على خير", meaning: "Good night (to a girl)", category: .greetings, gender: .feminine, notes: "Reply: W enta min ahlo"),
        KnownPhrase(keys: ["masa el kheir", "masa2 el kheir"], franco: "Masa2 el kheir", pronunciation: "Ma-sa' el khayr", arabicScript: "مساء الخير", meaning: "Good evening", category: .greetings, gender: .neutral, notes: "Reply: Masa2 el noor"),
        KnownPhrase(keys: ["afwan", "3afwan"], franco: "3afwan", pronunciation: "Af-wan", arabicScript: "عفواً", meaning: "You're welcome", category: .greetings, gender: .neutral, notes: "Response to Shukran"),
        KnownPhrase(keys: ["law samaht", "law sama7t"], franco: "Law sama7t", pronunciation: "Law sa-maht", arabicScript: "لو سمحت", meaning: "Excuse me / please (to a guy)", category: .greetings, gender: .masculine, notes: "To a girl: Law sama7ti"),
        KnownPhrase(keys: ["law samahti", "law sama7ti", "law sama7ty"], franco: "Law sama7ti", pronunciation: "Law sa-mah-tee", arabicScript: "لو سمحتي", meaning: "Excuse me / please (to a girl)", category: .greetings, gender: .feminine, notes: "To a guy: Law sama7t"),
        KnownPhrase(keys: ["ahlan", "ahlan wa sahlan"], franco: "Ahlan", pronunciation: "Ah-lan", arabicScript: "أهلاً", meaning: "Welcome / hello", category: .greetings, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["mish aref", "mish 3aref", "mesh 3aref", "mesh aref"], franco: "Mish 3aref", pronunciation: "Mish aa-ref", arabicScript: "مش عارف", meaning: "I don't know (male speaker)", category: .actions, gender: .masculine, notes: "Female speaker says: Mish 3arfa"),
        KnownPhrase(keys: ["mish arfa", "mish 3arfa", "mesh 3arfa"], franco: "Mish 3arfa", pronunciation: "Mish ar-fa", arabicScript: "مش عارفة", meaning: "I don't know (female speaker)", category: .actions, gender: .feminine, notes: "Male speaker says: Mish 3aref"),
        KnownPhrase(keys: ["mish fahem", "mesh fahem", "mish fahim"], franco: "Mish fahem", pronunciation: "Mish fa-hem", arabicScript: "مش فاهم", meaning: "I don't understand (m)", category: .actions, gender: .masculine, notes: "Female speaker: Mish fahma"),
        KnownPhrase(keys: ["ayez", "3ayez", "3ayz"], franco: "3ayez", pronunciation: "Aa-yez", arabicScript: "عايز", meaning: "I want (male speaker)", category: .actions, gender: .masculine, notes: "Female speaker: 3ayza (عايزة)"),
        KnownPhrase(keys: ["ayza", "3ayza"], franco: "3ayza", pronunciation: "Ay-za", arabicScript: "عايزة", meaning: "I want (female speaker)", category: .actions, gender: .feminine, notes: "Male speaker: 3ayez (عايز)"),
        KnownPhrase(keys: ["estanna", "istanna", "stanna"], franco: "Estanna", pronunciation: "Es-tan-na", arabicScript: "استنى", meaning: "Wait (to a guy)", category: .actions, gender: .masculine, notes: "To a girl: Estanni (استني)"),
        KnownPhrase(keys: ["estanni", "estanny", "istanni"], franco: "Estanni", pronunciation: "Es-tan-nee", arabicScript: "استني", meaning: "Wait (to a girl)", category: .actions, gender: .feminine, notes: "To a guy: Estanna"),
        KnownPhrase(keys: ["shwaya", "shwayya", "shewaya"], franco: "Shwaya", pronunciation: "Shwa-ya", arabicScript: "شوية", meaning: "A little bit", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["awi", "awy", "2awi"], franco: "Awi", pronunciation: "A-wee", arabicScript: "أوي", meaning: "Very / really", category: .grammar, gender: .neutral, notes: "Placed after adjective: '7elw awi' = really good"),
        KnownPhrase(keys: ["delwati", "delwa2ti", "delwa2ty"], franco: "Delwa2ti", pronunciation: "Del-wa'-tee", arabicScript: "دلوقتي", meaning: "Right now", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["embareh", "embare7", "imbare7"], franco: "Embare7", pronunciation: "Em-ba-reh", arabicScript: "إمبارح", meaning: "Yesterday", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["baadein", "ba3dein", "ba3den"], franco: "Ba3dein", pronunciation: "Ba-dayn", arabicScript: "بعدين", meaning: "Later", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["leeh", "leh", "leih"], franco: "Leih", pronunciation: "Lay", arabicScript: "ليه", meaning: "Why?", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["emta", "imta"], franco: "Emta", pronunciation: "Em-ta", arabicScript: "إمتى", meaning: "When?", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["meen", "min"], franco: "Meen", pronunciation: "Meen", arabicScript: "مين", meaning: "Who?", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["hena", "hina"], franco: "Hena", pronunciation: "He-na", arabicScript: "هنا", meaning: "Here", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["henak", "hinak"], franco: "Henak", pronunciation: "He-nak", arabicScript: "هناك", meaning: "There", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["keda", "kida"], franco: "Keda", pronunciation: "Ke-da", arabicScript: "كده", meaning: "Like this / so", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["sah", "sa7"], franco: "Sa7", pronunciation: "Sah", arabicScript: "صح", meaning: "Right / correct / true", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["ghalat"], franco: "Ghalat", pronunciation: "Gha-lat", arabicScript: "غلط", meaning: "Wrong", category: .grammar, gender: .neutral, notes: "Gh = gargling R sound"),
        KnownPhrase(keys: ["ahwa", "2ahwa", "qahwa", "kahwa"], franco: "2ahwa", pronunciation: "Ah-wa", arabicScript: "قهوة", meaning: "Coffee / café", category: .food, gender: .neutral, notes: "2 = glottal stop"),
        KnownPhrase(keys: ["shai", "shay"], franco: "Shai", pronunciation: "Shay", arabicScript: "شاي", meaning: "Tea", category: .food, gender: .neutral, notes: "Shai bel na3na3 = mint tea"),
        KnownPhrase(keys: ["gawan", "ga3an", "ga3aan"], franco: "Ga3an", pronunciation: "Ga-aan", arabicScript: "جعان", meaning: "Hungry (m)", category: .food, gender: .masculine, notes: "Feminine: Ga3ana (جعانة)"),
        KnownPhrase(keys: ["gaana", "ga3ana"], franco: "Ga3ana", pronunciation: "Ga-aa-na", arabicScript: "جعانة", meaning: "Hungry (f)", category: .food, gender: .feminine, notes: "Masculine: Ga3an"),
        KnownPhrase(keys: ["atshan", "3atshan"], franco: "3atshan", pronunciation: "At-shan", arabicScript: "عطشان", meaning: "Thirsty (m)", category: .food, gender: .masculine, notes: "Feminine: 3atshana"),
        KnownPhrase(keys: ["felous", "filous", "flous"], franco: "Felous", pronunciation: "Fe-loos", arabicScript: "فلوس", meaning: "Money", category: .clothing, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["be kam", "bekam", "bi kam"], franco: "Be kam?", pronunciation: "Be kam", arabicScript: "بكام؟", meaning: "How much is it?", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["melaaya", "melaya"], franco: "Melaaya", pronunciation: "Me-laa-ya", arabicScript: "ملاية", meaning: "Bedsheet", category: .clothing, gender: .neutral, notes: "Makhadda = pillow"),
        KnownPhrase(keys: ["beit", "bet", "bayt"], franco: "Beit", pronunciation: "Bayt", arabicScript: "بيت", meaning: "House / home", category: .peoplePlaces, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["kalb"], franco: "Kalb", pronunciation: "Kalb", arabicScript: "كلب", meaning: "Dog", category: .peoplePlaces, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["okht", "okhty", "okhti"], franco: "Okht", pronunciation: "Okht", arabicScript: "أخت", meaning: "Sister", category: .peoplePlaces, gender: .feminine, notes: "Okhti = my sister"),
        KnownPhrase(keys: ["mama", "ommi", "omi"], franco: "Mama", pronunciation: "Ma-ma", arabicScript: "ماما", meaning: "Mom", category: .peoplePlaces, gender: .feminine, notes: ""),
        KnownPhrase(keys: ["baba", "aboya"], franco: "Baba", pronunciation: "Ba-ba", arabicScript: "بابا", meaning: "Dad", category: .peoplePlaces, gender: .masculine, notes: "")
    ]
}
