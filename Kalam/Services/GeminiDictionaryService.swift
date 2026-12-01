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
    private static let modelName = "gemini-3.8-flash"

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

    /// Tests whether a Gemini API key is valid — tries Gemini Live API (Unlimited RPM) first, then REST.
    static func testConnection(apiKey: String) async -> (ok: Bool, message: String) {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return (false, "Paste your Google AI Studio API key first.") }

        if let liveReply = await GeminiLiveWebSocketClient.generateText(
            prompt: "Reply with OK",
            apiKey: trimmed
        ), !liveReply.isEmpty {
            return (true, "Connected to Gemini Live (Unlimited RPM)! Egyptian Arabic AI & Neural Voice are active.")
        }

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
            "matchReason": "Gemini Egyptian Arabic"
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
              "matchReason": "Alternative match"
            }
          ]
        }
        """

        // 1. Try Gemini Live API (Unlimited RPM) first
        var rawText: String? = await GeminiLiveWebSocketClient.generateText(prompt: prompt, apiKey: apiKey)

        // 2. Fallback to standard REST if Live API didn't return text
        if rawText == nil {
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

            if let (data, response) = try? await URLSession.shared.data(for: req),
               (response as? HTTPURLResponse)?.statusCode == 200,
               let envelope = try? JSONDecoder().decode(GenerateContentResponse.self, from: data) {
                rawText = envelope.candidates?.first?.content?.parts?.first?.text
            }
        }

        do {
            guard var text = rawText else { return nil }

            // Strip markdown fences if any
            text = text
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            // Extract JSON object if wrapped with extra prose
            if let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}") {
                text = String(text[start...end])
            }

            guard let jsonData = text.data(using: .utf8) else { return nil }
            let payload = try JSONDecoder().decode(GeminiPayloadDTO.self, from: jsonData)

            let primaryResult = mapDTO(payload.primary, fallbackMeaning: rawMeaning)
            let altCandidates: [SpellCheckCandidate] = (payload.alternatives ?? []).enumerated().map { idx, dto in
                SpellCheckCandidate(
                    result: mapDTO(dto, fallbackMeaning: ""),
                    matchReason: dto.matchReason ?? "Gemini Egyptian Arabic",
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
                        matchReason: payload.primary.matchReason ?? "Best Gemini Match",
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

// MARK: - Gemini Live API WebSocket Client (Unlimited RPM)

/// Lightweight native `URLSessionWebSocketTask` client for Google's Gemini Multimodal Live API
/// (`BidiGenerateContent`), supporting Unlimited-RPM text and native 24kHz PCM Egyptian Arabic audio.
enum GeminiLiveWebSocketClient {
    private static let textModels = [
        "models/gemini-3.8-live",
        "models/gemini-3-flash-live"
    ]

    private static let audioModels = [
        "models/gemini-3.8-live",
        "models/gemini-3-flash-live",
        "models/gemini-2.5-flash-native-audio-dialog"
    ]

    static func generateText(prompt: String, apiKey: String) async -> String? {
        for model in textModels {
            if let text = await runTurn(
                model: model,
                prompt: prompt,
                responseModalities: ["TEXT"],
                voiceName: nil,
                apiKey: apiKey
            )?.text, !text.isEmpty {
                return text
            }
        }
        return nil
    }

    static func generateAudioPCM(prompt: String, voiceName: String, apiKey: String) async -> Data? {
        for model in audioModels {
            if let pcm = await runTurn(
                model: model,
                prompt: prompt,
                responseModalities: ["AUDIO"],
                voiceName: voiceName,
                apiKey: apiKey
            )?.audioPCM, !pcm.isEmpty {
                return pcm
            }
        }
        return nil
    }

    private struct LiveTurnResult {
        let text: String
        let audioPCM: Data
    }

    private static func runTurn(
        model: String,
        prompt: String,
        responseModalities: [String],
        voiceName: String?,
        apiKey: String
    ) async -> LiveTurnResult? {
        guard var comps = URLComponents(string: "wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent") else {
            return nil
        }
        comps.queryItems = [URLQueryItem(name: "key", value: apiKey)]
        guard let url = comps.url else { return nil }

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 14
        config.timeoutIntervalForResource = 18
        let session = URLSession(configuration: config)
        let ws = session.webSocketTask(with: url)
        ws.resume()

        defer {
            ws.cancel(with: .normalClosure, reason: nil)
            session.invalidateAndCancel()
        }

        // 1. Send initial setup frame
        var genConfig: [String: Any] = ["responseModalities": responseModalities]
        if let voiceName, responseModalities.contains("AUDIO") {
            genConfig["speechConfig"] = [
                "voiceConfig": [
                    "prebuiltVoiceConfig": ["voiceName": voiceName]
                ]
            ]
        }
        let setupPayload: [String: Any] = [
            "setup": [
                "model": model,
                "generationConfig": genConfig
            ]
        ]

        guard let setupData = try? JSONSerialization.data(withJSONObject: setupPayload),
              let setupString = String(data: setupData, encoding: .utf8) else {
            return nil
        }

        do {
            try await ws.send(.string(setupString))

            // 2. Wait for setupComplete
            let setupReply = try await ws.receive()
            guard let setupJSON = decodeJSON(from: setupReply),
                  setupJSON["setupComplete"] != nil else {
                return nil
            }

            // 3. Send clientContent turn
            let turnPayload: [String: Any] = [
                "clientContent": [
                    "turns": [
                        [
                            "role": "user",
                            "parts": [["text": prompt]]
                        ]
                    ],
                    "turnComplete": true
                ]
            ]
            guard let turnData = try? JSONSerialization.data(withJSONObject: turnPayload),
                  let turnString = String(data: turnData, encoding: .utf8) else {
                return nil
            }
            try await ws.send(.string(turnString))

            // 4. Stream serverContent frames until turnComplete
            var collectedText = ""
            var collectedPCM = Data()

            for _ in 0..<240 {
                let message = try await ws.receive()
                guard let json = decodeJSON(from: message) else { continue }
                if let serverContent = json["serverContent"] as? [String: Any] {
                    if let modelTurn = serverContent["modelTurn"] as? [String: Any],
                       let parts = modelTurn["parts"] as? [[String: Any]] {
                        for part in parts {
                            if let text = part["text"] as? String {
                                collectedText += text
                            }
                            if let inlineData = part["inlineData"] as? [String: Any],
                               let base64 = inlineData["data"] as? String,
                               let chunk = Data(base64Encoded: base64) {
                                collectedPCM.append(chunk)
                            }
                        }
                    }
                    if (serverContent["turnComplete"] as? Bool) == true {
                        break
                    }
                }
            }

            if collectedText.isEmpty && collectedPCM.isEmpty {
                return nil
            }
            return LiveTurnResult(text: collectedText, audioPCM: collectedPCM)
        } catch {
            return nil
        }
    }

    private static func decodeJSON(from message: URLSessionWebSocketTask.Message) -> [String: Any]? {
        let data: Data?
        switch message {
        case .string(let str): data = str.data(using: .utf8)
        case .data(let d): data = d
        @unknown default: data = nil
        }
        guard let data else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }
}
