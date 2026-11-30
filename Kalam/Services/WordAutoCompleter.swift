import Foundation

struct AutoCompleteResult {
    var franco: String
    var pronunciation: String
    var arabicScript: String
    var meaning: String
    var category: String
    var gender: WordGender
    var counterpartFranco: String = ""
    var counterpartPronunciation: String = ""
    var counterpartArabicScript: String = ""
    var notes: String
    var matchedKnownPhrase: Bool

    var isLexiconMatch: Bool { matchedKnownPhrase }
}

/// Offline Egyptian Arabic auto-completer:
/// Given just "how it sounds" (e.g., "habibti", "mish 3aref", "kwayesa")
/// and optionally "what it means", fills in standardized Franco-Arabic,
/// easy-to-read CAPS-stressed English phonetics, Egyptian Arabic script,
/// category, gender badge, and pronunciation tips.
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
            let pair = resolveCounterpart(franco: hit.franco, gender: hit.gender)
            return AutoCompleteResult(
                franco: hit.franco,
                pronunciation: hit.pronunciation,
                arabicScript: hit.arabicScript,
                meaning: rawMeaning.isEmpty ? hit.meaning : rawMeaning,
                category: hit.category.rawValue,
                gender: hit.gender,
                counterpartFranco: pair.franco,
                counterpartPronunciation: pair.pronunciation,
                counterpartArabicScript: pair.arabicScript,
                notes: hit.notes,
                matchedKnownPhrase: true
            )
        }

        // 2. Check starter SeedData entries so any starter phrase also gets an exact curated match
        if let seedHit = findSeedEntry(soundKey: normalizedSound) {
            let normKey = seedHit.franco.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            let gender = SeedData.starterGenderMap[normKey] ?? .neutral
            let pair = resolveCounterpart(franco: seedHit.franco, gender: gender)
            return AutoCompleteResult(
                franco: seedHit.franco,
                pronunciation: seedHit.pronunciation,
                arabicScript: seedHit.arabicScript,
                meaning: rawMeaning.isEmpty ? seedHit.meaning : rawMeaning,
                category: seedHit.category.rawValue,
                gender: gender,
                counterpartFranco: pair.franco,
                counterpartPronunciation: pair.pronunciation,
                counterpartArabicScript: pair.arabicScript,
                notes: seedHit.notes,
                matchedKnownPhrase: true
            )
        }

        // 3. Fallback: smart rule-based Egyptian Arabic phonetics, script, gender pair & tagging
        let cleanedFranco = formatFranco(rawSound)
        let generatedPronunciation = generatePronunciation(from: cleanedFranco)
        let generatedArabic = generateArabicScript(from: cleanedFranco)
        let detectedCategory = inferCategory(sound: cleanedFranco, meaning: rawMeaning)
        let detectedGender = inferGender(sound: cleanedFranco, meaning: rawMeaning)
        let pair = resolveCounterpart(franco: cleanedFranco, gender: detectedGender)
        let generatedNotes = buildFrancoTipNote(for: cleanedFranco)

        return AutoCompleteResult(
            franco: cleanedFranco,
            pronunciation: generatedPronunciation,
            arabicScript: generatedArabic,
            meaning: rawMeaning,
            category: detectedCategory.rawValue,
            gender: detectedGender,
            counterpartFranco: pair.franco,
            counterpartPronunciation: pair.pronunciation,
            counterpartArabicScript: pair.arabicScript,
            notes: generatedNotes,
            matchedKnownPhrase: false
        )
    }

    /// Generates an Arabic script fallback for TTS when a custom word has no Arabic script entered.
    static func arabicScriptForTTS(from franco: String) -> String {
        let norm = normalizeLookupKey(franco)
        if let hit = findKnownPhrase(soundKey: norm, meaningLower: "") {
            return hit.arabicScript
        }
        if let seedHit = findSeedEntry(soundKey: norm) {
            return seedHit.arabicScript
        }
        return generateArabicScript(from: franco)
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

    private static func findSeedEntry(soundKey: String) -> SeedData.Entry? {
        guard !soundKey.isEmpty else { return nil }
        if let exact = SeedData.allEntries.first(where: { normalizeLookupKey($0.franco) == soundKey }) {
            return exact
        }
        let relaxed = relaxFranco(soundKey)
        return SeedData.allEntries.first { relaxFranco(normalizeLookupKey($0.franco)) == relaxed }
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

    // MARK: - Formatting & Clear English Phonetic Generator
    private static func formatFranco(_ input: String) -> String {
        guard !input.isEmpty else { return "" }
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return trimmed }
        return first.uppercased() + trimmed.dropFirst()
    }

    /// Converts any Franco-Arabic input into clear, hyphenated English phonetics
    /// with the stressed syllable in CAPS (e.g. "kwayesa" -> "kwah-YEH-sah").
    static func generatePronunciation(from franco: String) -> String {
        let words = franco.split(separator: " ")
        let mappedWords = words.map { rawWord -> String in
            let lower = rawWord.lowercased()

            // Common Egyptian function words with exact intuitive sounds
            switch lower {
            case "eh", "eih": return "ay"
            case "el", "al": return "el"
            case "w", "wa": return "weh"
            case "wel": return "wel"
            case "fe", "fi", "fee": return "fee"
            case "ya": return "yah"
            case "ana": return "AH-nah"
            case "enta": return "EN-tah"
            case "enty", "enti": return "EN-tee"
            case "howa": return "HO-wah"
            case "heya": return "HEY-yah"
            case "e7na", "ehna": return "EH-nah"
            case "mish", "mesh": return "mish"
            case "awi", "awy", "2awi": return "AH-wee"
            case "la", "la2": return "lah'"
            case "ah": return "ah"
            case "de", "di", "dee": return "dee"
            case "da": return "dah"
            case "men", "min": return "min"
            case "3ala", "ala": return "AH-lah"
            case "3al": return "al"
            default: break
            }

            var s = lower
            // Replace Franco numbers cleanly
            if s.hasPrefix("2") {
                s = String(s.dropFirst())
            }
            s = s.replacingOccurrences(of: "7", with: "h")
            s = s.replacingOccurrences(of: "3", with: "a")
            s = s.replacingOccurrences(of: "2", with: "'")
            s = s.replacingOccurrences(of: "5", with: "kh")
            s = s.replacingOccurrences(of: "8", with: "gh")
            s = s.replacingOccurrences(of: "6", with: "t")
            s = s.replacingOccurrences(of: "9", with: "s")

            // Normalize common Franco vowel spellings into clearer English sounds
            s = s.replacingOccurrences(of: "ei", with: "ay")
            s = s.replacingOccurrences(of: "ey", with: "ay")
            s = s.replacingOccurrences(of: "ou", with: "oo")

            let rawSyllables = splitIntoSyllables(s)
            let polished = rawSyllables.enumerated().map { idx, syl -> String in
                polishSyllableForEnglishReader(syl, isLast: idx == rawSyllables.count - 1)
            }

            guard polished.count > 1 else {
                return polished.first ?? s
            }

            // Apply Egyptian Arabic stress rule:
            // - Stress final syllable if it has a long vowel (ee, oo, aa, ay, ahn) or ends in 2 consonants
            // - Otherwise stress the second-to-last syllable (penultimate)
            let last = polished[polished.count - 1]
            let stressLast = last.contains("ee")
                || last.contains("oo")
                || last.contains("aa")
                || last.contains("ay")
                || last.hasSuffix("ahn")
                || last.hasSuffix("ahb")
                || last.hasSuffix("ahs")
            let stressIdx = stressLast ? polished.count - 1 : max(0, polished.count - 2)

            return polished.enumerated().map { idx, syl in
                idx == stressIdx ? syl.uppercased() : syl.lowercased()
            }.joined(separator: "-")
        }

        return mappedWords.joined(separator: " ")
    }

    private static func splitIntoSyllables(_ word: String) -> [String] {
        let chars = Array(word)
        guard chars.count > 3 else { return [word] }

        let vowels: Set<Character> = ["a", "e", "i", "o", "u"]
        var result = ""
        var i = 0

        while i < chars.count {
            result.append(chars[i])
            if vowels.contains(chars[i]) {
                while i + 1 < chars.count && vowels.contains(chars[i + 1]) {
                    i += 1
                    result.append(chars[i])
                }
                if i + 2 < chars.count && !vowels.contains(chars[i + 1]) && vowels.contains(chars[i + 2]) {
                    result.append("-")
                } else if i + 3 < chars.count && !vowels.contains(chars[i + 1]) && !vowels.contains(chars[i + 2]) && vowels.contains(chars[i + 3]) {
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

        return result
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
            .split(separator: "-")
            .map(String.init)
    }

    /// Makes individual syllables immediately readable to an English speaker.
    private static func polishSyllableForEnglishReader(_ syl: String, isLast: Bool) -> String {
        var s = syl
        // Open "-a" -> "-ah" (so "ga-mi-la" becomes "gah-mee-lah")
        if s.hasSuffix("a") && !s.hasSuffix("aa") && !s.hasSuffix("ah") && s.count >= 2 {
            s += "h"
        }
        // Final "-i" or "-y" (not "-ay") -> "-ee"
        if isLast {
            if s.hasSuffix("i") && !s.hasSuffix("ai") && !s.hasSuffix("ei") {
                s = String(s.dropLast()) + "ee"
            } else if s.hasSuffix("y") && !s.hasSuffix("ay") && !s.hasSuffix("ey") && !s.hasSuffix("oy") {
                s = String(s.dropLast()) + "ee"
            }
        }
        return s
    }

    // MARK: - Rule-Based Egyptian Arabic Script Generator
    private static func generateArabicScript(from franco: String) -> String {
        let words = franco.lowercased().split(separator: " ")
        return words.map { transliterateWord(String($0)) }.joined(separator: " ")
    }

    private static func transliterateWord(_ word: String) -> String {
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
            case "g": out += "ج"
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

    // MARK: - Automatic Girl ↔ Guy Counterpart Generator
    private static let curatedCounterparts: [String: (franco: String, pronunciation: String, arabic: String)] = [
        "7abibi": ("7abibti", "hah-BEEB-tee", "حبيبتي"),
        "7abibti": ("7abibi", "hah-BEE-bee", "حبيبي"),
        "ba7ebak": ("Ba7ebik", "bah-HEB-bik", "بحبك"),
        "ba7ebik": ("Ba7ebak", "bah-HEB-bak", "بحبك"),
        "wa7ashtini": ("Wa7ashteni", "wah-hash-TEH-nee", "وحشتني"),
        "7elw": ("7elwa", "HEL-wah", "حلوة"),
        "7elwa": ("7elw", "helw", "حلو"),
        "shater": ("Shatra", "SHAHT-rah", "شاطرة"),
        "shatra": ("Shater", "SHAH-ter", "شاطر"),
        "ezayak": ("Ezayek", "ez-ZAY-yek", "إزيك"),
        "ezayek": ("Ezayak", "ez-ZAY-yak", "إزيك"),
        "kwayes": ("Kwayesa", "kwah-YEH-sah", "كويسة"),
        "kwayesa": ("Kwayes", "kwah-YES", "كويس"),
        "tesba7 3ala kheir": ("Tesba7i 3ala kheir", "tes-BAH-hee AH-lah khayr", "تصبحي على خير"),
        "tesba7i 3ala kheir": ("Tesba7 3ala kheir", "TES-bah AH-lah khayr", "تصبح على خير"),
        "law sama7t": ("Law sama7ti", "low sah-MAH-tee", "لو سمحتي"),
        "law sama7ti": ("Law sama7t", "low sah-MAHT", "لو سمحت"),
        "mish 3aref": ("Mish 3arfa", "mish AR-fah", "مش عارفة"),
        "mish 3arfa": ("Mish 3aref", "mish AA-ref", "مش عارف"),
        "mish fahem": ("Mish fahma", "mish FAH-mah", "مش فاهمة"),
        "3ayez": ("3ayza", "AY-zah", "عايزة"),
        "3ayza": ("3ayez", "AA-yez", "عايز"),
        "estanna": ("Estanni", "es-TAHN-nee", "استني"),
        "estanni": ("Estanna", "es-TAHN-nah", "استنى"),
        "ga3an": ("Ga3ana", "gah-AA-nah", "جعانة"),
        "ga3ana": ("Ga3an", "gah-AAN", "جعان"),
        "3atshan": ("3atshana", "at-SHAH-nah", "عطشانة"),
        "ashoofek bokra": ("Ashoofak bokra", "ah-SHOO-fak BOK-rah", "أشوفك بكرة")
    ]

    static func resolveCounterpart(franco: String, gender: WordGender) -> (franco: String, pronunciation: String, arabicScript: String) {
        let norm = normalizeLookupKey(franco)
        if let hit = curatedCounterparts[norm] {
            return (hit.franco, hit.pronunciation, hit.arabic)
        }
        if let seedPair = SeedData.starterCounterpartMap[norm] {
            return (seedPair.franco, seedPair.pronunciation, seedPair.arabicScript)
        }

        guard gender == .masculine || gender == .feminine else {
            return ("", "", "")
        }

        // Rule-based Egyptian Arabic gender counterpart generation
        let lower = franco.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !lower.isEmpty else { return ("", "", "") }

        var alt = lower
        if gender == .feminine {
            // Girl -> Guy
            alt = alt.replacingOccurrences(of: "enty ", with: "enta ")
                .replacingOccurrences(of: "enti ", with: "enta ")
            if alt.hasSuffix("ik") || alt.hasSuffix("ek") {
                alt = String(alt.dropLast(2)) + "ak"
            } else if alt.hasSuffix("ti") || alt.hasSuffix("ty") {
                alt = String(alt.dropLast(1))
            } else if alt.hasSuffix("a") && alt.count > 3 {
                alt = String(alt.dropLast(1))
            } else {
                return ("", "", "")
            }
        } else {
            // Guy -> Girl
            alt = alt.replacingOccurrences(of: "enta ", with: "enty ")
            if alt.hasSuffix("ak") {
                alt = String(alt.dropLast(2)) + "ik"
            } else if !alt.hasSuffix("a") && !alt.hasSuffix("i") && !alt.hasSuffix("y") && alt.count > 2 {
                alt += "a"
            } else {
                return ("", "", "")
            }
        }

        guard alt != lower else { return ("", "", "") }
        let formatted = formatFranco(alt)
        return (formatted, generatePronunciation(from: formatted), generateArabicScript(from: formatted))
    }

    // MARK: - Curated Egyptian Arabic Dictionary (CAPS = stressed syllable)
    static let dictionary: [KnownPhrase] = [
        KnownPhrase(keys: ["habibi", "7abibi", "7abeebi", "habeebi"], franco: "7abibi", pronunciation: "hah-BEE-bee", arabicScript: "حبيبي", meaning: "My love / darling (to a guy)", category: .romance, gender: .masculine, notes: "Also used affectionately among friends"),
        KnownPhrase(keys: ["habibti", "7abibti", "7abeebti", "7abibty", "habibty"], franco: "7abibti", pronunciation: "hah-BEEB-tee", arabicScript: "حبيبتي", meaning: "My love / darling (to a girl)", category: .romance, gender: .feminine, notes: "Most common pet name for your girlfriend"),
        KnownPhrase(keys: ["bahebak", "ba7ebak"], franco: "Ba7ebak", pronunciation: "bah-HEB-bak", arabicScript: "بحبك", meaning: "I love you (to a guy)", category: .romance, gender: .masculine, notes: "Feminine form is Ba7ebik (bah-HEB-bik)"),
        KnownPhrase(keys: ["bahebik", "ba7ebik", "ba7ebek"], franco: "Ba7ebik", pronunciation: "bah-HEB-bik", arabicScript: "بحبك", meaning: "I love you (to a girl)", category: .romance, gender: .feminine, notes: "Masculine form is Ba7ebak (bah-HEB-bak)"),
        KnownPhrase(keys: ["wahashtini", "wa7ashtini", "wa7ashteny", "wahashteny", "we7eshtini"], franco: "Wa7ashtini", pronunciation: "wah-hash-TEE-nee", arabicScript: "وحشتيني", meaning: "I miss you (to a girl)", category: .romance, gender: .feminine, notes: "To a guy: Wa7ashteni (wah-hash-TEH-nee)"),
        KnownPhrase(keys: ["ya albi", "ya 2albi", "albi", "2albi"], franco: "Ya 2albi", pronunciation: "yah AL-bee", arabicScript: "يا قلبي", meaning: "My heart", category: .romance, gender: .neutral, notes: "Sweet affectionate pet name"),
        KnownPhrase(keys: ["ya rohi", "ya ro7i", "ro7i", "rohi"], franco: "Ya ro7i", pronunciation: "yah ROH-hee", arabicScript: "يا روحي", meaning: "My soul", category: .romance, gender: .neutral, notes: "Deep romantic term of endearment"),
        KnownPhrase(keys: ["amar", "2amar", "qamar"], franco: "2amar", pronunciation: "AH-mar", arabicScript: "قمر", meaning: "Moon / gorgeous", category: .romance, gender: .neutral, notes: "Huge Egyptian compliment (like calling someone radiant)"),
        KnownPhrase(keys: ["helw", "7elw"], franco: "7elw", pronunciation: "helw", arabicScript: "حلو", meaning: "Nice / sweet / handsome", category: .romance, gender: .masculine, notes: "'hel-oo' said fast; feminine: 7elwa (HEL-wah)"),
        KnownPhrase(keys: ["helwa", "7elwa"], franco: "7elwa", pronunciation: "HEL-wah", arabicScript: "حلوة", meaning: "Pretty / sweet / nice (f)", category: .romance, gender: .feminine, notes: "Masculine: 7elw (حلو)"),
        KnownPhrase(keys: ["shater", "shatr"], franco: "Shater", pronunciation: "SHAH-ter", arabicScript: "شاطر", meaning: "Smart / clever / well done (guy)", category: .romance, gender: .masculine, notes: "Feminine: Shatra (SHAHT-rah)"),
        KnownPhrase(keys: ["shatra"], franco: "Shatra", pronunciation: "SHAHT-rah", arabicScript: "شاطرة", meaning: "Smart / clever / well done (girl)", category: .romance, gender: .feminine, notes: "Masculine: Shater (SHAH-ter)"),
        KnownPhrase(keys: ["ezayak", "ezzayak", "izayak"], franco: "Ezayak", pronunciation: "ez-ZAY-yak", arabicScript: "إزيك", meaning: "How are you? (to a guy)", category: .greetings, gender: .masculine, notes: "To a girl: Ezayek (ez-ZAY-yek)"),
        KnownPhrase(keys: ["ezayek", "ezzayek", "izayek", "ezayik"], franco: "Ezayek", pronunciation: "ez-ZAY-yek", arabicScript: "إزيك", meaning: "How are you? (to a girl)", category: .greetings, gender: .feminine, notes: "To a guy: Ezayak (ez-ZAY-yak)"),
        KnownPhrase(keys: ["kwayes", "kowayes", "kwayis"], franco: "Kwayes", pronunciation: "kwah-YES", arabicScript: "كويس", meaning: "Good / fine (masculine)", category: .greetings, gender: .masculine, notes: "Feminine: Kwayesa (kwah-YEH-sah)"),
        KnownPhrase(keys: ["kwayesa", "kowayesa", "kwayisa"], franco: "Kwayesa", pronunciation: "kwah-YEH-sah", arabicScript: "كويسة", meaning: "Good / fine (feminine)", category: .greetings, gender: .feminine, notes: "Masculine: Kwayes (kwah-YES)"),
        KnownPhrase(keys: ["tamam"], franco: "Tamam", pronunciation: "tah-MAHM", arabicScript: "تمام", meaning: "All good / perfect", category: .greetings, gender: .neutral, notes: "Very common response to '3amil eh?'"),
        KnownPhrase(keys: ["maalesh", "ma3lesh", "malesh"], franco: "Ma3lesh", pronunciation: "mah-LESH", arabicScript: "معلش", meaning: "It's okay / never mind / sorry", category: .greetings, gender: .neutral, notes: "Classic all-purpose Egyptian comfort word"),
        KnownPhrase(keys: ["inshallah", "inshaallah", "enshallah"], franco: "Inshallah", pronunciation: "in-SHAH-al-LAH", arabicScript: "إن شاء الله", meaning: "God willing / hopefully", category: .greetings, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["mashallah", "mashaallah"], franco: "Mashallah", pronunciation: "mah-SHAH-al-LAH", arabicScript: "ما شاء الله", meaning: "God has willed it (admiration)", category: .greetings, gender: .neutral, notes: "Used to admire something without giving evil eye"),
        KnownPhrase(keys: ["tesbah ala kheir", "tesba7 3ala kheir", "tisbah ala kheir"], franco: "Tesba7 3ala kheir", pronunciation: "TES-bah AH-lah khayr", arabicScript: "تصبح على خير", meaning: "Good night (to a guy)", category: .greetings, gender: .masculine, notes: "To a girl: Tesba7i 3ala kheir"),
        KnownPhrase(keys: ["tesbahi ala kheir", "tesba7i 3ala kheir", "tesba7y 3ala kheir"], franco: "Tesba7i 3ala kheir", pronunciation: "tes-BAH-hee AH-lah khayr", arabicScript: "تصبحي على خير", meaning: "Good night (to a girl)", category: .greetings, gender: .feminine, notes: "Reply: W enta min ahlo (wen-tah min AH-loh)"),
        KnownPhrase(keys: ["masa el kheir", "masa2 el kheir"], franco: "Masa2 el kheir", pronunciation: "mah-SAH' el-khayr", arabicScript: "مساء الخير", meaning: "Good evening", category: .greetings, gender: .neutral, notes: "Reply: Masa2 el noor (mah-SAH' en-NOOR)"),
        KnownPhrase(keys: ["afwan", "3afwan"], franco: "3afwan", pronunciation: "AF-wahn", arabicScript: "عفواً", meaning: "You're welcome", category: .greetings, gender: .neutral, notes: "Response to Shukran"),
        KnownPhrase(keys: ["law samaht", "law sama7t"], franco: "Law sama7t", pronunciation: "low sah-MAHT", arabicScript: "لو سمحت", meaning: "Excuse me / please (to a guy)", category: .greetings, gender: .masculine, notes: "'low' rhymes with 'cow'; to a girl: Law sama7ti"),
        KnownPhrase(keys: ["law samahti", "law sama7ti", "law sama7ty"], franco: "Law sama7ti", pronunciation: "low sah-MAH-tee", arabicScript: "لو سمحتي", meaning: "Excuse me / please (to a girl)", category: .greetings, gender: .feminine, notes: "'low' rhymes with 'cow'; to a guy: Law sama7t"),
        KnownPhrase(keys: ["ahlan", "ahlan wa sahlan"], franco: "Ahlan", pronunciation: "AH-lahn", arabicScript: "أهلاً", meaning: "Welcome / hello", category: .greetings, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["mish aref", "mish 3aref", "mesh 3aref", "mesh aref"], franco: "Mish 3aref", pronunciation: "mish AA-ref", arabicScript: "مش عارف", meaning: "I don't know (male speaker)", category: .actions, gender: .masculine, notes: "Female speaker says: Mish 3arfa (mish AR-fah)"),
        KnownPhrase(keys: ["mish arfa", "mish 3arfa", "mesh 3arfa"], franco: "Mish 3arfa", pronunciation: "mish AR-fah", arabicScript: "مش عارفة", meaning: "I don't know (female speaker)", category: .actions, gender: .feminine, notes: "Male speaker says: Mish 3aref (mish AA-ref)"),
        KnownPhrase(keys: ["mish fahem", "mesh fahem", "mish fahim"], franco: "Mish fahem", pronunciation: "mish FAH-hem", arabicScript: "مش فاهم", meaning: "I don't understand (m)", category: .actions, gender: .masculine, notes: "Female speaker: Mish fahma (mish FAH-mah)"),
        KnownPhrase(keys: ["ayez", "3ayez", "3ayz"], franco: "3ayez", pronunciation: "AA-yez", arabicScript: "عايز", meaning: "I want (male speaker)", category: .actions, gender: .masculine, notes: "Female speaker: 3ayza (AY-zah)"),
        KnownPhrase(keys: ["ayza", "3ayza"], franco: "3ayza", pronunciation: "AY-zah", arabicScript: "عايزة", meaning: "I want (female speaker)", category: .actions, gender: .feminine, notes: "Male speaker: 3ayez (AA-yez)"),
        KnownPhrase(keys: ["estanna", "istanna", "stanna"], franco: "Estanna", pronunciation: "es-TAHN-nah", arabicScript: "استنى", meaning: "Wait (to a guy)", category: .actions, gender: .masculine, notes: "To a girl: Estanni (es-TAHN-nee)"),
        KnownPhrase(keys: ["estanni", "estanny", "istanni"], franco: "Estanni", pronunciation: "es-TAHN-nee", arabicScript: "استني", meaning: "Wait (to a girl)", category: .actions, gender: .feminine, notes: "To a guy: Estanna (es-TAHN-nah)"),
        KnownPhrase(keys: ["shwaya", "shwayya", "shewaya"], franco: "Shwaya", pronunciation: "shwah-YAH", arabicScript: "شوية", meaning: "A little bit", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["awi", "awy", "2awi"], franco: "Awi", pronunciation: "AH-wee", arabicScript: "أوي", meaning: "Very / really", category: .grammar, gender: .neutral, notes: "Placed after adjective: '7elw awi' = really good"),
        KnownPhrase(keys: ["delwati", "delwa2ti", "delwa2ty"], franco: "Delwa2ti", pronunciation: "del-WA'-tee", arabicScript: "دلوقتي", meaning: "Right now", category: .grammar, gender: .neutral, notes: "Quick glottal pause before '-tee'"),
        KnownPhrase(keys: ["embareh", "embare7", "imbare7"], franco: "Embare7", pronunciation: "em-BAH-reh", arabicScript: "إمبارح", meaning: "Yesterday", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["baadein", "ba3dein", "ba3den"], franco: "Ba3dein", pronunciation: "bah-DAYN", arabicScript: "بعدين", meaning: "Later", category: .grammar, gender: .neutral, notes: "'DAYN' rhymes with 'rain'"),
        KnownPhrase(keys: ["leeh", "leh", "leih"], franco: "Leih", pronunciation: "lay", arabicScript: "ليه", meaning: "Why?", category: .grammar, gender: .neutral, notes: "Rhymes with 'say'"),
        KnownPhrase(keys: ["emta", "imta"], franco: "Emta", pronunciation: "EM-tah", arabicScript: "إمتى", meaning: "When?", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["meen", "min"], franco: "Meen", pronunciation: "meen", arabicScript: "مين", meaning: "Who?", category: .grammar, gender: .neutral, notes: "Rhymes with 'seen'"),
        KnownPhrase(keys: ["hena", "hina"], franco: "Hena", pronunciation: "HEH-nah", arabicScript: "هنا", meaning: "Here", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["henak", "hinak"], franco: "Henak", pronunciation: "heh-NAHK", arabicScript: "هناك", meaning: "There", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["keda", "kida"], franco: "Keda", pronunciation: "KEH-dah", arabicScript: "كده", meaning: "Like this / so", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["sah", "sa7"], franco: "Sa7", pronunciation: "sahh", arabicScript: "صح", meaning: "Right / correct / true", category: .grammar, gender: .neutral, notes: "Breathy 'h' at the end"),
        KnownPhrase(keys: ["ghalat"], franco: "Ghalat", pronunciation: "GHAH-laht", arabicScript: "غلط", meaning: "Wrong", category: .grammar, gender: .neutral, notes: "Gh = gargling French R sound"),
        KnownPhrase(keys: ["ahwa", "2ahwa", "qahwa", "kahwa"], franco: "2ahwa", pronunciation: "AH-wah", arabicScript: "قهوة", meaning: "Coffee / café", category: .food, gender: .neutral, notes: "Starts with a crisp glottal catch"),
        KnownPhrase(keys: ["shai", "shay"], franco: "Shai", pronunciation: "shy", arabicScript: "شاي", meaning: "Tea", category: .food, gender: .neutral, notes: "Rhymes with 'sky'; Shai bel na3na3 = mint tea"),
        KnownPhrase(keys: ["gawan", "ga3an", "ga3aan"], franco: "Ga3an", pronunciation: "gah-AAN", arabicScript: "جعان", meaning: "Hungry (m)", category: .food, gender: .masculine, notes: "Hard G; feminine: Ga3ana (gah-AA-nah)"),
        KnownPhrase(keys: ["gaana", "ga3ana"], franco: "Ga3ana", pronunciation: "gah-AA-nah", arabicScript: "جعانة", meaning: "Hungry (f)", category: .food, gender: .feminine, notes: "Hard G; masculine: Ga3an (gah-AAN)"),
        KnownPhrase(keys: ["atshan", "3atshan"], franco: "3atshan", pronunciation: "at-SHAHN", arabicScript: "عطشان", meaning: "Thirsty (m)", category: .food, gender: .masculine, notes: "Feminine: 3atshana (at-SHAH-nah)"),
        KnownPhrase(keys: ["felous", "filous", "flous"], franco: "Felous", pronunciation: "feh-LOOSS", arabicScript: "فلوس", meaning: "Money", category: .clothing, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["be kam", "bekam", "bi kam"], franco: "Be kam?", pronunciation: "beh-KAHM", arabicScript: "بكام؟", meaning: "How much is it?", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["melaaya", "melaya"], franco: "Melaaya", pronunciation: "meh-LAH-yah", arabicScript: "ملاية", meaning: "Bedsheet", category: .clothing, gender: .neutral, notes: "Makhadda = pillow"),
        KnownPhrase(keys: ["beit", "bet", "bayt"], franco: "Beit", pronunciation: "bayt", arabicScript: "بيت", meaning: "House / home", category: .peoplePlaces, gender: .neutral, notes: "Rhymes with 'late'"),
        KnownPhrase(keys: ["kalb"], franco: "Kalb", pronunciation: "kalb", arabicScript: "كلب", meaning: "Dog", category: .peoplePlaces, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["okht", "okhty", "okhti"], franco: "Okht", pronunciation: "okht", arabicScript: "أخت", meaning: "Sister", category: .peoplePlaces, gender: .feminine, notes: "Okhti (OKH-tee) = my sister"),
        KnownPhrase(keys: ["mama", "ommi", "omi"], franco: "Mama", pronunciation: "MAH-mah", arabicScript: "ماما", meaning: "Mom", category: .peoplePlaces, gender: .feminine, notes: ""),
        KnownPhrase(keys: ["baba", "aboya"], franco: "Baba", pronunciation: "BAH-bah", arabicScript: "بابا", meaning: "Dad", category: .peoplePlaces, gender: .masculine, notes: ""),
        KnownPhrase(keys: ["yeb2a", "yeba"], franco: "Yeb2a", pronunciation: "YEB-'ah", arabicScript: "يبقى", meaning: "Then / so / it becomes", category: .grammar, gender: .neutral, notes: "Very common Egyptian connector"),
        KnownPhrase(keys: ["3adi", "adi", "3ady"], franco: "3adi", pronunciation: "AA-dee", arabicScript: "عادي", meaning: "Normal / no big deal / it's fine", category: .greetings, gender: .neutral, notes: "Super common casual reply"),
        KnownPhrase(keys: ["tab", "tayeb", "tayyeb"], franco: "Tayeb", pronunciation: "TYE-yeb", arabicScript: "طيب", meaning: "Okay / alright / kind-hearted", category: .greetings, gender: .neutral, notes: "Often shortened to 'tab' (tahb)"),
        KnownPhrase(keys: ["baged", "bgd", "begad"], franco: "Begad?", pronunciation: "beh-GAHD", arabicScript: "بجد؟", meaning: "Really? / Seriously?", category: .greetings, gender: .neutral, notes: "Hard G — super common Egyptian reaction"),
        KnownPhrase(keys: ["ma3a el salama", "ma3 el salama", "masalama"], franco: "Ma3a el salama", pronunciation: "MAH-ah es-sah-LAH-mah", arabicScript: "مع السلامة", meaning: "Goodbye (go in peace)", category: .greetings, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["ashoofek", "ashofek", "ashoofik"], franco: "Ashoofek bokra", pronunciation: "ah-SHOO-fek BOK-rah", arabicScript: "أشوفك بكرة", meaning: "See you tomorrow (to a girl)", category: .greetings, gender: .feminine, notes: "To a guy: Ashoofak bokra (ah-SHOO-fak BOK-rah)")
    ]
}
