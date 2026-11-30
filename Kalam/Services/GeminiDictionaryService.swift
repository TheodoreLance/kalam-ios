import Foundation
import Security

/// Securely stores the user's personal Google AI Studio Gemini API key in the iOS Keychain
/// (never saved in git or plaintext UserDefaults).
enum KeychainHelper {
    private static let service = "com.kalam.arabicvault.keys"
    private static let geminiAccount = "gemini_api_key"

    static func saveGeminiAPIKey(_ key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            deleteGeminiAPIKey()
            return
        }
        let data = Data(trimmed.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: geminiAccount
        ]
        SecItemDelete(query as CFDictionary)

        var addQuery = query
        addQuery[kSecValueData as String] = data
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(addQuery as CFDictionary, nil)
    }

    static func loadGeminiAPIKey() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: geminiAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return "" }
        return String(data: data, encoding: .utf8) ?? ""
    }

    static func deleteGeminiAPIKey() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: geminiAccount
        ]
        SecItemDelete(query as CFDictionary)
    }

    static var hasGeminiAPIKey: Bool {
        !loadGeminiAPIKey().isEmpty
    }
}

/// Calls Google Gemini Flash (free tier via Google AI Studio) to spell-check, verify,
/// and auto-complete spoken Cairene Egyptian Arabic words & Franco-Arabic phrases.
enum GeminiDictionaryService {
    private static let modelName = "gemini-2.5-flash"

    struct GeminiEntryDTO: Decodable {
        let franco: String
        let pronunciation: String
        let arabicScript: String
        let vocalizedArabic: String?
        let meaning: String
        let category: String?
        let gender: String?
        let counterpartFranco: String?
        let counterpartPronunciation: String?
        let counterpartArabicScript: String?
        let notes: String?
        let matchReason: String?
    }

    struct GeminiPayloadDTO: Decodable {
        let status: String // "exact" | "corrected" | "unsure"
        let correctionSummary: String?
        let primary: GeminiEntryDTO
        let alternatives: [GeminiEntryDTO]?
    }

    private struct GenerateContentResponse: Decodable {
        struct Candidate: Decodable {
            struct Content: Decodable {
                struct Part: Decodable {
                    let text: String?
                }
                let parts: [Part]?
            }
            let content: Content?
        }
        struct APIError: Decodable {
            let message: String?
        }
        let candidates: [Candidate]?
        let error: APIError?
    }

    struct GeminiResult {
        let outcome: SpellCheckOutcome
        let vocalizedArabic: String
        let summary: String?
    }

    /// Tests whether a Gemini API key is valid with a tiny prompt.
    static func testConnection(apiKey: String) async -> (ok: Bool, message: String) {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return (false, "Paste your Google AI Studio API key first.") }

        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(modelName):generateContent?key=\(trimmed)") else {
            return (false, "Invalid API key format.")
        }

        let body: [String: Any] = [
            "contents": [["parts": [["text": "Reply with OK"]]]],
            "generationConfig": ["maxOutputTokens": 8]
        ]

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.timeoutInterval = 15
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)

        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            let httpStatus = (response as? HTTPURLResponse)?.statusCode ?? 0
            if let decoded = try? JSONDecoder().decode(GenerateContentResponse.self, from: data) {
                if let err = decoded.error?.message {
                    return (false, "API error: \(err)")
                }
                if httpStatus == 200 && !(decoded.candidates ?? []).isEmpty {
                    return (true, "Connected to Gemini Flash! AI Egyptian Arabic spell-check is active.")
                }
            }
            return (false, "Connection failed (HTTP \(httpStatus)). Check your API key.")
        } catch {
            return (false, "Network error: \(error.localizedDescription)")
        }
    }

    /// Spell-checks and auto-completes an Egyptian Arabic word or Franco-Arabic guess using Gemini Flash.
    static func checkEgyptianArabic(soundInput: String, meaningInput: String) async -> GeminiResult? {
        let apiKey = KeychainHelper.loadGeminiAPIKey()
        guard !apiKey.isEmpty else { return nil }

        let rawSound = soundInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let rawMeaning = meaningInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !rawSound.isEmpty || !rawMeaning.isEmpty else { return nil }

        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(modelName):generateContent?key=\(apiKey)") else {
            return nil
        }

        let prompt = """
        You are an expert native Cairene Egyptian Arabic (Masri) linguist and tutor.
        The user is adding a flashcard to their Egyptian Arabic study app.
        User's typed Franco-Arabic / how it sounds: "\(rawSound)"
        User's typed English meaning (optional): "\(rawMeaning)"

        Task:
        1. Spell-check the Egyptian Arabic word/phrase carefully (never use Modern Standard Arabic if Egyptians say something different—e.g. use Gazma not Gezma, Ahbal not Habel, 3ayez not Oreed, Eh not Maza).
        2. Use standard Egyptian Franco-Arabic (2=glottal stop/ق, 3=ع, 7=ح, kh=خ, gh=غ, hard g=ج).
        3. Write English phonetics with CAPS on the stressed syllable (e.g. "wah-hash-TEE-nee", "AM-lah ay", "GAZ-mah").
        4. Provide both clean Egyptian Arabic script (`arabicScript`) AND vocalized Egyptian Arabic with harakat (`vocalizedArabic`) so iOS Arabic TTS pronounces the exact Egyptian vowels.
        5. If the word is gendered (masculine or feminine), provide the opposite-gender form in `counterpartFranco`, `counterpartPronunciation`, and `counterpartArabicScript`.
        6. Set `status` to:
           - "exact" if the user's spelling is already correct Egyptian Arabic
           - "corrected" if you fixed a clear misspelling
           - "unsure" if the input is ambiguous or could match 2-4 different Egyptian Arabic words (and put the 2-4 best verified Egyptian Arabic options in `alternatives`).

        Valid categories: "Greetings & Common Phrases", "Compliments & Romance", "Actions & Directions", "Body Parts", "Food & Drink", "Clothing & Items", "People, Animals & Places", "Grammar, Time & Connectors".
        Valid gender values: "neutral", "masculine", "feminine", "both".

        Respond ONLY with valid JSON matching this exact structure:
        {
          "status": "exact" | "corrected" | "unsure",
          "correctionSummary": "short 1-line explanation or null",
          "primary": {
            "franco": "...",
            "pronunciation": "...",
            "arabicScript": "...",
            "vocalizedArabic": "...",
            "meaning": "...",
            "category": "...",
            "gender": "neutral",
            "counterpartFranco": "",
            "counterpartPronunciation": "",
            "counterpartArabicScript": "",
            "notes": "...",
            "matchReason": "✨ Gemini Egyptian Arabic"
          },
          "alternatives": [
            {
              "franco": "...",
              "pronunciation": "...",
              "arabicScript": "...",
              "vocalizedArabic": "...",
              "meaning": "...",
              "category": "...",
              "gender": "neutral",
              "counterpartFranco": "",
              "counterpartPronunciation": "",
              "counterpartArabicScript": "",
              "notes": "...",
              "matchReason": "✨ Alternative match"
            }
          ]
        }
        """

        let body: [String: Any] = [
            "contents": [["parts": [["text": prompt]]]],
            "generationConfig": [
                "temperature": 0.2,
                "responseMimeType": "application/json"
            ]
        ]

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.timeoutInterval = 18
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)

        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            let envelope = try JSONDecoder().decode(GenerateContentResponse.self, from: data)
            guard var text = envelope.candidates?.first?.content?.parts?.first?.text else { return nil }

            // Strip markdown fences if any
            text = text
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            guard let jsonData = text.data(using: .utf8) else { return nil }
            let payload = try JSONDecoder().decode(GeminiPayloadDTO.self, from: jsonData)

            let primaryResult = mapDTO(payload.primary, fallbackMeaning: rawMeaning)
            let altCandidates: [SpellCheckCandidate] = (payload.alternatives ?? []).enumerated().map { idx, dto in
                SpellCheckCandidate(
                    result: mapDTO(dto, fallbackMeaning: ""),
                    matchReason: dto.matchReason ?? "✨ Gemini Egyptian Arabic",
                    score: max(0.6, 0.92 - Double(idx) * 0.08)
                )
            }

            let status: SpellCheckStatus
            switch payload.status.lowercased() {
            case "corrected":
                status = .spellCorrected(from: rawSound.isEmpty ? rawMeaning : rawSound, to: primaryResult.franco)
            case "unsure":
                status = .unsureChooseOption
            default:
                status = .exactVerified
            }

            var allCandidates = altCandidates
            if status == .unsureChooseOption {
                allCandidates.insert(
                    SpellCheckCandidate(
                        result: primaryResult,
                        matchReason: payload.primary.matchReason ?? "✨ Best Gemini Match",
                        score: 0.96
                    ),
                    at: 0
                )
            }

            let outcome = SpellCheckOutcome(status: status, primary: primaryResult, candidates: allCandidates)
            return GeminiResult(
                outcome: outcome,
                vocalizedArabic: payload.primary.vocalizedArabic ?? primaryResult.arabicScript,
                summary: payload.correctionSummary
            )
        } catch {
            return nil
        }
    }

    private static func mapDTO(_ dto: GeminiEntryDTO, fallbackMeaning: String) -> AutoCompleteResult {
        let validCat = WordCategory(rawValue: dto.category ?? "")?.rawValue ?? WordCategory.greetings.rawValue
        let validGender = WordGender(rawValue: (dto.gender ?? "neutral").lowercased()) ?? .neutral
        return AutoCompleteResult(
            franco: dto.franco.trimmingCharacters(in: .whitespacesAndNewlines),
            pronunciation: dto.pronunciation.trimmingCharacters(in: .whitespacesAndNewlines),
            arabicScript: dto.arabicScript.trimmingCharacters(in: .whitespacesAndNewlines),
            meaning: dto.meaning.isEmpty ? fallbackMeaning : dto.meaning.trimmingCharacters(in: .whitespacesAndNewlines),
            category: validCat,
            gender: validGender,
            counterpartFranco: dto.counterpartFranco ?? "",
            counterpartPronunciation: dto.counterpartPronunciation ?? "",
            counterpartArabicScript: dto.counterpartArabicScript ?? "",
            notes: dto.notes ?? "",
            matchedKnownPhrase: true
        )
    }
}
