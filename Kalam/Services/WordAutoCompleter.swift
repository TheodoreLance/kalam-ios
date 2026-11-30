import Foundation

struct AutoCompleteResult: Identifiable, Hashable {
    var id: String { "\(franco.lowercased())|\(arabicScript)" }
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

enum SpellCheckStatus: Equatable {
    case exactVerified
    case spellCorrected(from: String, to: String)
    case unsureChooseOption
    case customUnverified
}

struct SpellCheckCandidate: Identifiable, Hashable {
    var id: String { result.id }
    let result: AutoCompleteResult
    let matchReason: String
    let score: Double
}

struct SpellCheckOutcome {
    let status: SpellCheckStatus
    let primary: AutoCompleteResult
    let candidates: [SpellCheckCandidate]
}

enum VaultAuditStatus: Equatable {
    case verified
    case needsSpellingFix
    case unsureOptions
    case customUnverified
}

struct VaultAuditItem: Identifiable {
    let id: UUID
    let word: VocabWord
    let status: VaultAuditStatus
    let suggestedFix: AutoCompleteResult?
    let candidates: [SpellCheckCandidate]
    let reason: String
}

/// Offline Egyptian Arabic Dictionary, Spell-Checker & Auto-Completer:
/// Checks typed Franco-Arabic / pronunciation / English meaning against 230+ verified
/// Egyptian Arabic words & phrases. Auto-corrects obvious misspellings, surfaces ranked
/// "Did you mean?" candidates when unsure, and audits your entire Vault.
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
        checkAndSuggest(soundInput: soundInput, meaningInput: meaningInput).primary
    }

    static func autoComplete(soundInput: String, meaningInput: String) -> AutoCompleteResult {
        complete(soundInput: soundInput, meaningInput: meaningInput)
    }

    /// Full dictionary spell-check & ranked candidate matcher.
    static func checkAndSuggest(soundInput: String, meaningInput: String) -> SpellCheckOutcome {
        let rawSound = soundInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let rawMeaning = meaningInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let normSound = normalizeLookupKey(rawSound)
        let normMeaning = rawMeaning.lowercased()

        let lexicon = unifiedLexicon

        // 1. Exact or canonical alias match (e.g. "habibti" -> "7abibti", "gezma" -> "Gazma", "habel" -> "Ahbal")
        if !normSound.isEmpty {
            if let exact = lexicon.first(where: {
                normalizeLookupKey($0.franco) == normSound || $0.keys.contains(normSound)
            }) {
                let res = buildResult(from: exact, userMeaning: rawMeaning)
                let changedSpelling = normalizeLookupKey(exact.franco) != normSound
                let status: SpellCheckStatus = changedSpelling
                    ? .spellCorrected(from: rawSound, to: exact.franco)
                    : .exactVerified
                return SpellCheckOutcome(status: status, primary: res, candidates: [])
            }

            // 2. Phonetic-relaxed exact match (e.g. "shokran" -> "Shukran", "habebty" -> "7abibti", "enaharda" -> "Ennaharda")
            let foldedInput = phoneticFold(normSound)
            let phoneticHits = lexicon.filter { entry in
                phoneticFold(normalizeLookupKey(entry.franco)) == foldedInput
                    || entry.keys.contains { phoneticFold($0) == foldedInput }
            }
            if phoneticHits.count == 1, let single = phoneticHits.first {
                let res = buildResult(from: single, userMeaning: rawMeaning)
                let changedSpelling = normalizeLookupKey(single.franco) != normSound
                let status: SpellCheckStatus = changedSpelling
                    ? .spellCorrected(from: rawSound, to: single.franco)
                    : .exactVerified
                return SpellCheckOutcome(status: status, primary: res, candidates: [])
            } else if phoneticHits.count > 1 {
                let cands = phoneticHits.prefix(5).map {
                    SpellCheckCandidate(
                        result: buildResult(from: $0, userMeaning: rawMeaning),
                        matchReason: "Same Egyptian pronunciation",
                        score: 0.95
                    )
                }
                return SpellCheckOutcome(status: .unsureChooseOption, primary: cands[0].result, candidates: Array(cands))
            }
        }

        // 3. Ranked fuzzy search (Levenshtein on Franco + phonetic fold + meaning similarity)
        let ranked = rankCandidates(normSound: normSound, normMeaning: normMeaning, rawMeaning: rawMeaning, lexicon: lexicon)

        // If user only typed English meaning and we got a clean meaning match(es), show them as selectable options!
        if normSound.isEmpty && !ranked.isEmpty {
            let status: SpellCheckStatus = ranked.count == 1 && ranked[0].score >= 0.85 ? .exactVerified : .unsureChooseOption
            return SpellCheckOutcome(status: status, primary: ranked[0].result, candidates: ranked)
        }

        // If we have strong fuzzy candidates (likely a misspelling or phonetic guess), let the user choose!
        if let top = ranked.first {
            // Very high single-candidate confidence (1 typo away on a longer word, no close runner-up)
            let runnerUpScore = ranked.count > 1 ? ranked[1].score : 0
            if top.score >= 0.86 && (top.score - runnerUpScore) >= 0.12 {
                return SpellCheckOutcome(
                    status: .spellCorrected(from: rawSound, to: top.result.franco),
                    primary: top.result,
                    candidates: Array(ranked.prefix(4))
                )
            }
            if top.score >= 0.56 {
                return SpellCheckOutcome(
                    status: .unsureChooseOption,
                    primary: top.result,
                    candidates: Array(ranked.prefix(5))
                )
            }
        }

        // 4. Fallback: not found in offline Egyptian Arabic dictionary — generate cleanly & warn clearly
        let fallback = buildFallbackResult(rawSound: rawSound, rawMeaning: rawMeaning)
        return SpellCheckOutcome(
            status: .customUnverified,
            primary: fallback,
            candidates: Array(ranked.prefix(4))
        )
    }

    /// Audits a saved Vault word against the verified Egyptian Arabic dictionary.
    static func auditWord(_ word: VocabWord) -> VaultAuditItem {
        let outcome = checkAndSuggest(soundInput: word.franco, meaningInput: word.meaning)
        let currentFrancoNorm = normalizeLookupKey(word.franco)
        let currentArabic = word.arabicScript.trimmingCharacters(in: .whitespacesAndNewlines)

        switch outcome.status {
        case .exactVerified:
            let dictFrancoNorm = normalizeLookupKey(outcome.primary.franco)
            let dictArabic = outcome.primary.arabicScript.trimmingCharacters(in: .whitespacesAndNewlines)
            if currentFrancoNorm != dictFrancoNorm || (!dictArabic.isEmpty && currentArabic != dictArabic) {
                return VaultAuditItem(
                    id: word.id,
                    word: word,
                    status: .needsSpellingFix,
                    suggestedFix: outcome.primary,
                    candidates: outcome.candidates,
                    reason: "Standard Egyptian spelling: \(outcome.primary.franco) (\(outcome.primary.arabicScript))"
                )
            }
            return VaultAuditItem(
                id: word.id,
                word: word,
                status: .verified,
                suggestedFix: nil,
                candidates: [],
                reason: "Verified in Egyptian Arabic dictionary"
            )

        case .spellCorrected(let from, let to):
            return VaultAuditItem(
                id: word.id,
                word: word,
                status: .needsSpellingFix,
                suggestedFix: outcome.primary,
                candidates: outcome.candidates,
                reason: "Possible misspelling: \"\(from)\" → \"\(to)\" (\(outcome.primary.arabicScript))"
            )

        case .unsureChooseOption:
            return VaultAuditItem(
                id: word.id,
                word: word,
                status: .unsureOptions,
                suggestedFix: outcome.candidates.first?.result,
                candidates: outcome.candidates,
                reason: "Not an exact match — tap to pick the right Egyptian Arabic word"
            )

        case .customUnverified:
            return VaultAuditItem(
                id: word.id,
                word: word,
                status: .customUnverified,
                suggestedFix: nil,
                candidates: outcome.candidates,
                reason: "Custom phrase (not in offline dictionary — double-check with a native speaker)"
            )
        }
    }

    /// Generates an Arabic script fallback for TTS when a custom word has no Arabic script entered.
    static func arabicScriptForTTS(from franco: String) -> String {
        let outcome = checkAndSuggest(soundInput: franco, meaningInput: "")
        if outcome.primary.isLexiconMatch && !outcome.primary.arabicScript.isEmpty {
            return outcome.primary.arabicScript
        }
        return generateArabicScript(from: franco)
    }

    // MARK: - Live Online Egyptian Arabic Dictionary Lookup (MyMemory `arz` + Wiktionary)

    private struct MyMemoryResponse: Decodable {
        struct ResponseData: Decodable {
            let translatedText: String?
            let match: Double?
        }
        struct MatchItem: Decodable {
            let segment: String?
            let translation: String?
            let quality: String?
            let match: Double?
        }
        let responseData: ResponseData?
        let matches: [MatchItem]?
    }

    private struct WiktionarySearchResponse: Decodable {
        struct QueryObj: Decodable {
            struct SearchHit: Decodable {
                let title: String
                let snippet: String
            }
            let search: [SearchHit]?
        }
        let query: QueryObj?
    }

    /// Queries free online Egyptian Arabic sources (MyMemory `en|arz` + Wiktionary Egyptian Arabic)
    /// and returns selectable candidates with Arabic script, Franco-Arabic, and English phonetics.
    static func lookupOnline(soundInput: String, meaningInput: String) async -> [SpellCheckCandidate] {
        let rawSound = soundInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let rawMeaning = meaningInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !rawSound.isEmpty || !rawMeaning.isEmpty else { return [] }

        var results: [SpellCheckCandidate] = []
        var seenArabic = Set<String>()

        // 1. If English meaning is provided, query MyMemory English -> Egyptian Arabic (arz)
        if !rawMeaning.isEmpty,
           let encoded = rawMeaning.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
           let url = URL(string: "https://api.mymemory.translated.net/get?q=\(encoded)&langpair=en|arz") {
            if let (data, _) = try? await URLSession.shared.data(from: url),
               let decoded = try? JSONDecoder().decode(MyMemoryResponse.self, from: data) {
                var pairs: [(arabic: String, meaning: String, score: Double)] = []
                if let primary = decoded.responseData?.translatedText?.trimmingCharacters(in: .whitespacesAndNewlines),
                   containsArabicLetters(primary) {
                    pairs.append((primary, rawMeaning, max(0.75, decoded.responseData?.match ?? 0.8)))
                }
                for m in (decoded.matches ?? []) {
                    if let tr = m.translation?.trimmingCharacters(in: .whitespacesAndNewlines),
                       containsArabicLetters(tr) {
                        pairs.append((tr, m.segment ?? rawMeaning, m.match ?? 0.7))
                    }
                }

                for p in pairs {
                    let cleanAr = p.arabic.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !cleanAr.isEmpty, seenArabic.insert(cleanAr).inserted else { continue }
                    let franco = arabicToEgyptianFranco(cleanAr)
                    let pron = generatePronunciation(from: franco)
                    let cat = inferCategory(sound: franco, meaning: p.meaning)
                    let gender = inferGender(sound: franco, meaning: p.meaning)
                    let pair = resolveCounterpart(franco: franco, gender: gender)
                    let res = AutoCompleteResult(
                        franco: franco,
                        pronunciation: pron,
                        arabicScript: cleanAr,
                        meaning: rawMeaning,
                        category: cat.rawValue,
                        gender: gender,
                        counterpartFranco: pair.franco,
                        counterpartPronunciation: pair.pronunciation,
                        counterpartArabicScript: pair.arabicScript,
                        notes: "Verified via online Egyptian Arabic (arz) dictionary",
                        matchedKnownPhrase: true
                    )
                    results.append(SpellCheckCandidate(result: res, matchReason: "🌐 Online Egyptian Arabic", score: p.score))
                    if results.count >= 4 { break }
                }
            }
        }

        // 2. Query Wiktionary for Egyptian Arabic entries matching the typed sound or meaning
        let wikiQueryText = !rawSound.isEmpty ? rawSound : rawMeaning
        if let encoded = "\"Egyptian Arabic\" \(wikiQueryText)".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
           let url = URL(string: "https://en.wiktionary.org/w/api.php?action=query&list=search&srsearch=\(encoded)&srlimit=4&format=json") {
            if let (data, _) = try? await URLSession.shared.data(from: url),
               let decoded = try? JSONDecoder().decode(WiktionarySearchResponse.self, from: data) {
                for hit in (decoded.query?.search ?? []) {
                    let title = hit.title.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard containsArabicLetters(title), seenArabic.insert(title).inserted else { continue }
                    let franco = arabicToEgyptianFranco(title)
                    let pron = generatePronunciation(from: franco)
                    let cleanSnippet = hit.snippet
                        .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    let finalMeaning = rawMeaning.isEmpty ? String(cleanSnippet.prefix(60)) : rawMeaning
                    let cat = inferCategory(sound: franco, meaning: finalMeaning)
                    let gender = inferGender(sound: franco, meaning: finalMeaning)
                    let pair = resolveCounterpart(franco: franco, gender: gender)
                    let res = AutoCompleteResult(
                        franco: franco,
                        pronunciation: pron,
                        arabicScript: title,
                        meaning: finalMeaning,
                        category: cat.rawValue,
                        gender: gender,
                        counterpartFranco: pair.franco,
                        counterpartPronunciation: pair.pronunciation,
                        counterpartArabicScript: pair.arabicScript,
                        notes: "Matched Wiktionary Egyptian Arabic entry",
                        matchedKnownPhrase: true
                    )
                    results.append(SpellCheckCandidate(result: res, matchReason: "🌐 Wiktionary (Egyptian Arabic)", score: 0.72))
                    if results.count >= 5 { break }
                }
            }
        }

        return results
    }

    private static func containsArabicLetters(_ text: String) -> Bool {
        text.unicodeScalars.contains { scalar in
            (0x0600...0x06FF).contains(scalar.value)
        }
    }

    /// Converts Egyptian Arabic script back into readable Franco-Arabic for online dictionary results.
    static func arabicToEgyptianFranco(_ arabic: String) -> String {
        let words = arabic.split(separator: " ")
        let mapped = words.map { rawWord -> String in
            let w = String(rawWord)
            if w == "ال" { return "el" }
            if w == "و" { return "w" }
            if w == "في" { return "fi" }
            if w == "من" { return "men" }
            if w == "على" { return "3ala" }
            if w == "إيه" || w == "ايه" { return "eh" }
            if w == "مش" { return "mish" }
            if w == "أنا" || w == "انا" { return "ana" }
            if w == "إنت" || w == "انت" { return "enta" }
            if w == "إنتي" || w == "انتي" { return "enty" }
            if w == "أوي" || w == "اوي" { return "awi" }

            var out = ""
            var chars = Array(w)
            // Handle definite article الـ prefix
            if chars.count > 2 && chars[0] == "ا" && chars[1] == "ل" {
                out += "el "
                chars.removeFirst(2)
            }

            for (idx, c) in chars.enumerated() {
                let isFirst = (idx == 0)
                let isLast = (idx == chars.count - 1)
                switch c {
                case "ا", "أ", "آ": out += isFirst ? "a" : "a"
                case "إ": out += "e"
                case "ب": out += "b"
                case "ت": out += "t"
                case "ث": out += "s" // Egyptian pronunciation
                case "ج": out += "g" // Egyptian hard G!
                case "ح": out += "7"
                case "خ": out += "kh"
                case "د": out += "d"
                case "ذ": out += "z" // Egyptian pronunciation
                case "ر": out += "r"
                case "ز": out += "z"
                case "س": out += "s"
                case "ش": out += "sh"
                case "ص": out += "s"
                case "ض": out += "d"
                case "ط": out += "t"
                case "ظ": out += "z"
                case "ع": out += "3"
                case "غ": out += "gh"
                case "ف": out += "f"
                case "ق": out += "2" // Egyptian glottal stop!
                case "ك": out += "k"
                case "ل": out += "l"
                case "م": out += "m"
                case "ن": out += "n"
                case "ه": out += isLast ? "a" : "h"
                case "ة": out += "a"
                case "و": out += isFirst ? "w" : "oo"
                case "ي", "ى": out += isFirst ? "y" : (isLast ? "i" : "ee")
                case "ء", "ئ", "ؤ": out += "2"
                default: break
                }
            }
            return out
        }
        let joined = mapped.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        return formatFranco(joined)
    }

    // MARK: - Unified Lexicon (Curated Dictionary + SeedData)
    private static var unifiedLexicon: [KnownPhrase] {
        var combined = dictionary
        let existingKeys = Set(combined.map { normalizeLookupKey($0.franco) })

        for entry in SeedData.allEntries {
            let norm = normalizeLookupKey(entry.franco)
            guard !existingKeys.contains(norm) else { continue }
            let gender = SeedData.starterGenderMap[norm] ?? .neutral
            var aliases: [String] = [norm]
            // Add common alternate spellings for starter entries so spell-checker catches them
            if norm == "gazma" { aliases.append(contentsOf: ["gezma", "gazmah"]) }
            if norm == "ahbal" { aliases.append(contentsOf: ["habel", "habl", "ahbl"]) }
            if norm == "ennaharda" { aliases.append(contentsOf: ["enaharda", "el naharda", "naharda"]) }
            if norm == "sokkar" { aliases.append(contentsOf: ["sokar", "sukkar", "sukar"]) }
            if norm == "2erfa" { aliases.append(contentsOf: ["erfa", "qerfa", "irfa"]) }
            if norm == "2otta" { aliases.append(contentsOf: ["otta", "qotta", "ota"]) }
            if norm == "3amel eh" { aliases.append(contentsOf: ["3amil eh", "amel eh", "amil eh"]) }
            if norm == "tewsali bel salama" { aliases.append(contentsOf: ["tewsaly bel salama", "towsali bel salama"]) }
            if norm == "sa7beti" { aliases.append(contentsOf: ["sa7bety", "sahbeti", "sahbety"]) }
            if norm == "el bent dee magnoona" { aliases.append(contentsOf: ["el bint dee magnoona"]) }

            combined.append(
                KnownPhrase(
                    keys: aliases,
                    franco: entry.franco,
                    pronunciation: entry.pronunciation,
                    arabicScript: entry.arabicScript,
                    meaning: entry.meaning,
                    category: entry.category,
                    gender: gender,
                    notes: entry.notes
                )
            )
        }
        return combined
    }

    private static func buildResult(from phrase: KnownPhrase, userMeaning: String) -> AutoCompleteResult {
        let pair = resolveCounterpart(franco: phrase.franco, gender: phrase.gender)
        return AutoCompleteResult(
            franco: phrase.franco,
            pronunciation: phrase.pronunciation,
            arabicScript: phrase.arabicScript,
            meaning: userMeaning.isEmpty ? phrase.meaning : userMeaning,
            category: phrase.category.rawValue,
            gender: phrase.gender,
            counterpartFranco: pair.franco,
            counterpartPronunciation: pair.pronunciation,
            counterpartArabicScript: pair.arabicScript,
            notes: phrase.notes,
            matchedKnownPhrase: true
        )
    }

    private static func buildFallbackResult(rawSound: String, rawMeaning: String) -> AutoCompleteResult {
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

    // MARK: - Fuzzy Scoring & Levenshtein Distance
    private static func rankCandidates(
        normSound: String,
        normMeaning: String,
        rawMeaning: String,
        lexicon: [KnownPhrase]
    ) -> [SpellCheckCandidate] {
        let foldedSound = phoneticFold(normSound)
        let meaningTokens = Set(
            normMeaning
                .components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { $0.count >= 2 && !stopWords.contains($0) }
        )

        var scored: [SpellCheckCandidate] = []

        for entry in lexicon {
            var bestScore: Double = 0
            var reason = ""

            if !normSound.isEmpty {
                let allSoundKeys = [normalizeLookupKey(entry.franco)] + entry.keys
                for k in allSoundKeys {
                    let rawSim = stringSimilarity(normSound, k)
                    let foldSim = stringSimilarity(foldedSound, phoneticFold(k))
                    let sim = max(rawSim, foldSim * 0.96)
                    if sim > bestScore {
                        bestScore = sim
                        reason = sim >= 0.8 ? "Close spelling match" : "Sounds similar"
                    }
                }
            }

            if !normMeaning.isEmpty {
                let entryMeaningLower = entry.meaning.lowercased()
                if entryMeaningLower == normMeaning {
                    let mScore = normSound.isEmpty ? 0.95 : max(bestScore, 0.78)
                    if mScore > bestScore {
                        bestScore = mScore
                        reason = "Exact meaning match"
                    } else if bestScore >= 0.5 {
                        bestScore = min(0.98, bestScore + 0.14)
                        reason = "Spelling & meaning match"
                    }
                } else if entryMeaningLower.contains(normMeaning) || normMeaning.contains(entryMeaningLower) {
                    let mScore = normSound.isEmpty ? 0.80 : 0.64
                    if mScore > bestScore {
                        bestScore = mScore
                        reason = "Meaning match"
                    } else if bestScore >= 0.5 {
                        bestScore = min(0.96, bestScore + 0.10)
                    }
                } else if !meaningTokens.isEmpty {
                    let entryTokens = Set(
                        entryMeaningLower
                            .components(separatedBy: CharacterSet.alphanumerics.inverted)
                            .filter { $0.count >= 2 && !stopWords.contains($0) }
                    )
                    let overlap = meaningTokens.intersection(entryTokens).count
                    if overlap > 0 {
                        let ratio = Double(overlap) / Double(max(meaningTokens.count, entryTokens.count))
                        let mScore = 0.45 + ratio * 0.40
                        if mScore > bestScore {
                            bestScore = mScore
                            reason = "Similar meaning"
                        } else if bestScore >= 0.5 {
                            bestScore = min(0.95, bestScore + ratio * 0.12)
                        }
                    }
                }
            }

            if bestScore >= 0.54 {
                scored.append(
                    SpellCheckCandidate(
                        result: buildResult(from: entry, userMeaning: rawMeaning.isEmpty ? "" : ""),
                        matchReason: reason,
                        score: bestScore
                    )
                )
            }
        }

        // Deduplicate & sort descending
        var seen = Set<String>()
        return scored
            .sorted { $0.score > $1.score }
            .filter { seen.insert($0.id).inserted }
            .prefix(5)
            .map { $0 }
    }

    private static let stopWords: Set<String> = ["to", "a", "an", "the", "of", "in", "on", "for", "is", "are", "my", "you", "your", "guy", "girl", "male", "female"]

    private static func stringSimilarity(_ a: String, _ b: String) -> Double {
        let lhs = Array(a)
        let rhs = Array(b)
        let maxLen = max(lhs.count, rhs.count)
        guard maxLen > 0 else { return 0 }
        let dist = levenshtein(lhs, rhs)
        return max(0, 1.0 - Double(dist) / Double(maxLen))
    }

    private static func levenshtein(_ a: [Character], _ b: [Character]) -> Int {
        let m = a.count
        let n = b.count
        if m == 0 { return n }
        if n == 0 { return m }

        var prev = Array(0...n)
        var curr = Array(repeating: 0, count: n + 1)

        for i in 1...m {
            curr[0] = i
            for j in 1...n {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                curr[j] = min(prev[j] + 1, curr[j - 1] + 1, prev[j - 1] + cost)
            }
            swap(&prev, &curr)
        }
        return prev[n]
    }

    // MARK: - Lookup Normalization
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

    /// Phonetic folding so common Franco spelling variations match the right Egyptian Arabic entry.
    private static func phoneticFold(_ s: String) -> String {
        var out = s
            .replacingOccurrences(of: "7", with: "h")
            .replacingOccurrences(of: "3", with: "a")
            .replacingOccurrences(of: "2", with: "a")
            .replacingOccurrences(of: "5", with: "kh")
            .replacingOccurrences(of: "8", with: "gh")
            .replacingOccurrences(of: "6", with: "t")
            .replacingOccurrences(of: "9", with: "s")
            .replacingOccurrences(of: "q", with: "a")
            .replacingOccurrences(of: "ee", with: "i")
            .replacingOccurrences(of: "ei", with: "i")
            .replacingOccurrences(of: "ey", with: "i")
            .replacingOccurrences(of: "oo", with: "u")
            .replacingOccurrences(of: "ou", with: "u")
            .replacingOccurrences(of: "o", with: "u")
            .replacingOccurrences(of: "e", with: "i")
            .replacingOccurrences(of: "y", with: "i")
            .replacingOccurrences(of: " ", with: "")

        // Collapse consecutive repeated letters (e.g. "sokkar" == "sokar", "ennaharda" == "enaharda")
        var collapsed = ""
        var last: Character? = nil
        for c in out {
            if c != last {
                collapsed.append(c)
                last = c
            }
        }
        out = collapsed
        return out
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

    private static func polishSyllableForEnglishReader(_ syl: String, isLast: Bool) -> String {
        var s = syl
        if s.hasSuffix("a") && !s.hasSuffix("aa") && !s.hasSuffix("ah") && s.count >= 2 {
            s += "h"
        }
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
        "wa7ashteni": ("Wa7ashtini", "wah-hash-TEE-nee", "وحشتيني"),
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
        "mish fahma": ("Mish fahem", "mish FAH-hem", "مش فاهم"),
        "3ayez": ("3ayza", "AY-zah", "عايزة"),
        "3ayza": ("3ayez", "AA-yez", "عايز"),
        "estanna": ("Estanni", "es-TAHN-nee", "استني"),
        "estanni": ("Estanna", "es-TAHN-nah", "استنى"),
        "ga3an": ("Ga3ana", "gah-AA-nah", "جعانة"),
        "ga3ana": ("Ga3an", "gah-AAN", "جعان"),
        "3atshan": ("3atshana", "at-SHAH-nah", "عطشانة"),
        "3atshana": ("3atshan", "at-SHAHN", "عطشان"),
        "ashoofek bokra": ("Ashoofak bokra", "ah-SHOO-fak BOK-rah", "أشوفك بكرة"),
        "mabsout": ("Mabsouta", "mab-SOO-tah", "مبسوطة"),
        "mabsouta": ("Mabsout", "mab-SOOT", "مبسوط"),
        "za3lan": ("Za3lana", "zah-LAH-nah", "زعلانة"),
        "za3lana": ("Za3lan", "zah-LAHN", "زعلان"),
        "mashghool": ("Mashghoola", "mash-GHOO-lah", "مشغولة"),
        "mashghoola": ("Mashghool", "mash-GHOOL", "مشغول"),
        "fadi": ("Fadya", "FAHD-yah", "فاضية"),
        "fadya": ("Fadi", "FAH-dee", "فاضي"),
        "gahez": ("Gahza", "GAH-zah", "جاهزة"),
        "gahza": ("Gahez", "GAH-hez", "جاهز"),
        "na3san": ("Na3sana", "nah-SAH-nah", "نعسانة"),
        "na3sana": ("Na3san", "nah-SAHN", "نعسان"),
        "khasran": ("Khasrana", "khahs-RAH-nah", "خسرانة")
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

        let lower = franco.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !lower.isEmpty else { return ("", "", "") }

        var alt = lower
        if gender == .feminine {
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

    // MARK: - Curated Verified Egyptian Arabic Dictionary (140+ phrases + 100+ SeedData = 240+ entries)
    static let dictionary: [KnownPhrase] = [
        // Romance & Affection
        KnownPhrase(keys: ["habibi", "7abibi", "7abeebi", "habeebi"], franco: "7abibi", pronunciation: "hah-BEE-bee", arabicScript: "حبيبي", meaning: "My love / darling (to a guy)", category: .romance, gender: .masculine, notes: "Also used affectionately among friends"),
        KnownPhrase(keys: ["habibti", "7abibti", "7abeebti", "7abibty", "habibty", "habebti"], franco: "7abibti", pronunciation: "hah-BEEB-tee", arabicScript: "حبيبتي", meaning: "My love / darling (to a girl)", category: .romance, gender: .feminine, notes: "Most common pet name for your girlfriend"),
        KnownPhrase(keys: ["bahebak", "ba7ebak", "bahibak"], franco: "Ba7ebak", pronunciation: "bah-HEB-bak", arabicScript: "بحبك", meaning: "I love you (to a guy)", category: .romance, gender: .masculine, notes: "Feminine form is Ba7ebik (bah-HEB-bik)"),
        KnownPhrase(keys: ["bahebik", "ba7ebik", "ba7ebek", "bahibik"], franco: "Ba7ebik", pronunciation: "bah-HEB-bik", arabicScript: "بحبك", meaning: "I love you (to a girl)", category: .romance, gender: .feminine, notes: "Masculine form is Ba7ebak (bah-HEB-bak)"),
        KnownPhrase(keys: ["wahashtini", "wa7ashtini", "wa7ashteny", "wahashteny", "we7eshtini"], franco: "Wa7ashtini", pronunciation: "wah-hash-TEE-nee", arabicScript: "وحشتيني", meaning: "I miss you (to a girl)", category: .romance, gender: .feminine, notes: "To a guy: Wa7ashteni (wah-hash-TEH-nee)"),
        KnownPhrase(keys: ["wahashteni", "wa7ashteni", "wa7ashtni"], franco: "Wa7ashteni", pronunciation: "wah-hash-TEH-nee", arabicScript: "وحشتني", meaning: "I miss you (to a guy)", category: .romance, gender: .masculine, notes: "To a girl: Wa7ashtini"),
        KnownPhrase(keys: ["ya albi", "ya 2albi", "albi", "2albi", "qalbi"], franco: "Ya 2albi", pronunciation: "yah AL-bee", arabicScript: "يا قلبي", meaning: "My heart", category: .romance, gender: .neutral, notes: "Sweet affectionate pet name"),
        KnownPhrase(keys: ["ya rohi", "ya ro7i", "ro7i", "rohi", "rou7i"], franco: "Ya ro7i", pronunciation: "yah ROH-hee", arabicScript: "يا روحي", meaning: "My soul", category: .romance, gender: .neutral, notes: "Deep romantic term of endearment"),
        KnownPhrase(keys: ["ya 7ayati", "ya hayati", "7ayati", "hayati"], franco: "Ya 7ayati", pronunciation: "yah hah-YAH-tee", arabicScript: "يا حياتي", meaning: "My life", category: .romance, gender: .neutral, notes: "Very romantic Egyptian term of endearment"),
        KnownPhrase(keys: ["ya 3omri", "ya omri", "3omri", "omri"], franco: "Ya 3omri", pronunciation: "yah OM-ree", arabicScript: "يا عمري", meaning: "My whole life / sweetheart", category: .romance, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["amar", "2amar", "qamar"], franco: "2amar", pronunciation: "AH-mar", arabicScript: "قمر", meaning: "Moon / gorgeous", category: .romance, gender: .neutral, notes: "Huge Egyptian compliment (like calling someone radiant)"),
        KnownPhrase(keys: ["asal", "3asal", "3assal"], franco: "3asal", pronunciation: "AH-sal", arabicScript: "عسل", meaning: "Honey / super sweet", category: .romance, gender: .neutral, notes: "Used as a compliment ('Enty 3asal' = you're so sweet)"),
        KnownPhrase(keys: ["helw", "7elw", "hilw"], franco: "7elw", pronunciation: "helw", arabicScript: "حلو", meaning: "Nice / sweet / handsome", category: .romance, gender: .masculine, notes: "'hel-oo' said fast; feminine: 7elwa (HEL-wah)"),
        KnownPhrase(keys: ["helwa", "7elwa", "hilwa"], franco: "7elwa", pronunciation: "HEL-wah", arabicScript: "حلوة", meaning: "Pretty / sweet / nice (f)", category: .romance, gender: .feminine, notes: "Masculine: 7elw (حلو)"),
        KnownPhrase(keys: ["shater", "shatr", "shatir"], franco: "Shater", pronunciation: "SHAH-ter", arabicScript: "شاطر", meaning: "Smart / clever / well done (guy)", category: .romance, gender: .masculine, notes: "Feminine: Shatra (SHAHT-rah)"),
        KnownPhrase(keys: ["shatra", "shatrah"], franco: "Shatra", pronunciation: "SHAHT-rah", arabicScript: "شاطرة", meaning: "Smart / clever / well done (girl)", category: .romance, gender: .feminine, notes: "Masculine: Shater (SHAH-ter)"),
        KnownPhrase(keys: ["7odn", "hodn", "7odnak"], franco: "7odn", pronunciation: "hodn", arabicScript: "حضن", meaning: "Hug", category: .romance, gender: .neutral, notes: "Momken 7odn? = Can I have a hug?"),
        KnownPhrase(keys: ["gawaz", "etgawez", "batgawez"], franco: "Gawaz", pronunciation: "gah-WAHZ", arabicScript: "جواز", meaning: "Marriage", category: .romance, gender: .neutral, notes: "Hard G"),

        // Greetings & Everyday Chat
        KnownPhrase(keys: ["ezayak", "ezzayak", "izayak", "izzayak"], franco: "Ezayak", pronunciation: "ez-ZAY-yak", arabicScript: "إزيك", meaning: "How are you? (to a guy)", category: .greetings, gender: .masculine, notes: "To a girl: Ezayek (ez-ZAY-yek)"),
        KnownPhrase(keys: ["ezayek", "ezzayek", "izayek", "ezayik", "izzayik"], franco: "Ezayek", pronunciation: "ez-ZAY-yek", arabicScript: "إزيك", meaning: "How are you? (to a girl)", category: .greetings, gender: .feminine, notes: "To a guy: Ezayak (ez-ZAY-yak)"),
        KnownPhrase(keys: ["kwayes", "kowayes", "kwayis", "kwayess"], franco: "Kwayes", pronunciation: "kwah-YES", arabicScript: "كويس", meaning: "Good / fine (masculine)", category: .greetings, gender: .masculine, notes: "Feminine: Kwayesa (kwah-YEH-sah)"),
        KnownPhrase(keys: ["kwayesa", "kowayesa", "kwayisa", "kwayessa"], franco: "Kwayesa", pronunciation: "kwah-YEH-sah", arabicScript: "كويسة", meaning: "Good / fine (feminine)", category: .greetings, gender: .feminine, notes: "Masculine: Kwayes (kwah-YES)"),
        KnownPhrase(keys: ["tamam", "tamaam"], franco: "Tamam", pronunciation: "tah-MAHM", arabicScript: "تمام", meaning: "All good / perfect", category: .greetings, gender: .neutral, notes: "Very common response to '3amel eh?'"),
        KnownPhrase(keys: ["maalesh", "ma3lesh", "malesh", "ma3lish"], franco: "Ma3lesh", pronunciation: "mah-LESH", arabicScript: "معلش", meaning: "It's okay / never mind / sorry", category: .greetings, gender: .neutral, notes: "Classic all-purpose Egyptian comfort word"),
        KnownPhrase(keys: ["inshallah", "inshaallah", "enshallah", "insha2allah"], franco: "Inshallah", pronunciation: "in-SHAH-al-LAH", arabicScript: "إن شاء الله", meaning: "God willing / hopefully", category: .greetings, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["mashallah", "mashaallah", "masha2allah"], franco: "Mashallah", pronunciation: "mah-SHAH-al-LAH", arabicScript: "ما شاء الله", meaning: "God has willed it (admiration)", category: .greetings, gender: .neutral, notes: "Used to admire something without giving evil eye"),
        KnownPhrase(keys: ["tesbah ala kheir", "tesba7 3ala kheir", "tisbah ala kheir"], franco: "Tesba7 3ala kheir", pronunciation: "TES-bah AH-lah khayr", arabicScript: "تصبح على خير", meaning: "Good night (to a guy)", category: .greetings, gender: .masculine, notes: "To a girl: Tesba7i 3ala kheir"),
        KnownPhrase(keys: ["tesbahi ala kheir", "tesba7i 3ala kheir", "tesba7y 3ala kheir"], franco: "Tesba7i 3ala kheir", pronunciation: "tes-BAH-hee AH-lah khayr", arabicScript: "تصبحي على خير", meaning: "Good night (to a girl)", category: .greetings, gender: .feminine, notes: "Reply: W enta min ahlo (wen-tah min AH-loh)"),
        KnownPhrase(keys: ["masa el kheir", "masa2 el kheir", "mesa el kheir"], franco: "Masa2 el kheir", pronunciation: "mah-SAH' el-khayr", arabicScript: "مساء الخير", meaning: "Good evening", category: .greetings, gender: .neutral, notes: "Reply: Masa2 el noor (mah-SAH' en-NOOR)"),
        KnownPhrase(keys: ["saba7 el noor", "sabah el noor", "saba7 el nor"], franco: "Saba7 el noor", pronunciation: "sah-BAH en-NOOR", arabicScript: "صباح النور", meaning: "Good morning (reply)", category: .greetings, gender: .neutral, notes: "Classic reply to Saba7 el kheir"),
        KnownPhrase(keys: ["afwan", "3afwan"], franco: "3afwan", pronunciation: "AF-wahn", arabicScript: "عفواً", meaning: "You're welcome", category: .greetings, gender: .neutral, notes: "Response to Shukran"),
        KnownPhrase(keys: ["el 3afw", "el afw"], franco: "El 3afw", pronunciation: "el-AFW", arabicScript: "العفو", meaning: "You're welcome / don't mention it", category: .greetings, gender: .neutral, notes: "Warm Egyptian reply to Shukran"),
        KnownPhrase(keys: ["law samaht", "law sama7t"], franco: "Law sama7t", pronunciation: "low sah-MAHT", arabicScript: "لو سمحت", meaning: "Excuse me / please (to a guy)", category: .greetings, gender: .masculine, notes: "'low' rhymes with 'cow'; to a girl: Law sama7ti"),
        KnownPhrase(keys: ["law samahti", "law sama7ti", "law sama7ty"], franco: "Law sama7ti", pronunciation: "low sah-MAH-tee", arabicScript: "لو سمحتي", meaning: "Excuse me / please (to a girl)", category: .greetings, gender: .feminine, notes: "'low' rhymes with 'cow'; to a guy: Law sama7t"),
        KnownPhrase(keys: ["ahlan", "ahlan wa sahlan", "ahlan w sahlan"], franco: "Ahlan", pronunciation: "AH-lahn", arabicScript: "أهلاً", meaning: "Welcome / hello", category: .greetings, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["salam", "salamo 3aleikom", "salamu alaykum"], franco: "Salamo 3aleikom", pronunciation: "sah-LAH-moo ah-LAY-kom", arabicScript: "سلام عليكم", meaning: "Peace be upon you / hello", category: .greetings, gender: .neutral, notes: "Reply: Wa 3aleikom el salam"),
        KnownPhrase(keys: ["ma3a el salama", "ma3 el salama", "masalama", "ma3 salama"], franco: "Ma3a el salama", pronunciation: "MAH-ah es-sah-LAH-mah", arabicScript: "مع السلامة", meaning: "Goodbye (go in peace)", category: .greetings, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["ashoofek", "ashofek", "ashoofik", "ashoofek bokra"], franco: "Ashoofek bokra", pronunciation: "ah-SHOO-fek BOK-rah", arabicScript: "أشوفك بكرة", meaning: "See you tomorrow (to a girl)", category: .greetings, gender: .feminine, notes: "To a guy: Ashoofak bokra (ah-SHOO-fak BOK-rah)"),
        KnownPhrase(keys: ["3adi", "adi", "3ady", "ady"], franco: "3adi", pronunciation: "AA-dee", arabicScript: "عادي", meaning: "Normal / no big deal / it's fine", category: .greetings, gender: .neutral, notes: "Super common casual reply"),
        KnownPhrase(keys: ["tab", "tayeb", "tayyeb", "tayib"], franco: "Tayeb", pronunciation: "TYE-yeb", arabicScript: "طيب", meaning: "Okay / alright / kind-hearted", category: .greetings, gender: .neutral, notes: "Often shortened to 'tab' (tahb)"),
        KnownPhrase(keys: ["baged", "bgd", "begad", "bigad"], franco: "Begad?", pronunciation: "beh-GAHD", arabicScript: "بجد؟", meaning: "Really? / Seriously?", category: .greetings, gender: .neutral, notes: "Hard G — super common Egyptian reaction"),
        KnownPhrase(keys: ["wallahi", "wallahe", "wallah"], franco: "Wallahi", pronunciation: "wahl-LAH-hee", arabicScript: "والله", meaning: "I swear / really!", category: .greetings, gender: .neutral, notes: "Used constantly for emphasis"),
        KnownPhrase(keys: ["mabrook", "mabrouk", "mabruk"], franco: "Mabrook", pronunciation: "mahb-ROOK", arabicScript: "مبروك", meaning: "Congratulations!", category: .greetings, gender: .neutral, notes: "Reply: Allah yebarek feek (m) / feeki (f)"),
        KnownPhrase(keys: ["kol sana w enty tayeba", "kol sana w enta tayeb"], franco: "Kol sana w enty tayeba", pronunciation: "kohl SAH-nah wen-tee tye-YEH-bah", arabicScript: "كل سنة وإنتي طيبة", meaning: "Happy birthday / Happy holidays (to a girl)", category: .greetings, gender: .feminine, notes: "To a guy: Kol sana w enta tayeb"),
        KnownPhrase(keys: ["alf salama", "alf salama 3aleiki"], franco: "Alf salama", pronunciation: "alf sah-LAH-mah", arabicScript: "ألف سلامة", meaning: "Get well soon / feel better", category: .greetings, gender: .neutral, notes: "Said when someone is sick or hurt"),
        KnownPhrase(keys: ["la", "la2", "laa"], franco: "La2", pronunciation: "lah'", arabicScript: "لأ", meaning: "No", category: .greetings, gender: .neutral, notes: "Ends with a crisp glottal stop"),
        KnownPhrase(keys: ["ah", "aah"], franco: "Ah", pronunciation: "ah", arabicScript: "آه", meaning: "Yes / yeah (casual)", category: .greetings, gender: .neutral, notes: "Shorter casual version of Aywa"),
        KnownPhrase(keys: ["tab3an", "taban"], franco: "Tab3an", pronunciation: "TAHB-ahn", arabicScript: "طبعاً", meaning: "Of course", category: .greetings, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["ya salam", "yasalam"], franco: "Ya salam!", pronunciation: "yah sah-LAHM", arabicScript: "يا سلام", meaning: "Oh wow! / How wonderful!", category: .greetings, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["ya rab", "yarab"], franco: "Ya rab", pronunciation: "yah rahb", arabicScript: "يا رب", meaning: "Oh God / I hope so", category: .greetings, gender: .neutral, notes: ""),

        // Feelings & States
        KnownPhrase(keys: ["mabsout", "mabsut", "mabsoot"], franco: "Mabsout", pronunciation: "mahb-SOOT", arabicScript: "مبسوط", meaning: "Happy (male)", category: .greetings, gender: .masculine, notes: "Feminine: Mabsouta (mahb-SOO-tah)"),
        KnownPhrase(keys: ["mabsouta", "mabsuta", "mabsoota"], franco: "Mabsouta", pronunciation: "mahb-SOO-tah", arabicScript: "مبسوطة", meaning: "Happy (female)", category: .greetings, gender: .feminine, notes: "Masculine: Mabsout"),
        KnownPhrase(keys: ["za3lan", "zalan", "za3laan"], franco: "Za3lan", pronunciation: "zah-LAHN", arabicScript: "زعلان", meaning: "Upset / sad (male)", category: .greetings, gender: .masculine, notes: "Feminine: Za3lana (zah-LAH-nah)"),
        KnownPhrase(keys: ["za3lana", "zalana"], franco: "Za3lana", pronunciation: "zah-LAH-nah", arabicScript: "زعلانة", meaning: "Upset / sad (female)", category: .greetings, gender: .feminine, notes: "Masculine: Za3lan"),
        KnownPhrase(keys: ["mashghool", "mashghul", "mash8ool"], franco: "Mashghool", pronunciation: "mash-GHOOL", arabicScript: "مشغول", meaning: "Busy (male)", category: .actions, gender: .masculine, notes: "Feminine: Mashghoola"),
        KnownPhrase(keys: ["mashghoola", "mashghula", "mash8oola"], franco: "Mashghoola", pronunciation: "mash-GHOO-lah", arabicScript: "مشغولة", meaning: "Busy (female)", category: .actions, gender: .feminine, notes: "Masculine: Mashghool"),
        KnownPhrase(keys: ["fadi", "fady", "faadi"], franco: "Fadi", pronunciation: "FAH-dee", arabicScript: "فاضي", meaning: "Free / available (male)", category: .actions, gender: .masculine, notes: "Feminine: Fadya (FAHD-yah)"),
        KnownPhrase(keys: ["fadya", "fadia"], franco: "Fadya", pronunciation: "FAHD-yah", arabicScript: "فاضية", meaning: "Free / available (female)", category: .actions, gender: .feminine, notes: "Masculine: Fadi"),
        KnownPhrase(keys: ["gahez", "gahiz"], franco: "Gahez", pronunciation: "GAH-hez", arabicScript: "جاهز", meaning: "Ready (male)", category: .actions, gender: .masculine, notes: "Hard G; feminine: Gahza"),
        KnownPhrase(keys: ["gahza", "gaheza"], franco: "Gahza", pronunciation: "GAH-zah", arabicScript: "جاهزة", meaning: "Ready (female)", category: .actions, gender: .feminine, notes: "Hard G; masculine: Gahez"),
        KnownPhrase(keys: ["na3san", "nasan", "na3saan"], franco: "Na3san", pronunciation: "nah-SAHN", arabicScript: "نعسان", meaning: "Sleepy (male)", category: .greetings, gender: .masculine, notes: "Feminine: Na3sana"),
        KnownPhrase(keys: ["na3sana", "nasana"], franco: "Na3sana", pronunciation: "nah-SAH-nah", arabicScript: "نعسانة", meaning: "Sleepy (female)", category: .greetings, gender: .feminine, notes: "Masculine: Na3san"),
        KnownPhrase(keys: ["bard", "el gaw bard"], franco: "Bard", pronunciation: "bahrd", arabicScript: "برد", meaning: "Cold", category: .grammar, gender: .neutral, notes: "Ana bardan = I'm cold"),
        KnownPhrase(keys: ["7ar", "har", "7arr"], franco: "7ar", pronunciation: "hahr", arabicScript: "حر", meaning: "Hot (weather)", category: .grammar, gender: .neutral, notes: "El gaw 7ar awi = It's really hot"),

        // Actions & Verbs
        KnownPhrase(keys: ["mish aref", "mish 3aref", "mesh 3aref", "mesh aref"], franco: "Mish 3aref", pronunciation: "mish AA-ref", arabicScript: "مش عارف", meaning: "I don't know (male speaker)", category: .actions, gender: .masculine, notes: "Female speaker says: Mish 3arfa (mish AR-fah)"),
        KnownPhrase(keys: ["mish arfa", "mish 3arfa", "mesh 3arfa", "mesh arfa"], franco: "Mish 3arfa", pronunciation: "mish AR-fah", arabicScript: "مش عارفة", meaning: "I don't know (female speaker)", category: .actions, gender: .feminine, notes: "Male speaker says: Mish 3aref (mish AA-ref)"),
        KnownPhrase(keys: ["mish fahem", "mesh fahem", "mish fahim"], franco: "Mish fahem", pronunciation: "mish FAH-hem", arabicScript: "مش فاهم", meaning: "I don't understand (m)", category: .actions, gender: .masculine, notes: "Female speaker: Mish fahma (mish FAH-mah)"),
        KnownPhrase(keys: ["mish fahma", "mesh fahma"], franco: "Mish fahma", pronunciation: "mish FAH-mah", arabicScript: "مش فاهمة", meaning: "I don't understand (f)", category: .actions, gender: .feminine, notes: "Male speaker: Mish fahem"),
        KnownPhrase(keys: ["ayez", "3ayez", "3ayz", "3awez"], franco: "3ayez", pronunciation: "AA-yez", arabicScript: "عايز", meaning: "I want (male speaker)", category: .actions, gender: .masculine, notes: "Female speaker: 3ayza (AY-zah)"),
        KnownPhrase(keys: ["ayza", "3ayza", "3awza"], franco: "3ayza", pronunciation: "AY-zah", arabicScript: "عايزة", meaning: "I want (female speaker)", category: .actions, gender: .feminine, notes: "Male speaker: 3ayez (AA-yez)"),
        KnownPhrase(keys: ["estanna", "istanna", "stanna", "estana"], franco: "Estanna", pronunciation: "es-TAHN-nah", arabicScript: "استنى", meaning: "Wait (to a guy)", category: .actions, gender: .masculine, notes: "To a girl: Estanni (es-TAHN-nee)"),
        KnownPhrase(keys: ["estanni", "estanny", "istanni", "estani"], franco: "Estanni", pronunciation: "es-TAHN-nee", arabicScript: "استني", meaning: "Wait (to a girl)", category: .actions, gender: .feminine, notes: "To a guy: Estanna (es-TAHN-nah)"),
        KnownPhrase(keys: ["anam", "banam", "nayem"], franco: "Banam", pronunciation: "bah-NAHM", arabicScript: "بنام", meaning: "I'm sleeping / I sleep", category: .actions, gender: .neutral, notes: "3ayez anam = I want to sleep"),
        KnownPhrase(keys: ["as7a", "bas7a", "sa7i"], franco: "Bas7a", pronunciation: "BAS-hah", arabicScript: "بصحى", meaning: "I wake up", category: .actions, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["shoof", "shof", "shouf", "bashoof"], franco: "Shoof", pronunciation: "shoof", arabicScript: "شوف", meaning: "Look / see", category: .actions, gender: .neutral, notes: "To a girl: Shoofi (SHOO-fee)"),
        KnownPhrase(keys: ["esma3", "isma3", "basma3"], franco: "Esma3", pronunciation: "ES-mah", arabicScript: "اسمع", meaning: "Listen", category: .actions, gender: .neutral, notes: "To a girl: Esma3i (es-MAH-ee)"),
        KnownPhrase(keys: ["2ool", "ool", "qool", "ba2ool"], franco: "2ool", pronunciation: "ool", arabicScript: "قول", meaning: "Say / tell", category: .actions, gender: .neutral, notes: "To a girl: 2ooli (OO-lee)"),
        KnownPhrase(keys: ["kalemni", "kalemny", "kalemini"], franco: "Kalemni", pronunciation: "kal-LEM-nee", arabicScript: "كلمني", meaning: "Call / talk to me (to a guy)", category: .actions, gender: .masculine, notes: "To a girl: Kalemini (kal-leh-MEE-nee)"),
        KnownPhrase(keys: ["bada7ak", "bad7ak", "da7k"], franco: "Bad7ak", pronunciation: "BAD-hak", arabicScript: "بضحك", meaning: "I'm laughing", category: .actions, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["bahazar", "bhazar", "hazar"], franco: "Bahazar", pronunciation: "bah-HAZ-zar", arabicScript: "بهزر", meaning: "I'm joking / kidding", category: .actions, gender: .neutral, notes: "Very common playful phrase!"),
        KnownPhrase(keys: ["mish momken", "mesh momken"], franco: "Mish momken!", pronunciation: "mish MOM-kin", arabicScript: "مش ممكن", meaning: "No way! / Impossible!", category: .actions, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["lazem", "lazim"], franco: "Lazem", pronunciation: "LAH-zem", arabicScript: "لازم", meaning: "Must / have to / need to", category: .actions, gender: .neutral, notes: ""),

        // Grammar, Time & Connectors
        KnownPhrase(keys: ["shwaya", "shwayya", "shewaya", "shwya"], franco: "Shwaya", pronunciation: "shwah-YAH", arabicScript: "شوية", meaning: "A little bit", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["awi", "awy", "2awi", "2awy"], franco: "Awi", pronunciation: "AH-wee", arabicScript: "أوي", meaning: "Very / really", category: .grammar, gender: .neutral, notes: "Placed after adjective: '7elw awi' = really good"),
        KnownPhrase(keys: ["keteer", "ketir", "kteer", "ktir"], franco: "Keteer", pronunciation: "keh-TEER", arabicScript: "كتير", meaning: "A lot / many", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["delwati", "delwa2ti", "delwa2ty", "dilwa2ti"], franco: "Delwa2ti", pronunciation: "del-WA'-tee", arabicScript: "دلوقتي", meaning: "Right now", category: .grammar, gender: .neutral, notes: "Quick glottal pause before '-tee'"),
        KnownPhrase(keys: ["embareh", "embare7", "imbare7", "embari7"], franco: "Embare7", pronunciation: "em-BAH-reh", arabicScript: "إمبارح", meaning: "Yesterday", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["baadein", "ba3dein", "ba3den", "ba3deen"], franco: "Ba3dein", pronunciation: "bah-DAYN", arabicScript: "بعدين", meaning: "Later", category: .grammar, gender: .neutral, notes: "'DAYN' rhymes with 'rain'"),
        KnownPhrase(keys: ["leeh", "leh", "leih"], franco: "Leih", pronunciation: "lay", arabicScript: "ليه", meaning: "Why?", category: .grammar, gender: .neutral, notes: "Rhymes with 'say'"),
        KnownPhrase(keys: ["emta", "imta"], franco: "Emta", pronunciation: "EM-tah", arabicScript: "إمتى", meaning: "When?", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["meen", "min"], franco: "Meen", pronunciation: "meen", arabicScript: "مين", meaning: "Who?", category: .grammar, gender: .neutral, notes: "Rhymes with 'seen'"),
        KnownPhrase(keys: ["ezay", "ezzay", "izay"], franco: "Ezay?", pronunciation: "ez-ZAY", arabicScript: "إزاي؟", meaning: "How?", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["hena", "hina"], franco: "Hena", pronunciation: "HEH-nah", arabicScript: "هنا", meaning: "Here", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["henak", "hinak"], franco: "Henak", pronunciation: "heh-NAHK", arabicScript: "هناك", meaning: "There", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["keda", "kida"], franco: "Keda", pronunciation: "KEH-dah", arabicScript: "كده", meaning: "Like this / so", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["sah", "sa7", "sa77"], franco: "Sa7", pronunciation: "sahh", arabicScript: "صح", meaning: "Right / correct / true", category: .grammar, gender: .neutral, notes: "Breathy 'h' at the end"),
        KnownPhrase(keys: ["ghalat", "8alat"], franco: "Ghalat", pronunciation: "GHAH-laht", arabicScript: "غلط", meaning: "Wrong", category: .grammar, gender: .neutral, notes: "Gh = gargling French R sound"),
        KnownPhrase(keys: ["be kam", "bekam", "bi kam", "bkam"], franco: "Be kam?", pronunciation: "beh-KAHM", arabicScript: "بكام؟", meaning: "How much is it?", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["yeb2a", "yeba", "yib2a"], franco: "Yeb2a", pronunciation: "YEB-'ah", arabicScript: "يبقى", meaning: "Then / so / it becomes", category: .grammar, gender: .neutral, notes: "Very common Egyptian connector"),
        KnownPhrase(keys: ["ya3ni", "yani", "ya3ny"], franco: "Ya3ni", pronunciation: "YAH-nee", arabicScript: "يعني", meaning: "I mean / like / kind of", category: .grammar, gender: .neutral, notes: "Most frequent Egyptian filler word!"),
        KnownPhrase(keys: ["kaman", "kamaan"], franco: "Kaman", pronunciation: "kah-MAHN", arabicScript: "كمان", meaning: "Also / too / more", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["bardoo", "bardo", "bardu"], franco: "Bardo", pronunciation: "BAR-doh", arabicScript: "برضه", meaning: "Still / anyway / too", category: .grammar, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["kol", "koll", "kolo"], franco: "Kolo", pronunciation: "KOH-loh", arabicScript: "كله", meaning: "All of it / everything", category: .grammar, gender: .neutral, notes: "Kolo tamam = Everything is good"),
        KnownPhrase(keys: ["7aga", "haga", "7agah"], franco: "7aga", pronunciation: "HAH-gah", arabicScript: "حاجة", meaning: "Something / thing", category: .grammar, gender: .neutral, notes: "Hard G; wala 7aga = nothing"),
        KnownPhrase(keys: ["mafeesh", "mafish", "mafesh"], franco: "Mafeesh", pronunciation: "mah-FEESH", arabicScript: "مفيش", meaning: "There isn't / none", category: .grammar, gender: .neutral, notes: "Mafeesh moshkela = No problem!"),
        KnownPhrase(keys: ["mafeesh moshkela", "mafish moshkela"], franco: "Mafeesh moshkela", pronunciation: "mah-FEESH mosh-KEH-lah", arabicScript: "مفيش مشكلة", meaning: "No problem!", category: .greetings, gender: .neutral, notes: ""),

        // Food & Drink
        KnownPhrase(keys: ["ahwa", "2ahwa", "qahwa", "kahwa"], franco: "2ahwa", pronunciation: "AH-wah", arabicScript: "قهوة", meaning: "Coffee / café", category: .food, gender: .neutral, notes: "Starts with a crisp glottal catch"),
        KnownPhrase(keys: ["shai", "shay", "shaay"], franco: "Shai", pronunciation: "shy", arabicScript: "شاي", meaning: "Tea", category: .food, gender: .neutral, notes: "Rhymes with 'sky'; Shai bel na3na3 = mint tea"),
        KnownPhrase(keys: ["3aseer", "aseer", "3asir"], franco: "3aseer", pronunciation: "ah-SEER", arabicScript: "عصير", meaning: "Juice", category: .food, gender: .neutral, notes: "3aseer manga = mango juice"),
        KnownPhrase(keys: ["gawan", "ga3an", "ga3aan", "ga3n"], franco: "Ga3an", pronunciation: "gah-AAN", arabicScript: "جعان", meaning: "Hungry (m)", category: .food, gender: .masculine, notes: "Hard G; feminine: Ga3ana (gah-AA-nah)"),
        KnownPhrase(keys: ["gaana", "ga3ana"], franco: "Ga3ana", pronunciation: "gah-AA-nah", arabicScript: "جعانة", meaning: "Hungry (f)", category: .food, gender: .feminine, notes: "Hard G; masculine: Ga3an (gah-AAN)"),
        KnownPhrase(keys: ["atshan", "3atshan"], franco: "3atshan", pronunciation: "at-SHAHN", arabicScript: "عطشان", meaning: "Thirsty (m)", category: .food, gender: .masculine, notes: "Feminine: 3atshana (at-SHAH-nah)"),
        KnownPhrase(keys: ["atshana", "3atshana"], franco: "3atshana", pronunciation: "at-SHAH-nah", arabicScript: "عطشانة", meaning: "Thirsty (f)", category: .food, gender: .feminine, notes: "Masculine: 3atshan"),
        KnownPhrase(keys: ["ferakh", "firakh", "ferekh"], franco: "Ferakh", pronunciation: "feh-RAHKH", arabicScript: "فراخ", meaning: "Chicken", category: .food, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["la7ma", "lahma"], franco: "La7ma", pronunciation: "LAH-mah", arabicScript: "لحمة", meaning: "Meat / beef", category: .food, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["roz", "rozz", "ruz"], franco: "Roz", pronunciation: "rozz", arabicScript: "رز", meaning: "Rice", category: .food, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["samak"], franco: "Samak", pronunciation: "SAH-mak", arabicScript: "سمك", meaning: "Fish", category: .food, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["beid", "bed", "bayd"], franco: "Beid", pronunciation: "bayd", arabicScript: "بيض", meaning: "Eggs", category: .food, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["fool", "foul", "ful"], franco: "Fool", pronunciation: "fool", arabicScript: "فول", meaning: "Fava beans (classic Egyptian breakfast)", category: .food, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["ta3meya", "tameya", "ta3meyya"], franco: "Ta3meya", pronunciation: "tah-MEY-yah", arabicScript: "طعمية", meaning: "Egyptian falafel", category: .food, gender: .neutral, notes: "Made with fava beans in Egypt!"),
        KnownPhrase(keys: ["koshari", "koshary", "kushari"], franco: "Koshari", pronunciation: "KOH-shah-ree", arabicScript: "كشري", meaning: "Koshari (Egypt's national dish)", category: .food, gender: .neutral, notes: "Rice, lentils, pasta, chickpeas & crispy onions"),
        KnownPhrase(keys: ["fetaar", "fetar", "fitar"], franco: "Fetar", pronunciation: "feh-TAR", arabicScript: "فطار", meaning: "Breakfast", category: .food, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["ghada", "8ada"], franco: "Ghada", pronunciation: "GHAH-dah", arabicScript: "غدا", meaning: "Lunch", category: .food, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["3asha", "asha"], franco: "3asha", pronunciation: "AH-shah", arabicScript: "عشا", meaning: "Dinner", category: .food, gender: .neutral, notes: ""),

        // Clothing, Items, People & Places
        KnownPhrase(keys: ["felous", "filous", "flous", "foloos"], franco: "Felous", pronunciation: "feh-LOOSS", arabicScript: "فلوس", meaning: "Money", category: .clothing, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["melaaya", "melaya", "milaya"], franco: "Melaaya", pronunciation: "meh-LAH-yah", arabicScript: "ملاية", meaning: "Bedsheet", category: .clothing, gender: .neutral, notes: "Makhadda = pillow"),
        KnownPhrase(keys: ["3arabeya", "arabeya", "3arabiya"], franco: "3arabeya", pronunciation: "ah-rah-BEY-yah", arabicScript: "عربية", meaning: "Car", category: .clothing, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["shanta", "shantah"], franco: "Shanta", pronunciation: "SHAHN-tah", arabicScript: "شنطة", meaning: "Bag / purse", category: .clothing, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["naddara", "nadara"], franco: "Naddara", pronunciation: "nahd-DAH-rah", arabicScript: "نضارة", meaning: "Glasses / sunglasses", category: .clothing, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["fostan", "fustan"], franco: "Fostan", pronunciation: "fos-TAHN", arabicScript: "فستان", meaning: "Dress", category: .clothing, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["beit", "bet", "bayt"], franco: "Beit", pronunciation: "bayt", arabicScript: "بيت", meaning: "House / home", category: .peoplePlaces, gender: .neutral, notes: "Rhymes with 'late'"),
        KnownPhrase(keys: ["shoghl", "sho8l"], franco: "Shoghl", pronunciation: "shoghl", arabicScript: "شغل", meaning: "Work / job", category: .peoplePlaces, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["kalb"], franco: "Kalb", pronunciation: "kalb", arabicScript: "كلب", meaning: "Dog", category: .peoplePlaces, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["okht", "okhty", "okhti"], franco: "Okht", pronunciation: "okht", arabicScript: "أخت", meaning: "Sister", category: .peoplePlaces, gender: .feminine, notes: "Okhti (OKH-tee) = my sister"),
        KnownPhrase(keys: ["mama", "ommi", "omi"], franco: "Mama", pronunciation: "MAH-mah", arabicScript: "ماما", meaning: "Mom", category: .peoplePlaces, gender: .feminine, notes: ""),
        KnownPhrase(keys: ["baba", "aboya"], franco: "Baba", pronunciation: "BAH-bah", arabicScript: "بابا", meaning: "Dad", category: .peoplePlaces, gender: .masculine, notes: ""),
        KnownPhrase(keys: ["bent", "bint"], franco: "Bent", pronunciation: "bent", arabicScript: "بنت", meaning: "Girl / daughter", category: .peoplePlaces, gender: .feminine, notes: ""),
        KnownPhrase(keys: ["walad"], franco: "Walad", pronunciation: "WAH-lahd", arabicScript: "ولد", meaning: "Boy / son", category: .peoplePlaces, gender: .masculine, notes: ""),
        KnownPhrase(keys: ["sa7bi", "sahbi", "sa7by"], franco: "Sa7bi", pronunciation: "SAH-bee", arabicScript: "صاحبي", meaning: "My male friend / boyfriend", category: .peoplePlaces, gender: .masculine, notes: "Feminine: Sa7beti (SAH-beh-tee)"),
        KnownPhrase(keys: ["3eila", "eila", "3ela"], franco: "3eila", pronunciation: "AY-lah", arabicScript: "عيلة", meaning: "Family", category: .peoplePlaces, gender: .neutral, notes: ""),
        KnownPhrase(keys: ["el qahera", "qahera", "el 2ahera"], franco: "El Qahera", pronunciation: "el-kah-HEH-rah", arabicScript: "القاهرة", meaning: "Cairo", category: .peoplePlaces, gender: .neutral, notes: "Locals often just say Masr for Cairo too!"),
        KnownPhrase(keys: ["eskendereya", "iskandariya"], franco: "Eskendereya", pronunciation: "es-ken-deh-REY-yah", arabicScript: "إسكندرية", meaning: "Alexandria", category: .peoplePlaces, gender: .neutral, notes: "")
    ]
}
