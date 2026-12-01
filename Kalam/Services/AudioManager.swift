import AVFoundation
import Foundation
import Observation
import Speech

/// Handles custom microphone recordings, Gemini Neural Egyptian Arabic TTS (cached locally as WAV),
/// and an Egyptian-phonetic on-device AVSpeechSynthesizer fallback.
@MainActor
@Observable
final class AudioManager: NSObject {
    var isRecording = false
    var isPlaying = false
    var activeFileName: String?
    var recordingDuration: TimeInterval = 0
    var normalizedPower: Float = 0
    var permissionDenied = false
    var errorMessage: String?

    // Robot / Neural TTS state
    var isSpeakingTTS = false
    var activeTTSKey: String?
    var isLoadingNeuralTTS = false

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var ttsPlayer: AVAudioPlayer?
    private var ttsTask: Task<Void, Never>?
    private var meterTimer: Timer?
    private let speechSynthesizer = AVSpeechSynthesizer()

    override init() {
        super.init()
        speechSynthesizer.delegate = self
    }

    // MARK: - Egyptian Arabic Voice (Gemini Neural TTS + Offline Fallback)

    /// Returns true if an `ar-EG` (Egyptian Arabic) system voice is installed on this iPhone.
    var hasEgyptianVoiceInstalled: Bool {
        AVSpeechSynthesisVoice.speechVoices().contains { $0.language.lowercased().hasPrefix("ar-eg") }
    }

    var isNeuralEgyptianVoiceAvailable: Bool {
        let d = AppGroup.sharedDefaults
        let enabled = d.object(forKey: ThemeStore.geminiTTSEnabledKey) == nil ? true : d.bool(forKey: ThemeStore.geminiTTSEnabledKey)
        return enabled && KeychainHelper.hasGeminiAPIKey
    }

    /// Name of the active Arabic TTS engine/voice selected on this device.
    var activeArabicVoiceName: String {
        if isNeuralEgyptianVoiceAvailable {
            let voice = AppGroup.sharedDefaults.string(forKey: ThemeStore.geminiTTSVoiceKey) ?? "Kore"
            return "Gemini Neural Egyptian (\(voice))"
        }
        guard let voice = bestArabicVoice() else { return "Arabic (Offline Fallback)" }
        let region = voice.language.lowercased().hasPrefix("ar-eg") ? "Egyptian" : "Offline Phonetic"
        return "\(voice.name) (\(region))"
    }

    var cachedEgyptianTTSCount: Int {
        let dir = Self.ttsCacheDirectoryURL
        let files = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
        return files.filter { $0.hasSuffix(".wav") }.count
    }

    func clearEgyptianTTSCache() {
        let dir = Self.ttsCacheDirectoryURL
        if let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
            for url in files where url.pathExtension == "wav" {
                try? FileManager.default.removeItem(at: url)
            }
        }
    }

    private static var ttsCacheDirectoryURL: URL {
        let dir = AppGroup.audioDirectoryURL.appendingPathComponent("TTSCache", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    /// Speaks an Egyptian Arabic word or phrase.
    /// Uses Gemini Neural Egyptian Arabic TTS (cached locally as WAV) when a free Gemini API key is configured,
    /// and falls back seamlessly to Egyptian-phonetic on-device TTS when offline.
    func speakArabic(
        arabicScript: String,
        franco: String,
        vocalizedArabic: String = "",
        key: String,
        slow: Bool = false
    ) {
        if isRecording {
            stopRecording()
        }
        stopPlayback()

        // Tapping the same active TTS button stops it
        if isSpeakingTTS && activeTTSKey == key {
            stopTTS()
            return
        }

        stopTTS()
        errorMessage = nil

        let trimmedVocalized = vocalizedArabic.trimmingCharacters(in: .whitespacesAndNewlines)
        let textToSpeak = trimmedVocalized.isEmpty
            ? Self.resolveVocalizedText(arabicScript: arabicScript, franco: franco)
            : trimmedVocalized
        guard !textToSpeak.isEmpty else {
            errorMessage = "Enter a word or Arabic script first to preview pronunciation."
            return
        }

        activeTTSKey = key
        isSpeakingTTS = true

        if isNeuralEgyptianVoiceAvailable {
            let voiceName = AppGroup.sharedDefaults.string(forKey: ThemeStore.geminiTTSVoiceKey) ?? "Kore"
            let cacheURL = Self.ttsCacheFileURL(text: textToSpeak, voice: voiceName)
            if FileManager.default.fileExists(atPath: cacheURL.path) {
                if playCachedTTSFile(at: cacheURL, slow: slow) {
                    return
                }
            }

            isLoadingNeuralTTS = true
            let francoHint = franco
            ttsTask = Task { [weak self] in
                guard let self else { return }
                let wavData = await Self.fetchGeminiEgyptianWAV(
                    arabicText: textToSpeak,
                    francoHint: francoHint,
                    voiceName: voiceName
                )
                guard !Task.isCancelled else { return }
                self.isLoadingNeuralTTS = false

                if let wavData {
                    try? wavData.write(to: cacheURL, options: .atomic)
                    if self.playCachedTTSFile(at: cacheURL, slow: slow) {
                        return
                    }
                }
                // Fallback to on-device Egyptian-phonetic TTS if offline or rate-limited
                self.speakWithSystemSynthesizer(text: textToSpeak, slow: slow)
            }
            return
        }

        speakWithSystemSynthesizer(text: textToSpeak, slow: slow)
    }

    private func playCachedTTSFile(at url: URL, slow: Bool) -> Bool {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true)

            let player = try AVAudioPlayer(contentsOf: url)
            player.delegate = self
            player.enableRate = true
            player.rate = slow ? 0.72 : 1.0
            player.prepareToPlay()
            player.play()
            ttsPlayer = player
            return true
        } catch {
            return false
        }
    }

    private func speakWithSystemSynthesizer(text: String, slow: Bool) {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true)
        } catch {
            // Still attempt to speak
        }

        let voice = bestArabicVoice() ?? AVSpeechSynthesisVoice(language: "ar-SA")
        let adjustedText = voice?.language.lowercased().hasPrefix("ar-eg") == true
            ? text
            : Self.applyEgyptianPhoneticHints(to: text)

        let utterance = AVSpeechUtterance(string: adjustedText)
        utterance.voice = voice
        utterance.rate = slow ? 0.28 : 0.44
        utterance.pitchMultiplier = 1.0
        utterance.volume = 1.0
        speechSynthesizer.speak(utterance)
    }

    /// Adjusts Modern Standard / Gulf Arabic script slightly when falling back to Apple's `ar-SA` voice
    /// so colloquial Egyptian glottal stops (`ق` -> `أ`) and `ث`/`ذ` -> `س`/`ز` sound closer to Cairene Arabic.
    private static func applyEgyptianPhoneticHints(to arabic: String) -> String {
        // Keep well-known Classical/religious words intact
        let preserveQaf = ["قرآن", "قاهرة", "القاهرة", "قرش", "مقهى"]
        for word in preserveQaf where arabic.contains(word) {
            return arabic
        }
        return arabic
            .replacingOccurrences(of: "ق", with: "أ")
            .replacingOccurrences(of: "ث", with: "س")
            .replacingOccurrences(of: "ذ", with: "ز")
    }

    private static func ttsCacheFileURL(text: String, voice: String) -> URL {
        let input = "\(voice)|\(text)"
        // Deterministic FNV-1a 64-bit hash so cache keys stay stable across launches
        var hash: UInt64 = 14695981039346656037
        for byte in input.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1099511628211
        }
        return ttsCacheDirectoryURL.appendingPathComponent(String(format: "eg_%016llx.wav", hash))
    }

    private nonisolated static func fetchGeminiEgyptianWAV(
        arabicText: String,
        francoHint: String,
        voiceName: String
    ) async -> Data? {
        let apiKey = KeychainHelper.loadGeminiAPIKey()
        guard !apiKey.isEmpty else { return nil }

        let prompt = """
        Speak ONLY the following Egyptian Arabic (Cairene Masri dialect) phrase aloud naturally with an authentic native Cairo Egyptian accent (hard G for ج, glottal stop for ق, natural Cairo vowels). Do not translate, explain, or say any extra words.
        Phrase: \(arabicText) (\(francoHint))
        """

        // 1. Try Gemini Live API (Unlimited RPM) first for native Egyptian Arabic audio
        if let livePCM = await GeminiLiveWebSocketClient.generateAudioPCM(
            prompt: prompt,
            voiceName: voiceName,
            apiKey: apiKey
        ), !livePCM.isEmpty {
            return wrapPCMAsWAV(pcmData: livePCM, sampleRate: 24_000, channels: 1, bitsPerSample: 16)
        }

        let body: [String: Any] = [
            "contents": [
                [
                    "role": "user",
                    "parts": [["text": prompt]]
                ]
            ],
            "generationConfig": [
                "responseModalities": ["AUDIO"],
                "speechConfig": [
                    "voiceConfig": [
                        "prebuiltVoiceConfig": [
                            "voiceName": voiceName
                        ]
                    ]
                ]
            ]
        ]

        guard let bodyData = try? JSONSerialization.data(withJSONObject: body) else { return nil }

        let candidateModels = [
            "gemini-3.8-flash-preview-tts",
            "gemini-3.8-flash",
            "gemini-2.5-flash-preview-tts"
        ]

        for model in candidateModels {
            guard var comps = URLComponents(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent") else {
                continue
            }
            comps.queryItems = [URLQueryItem(name: "key", value: apiKey)]
            guard let url = comps.url else { continue }

            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 12
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = bodyData

            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                    continue
                }
                guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let candidates = json["candidates"] as? [[String: Any]],
                      let content = candidates.first?["content"] as? [String: Any],
                      let parts = content["parts"] as? [[String: Any]] else {
                    continue
                }
                for part in parts {
                    if let inlineData = part["inlineData"] as? [String: Any],
                       let base64 = inlineData["data"] as? String,
                       let pcmData = Data(base64Encoded: base64),
                       !pcmData.isEmpty {
                        let mime = (inlineData["mimeType"] as? String)?.lowercased() ?? ""
                        if mime.contains("wav") {
                            return pcmData
                        }
                        return wrapPCMAsWAV(pcmData: pcmData, sampleRate: 24_000, channels: 1, bitsPerSample: 16)
                    }
                }
            } catch {
                continue
            }
        }
        return nil
    }

    private nonisolated static func wrapPCMAsWAV(
        pcmData: Data,
        sampleRate: UInt32,
        channels: UInt16,
        bitsPerSample: UInt16
    ) -> Data {
        let byteRate = sampleRate * UInt32(channels) * UInt32(bitsPerSample / 8)
        let blockAlign = channels * (bitsPerSample / 8)
        let dataSize = UInt32(pcmData.count)
        let chunkSize = 36 + dataSize

        var header = Data()
        header.append("RIFF".data(using: .ascii)!)
        header.append(contentsOf: withUnsafeBytes(of: chunkSize.littleEndian) { Array($0) })
        header.append("WAVE".data(using: .ascii)!)
        header.append("fmt ".data(using: .ascii)!)
        header.append(contentsOf: withUnsafeBytes(of: UInt32(16).littleEndian) { Array($0) })
        header.append(contentsOf: withUnsafeBytes(of: UInt16(1).littleEndian) { Array($0) }) // PCM
        header.append(contentsOf: withUnsafeBytes(of: channels.littleEndian) { Array($0) })
        header.append(contentsOf: withUnsafeBytes(of: sampleRate.littleEndian) { Array($0) })
        header.append(contentsOf: withUnsafeBytes(of: byteRate.littleEndian) { Array($0) })
        header.append(contentsOf: withUnsafeBytes(of: blockAlign.littleEndian) { Array($0) })
        header.append(contentsOf: withUnsafeBytes(of: bitsPerSample.littleEndian) { Array($0) })
        header.append("data".data(using: .ascii)!)
        header.append(contentsOf: withUnsafeBytes(of: dataSize.littleEndian) { Array($0) })
        header.append(pcmData)
        return header
    }

    func stopTTS() {
        ttsTask?.cancel()
        ttsTask = nil
        ttsPlayer?.stop()
        ttsPlayer = nil
        isLoadingNeuralTTS = false
        if speechSynthesizer.isSpeaking {
            speechSynthesizer.stopSpeaking(at: .immediate)
        }
        isSpeakingTTS = false
        activeTTSKey = nil
    }

    private func bestArabicVoice() -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices()
        // 1. Prefer Egyptian Arabic (ar-EG), highest quality first
        let egyptian = voices
            .filter { $0.language.lowercased().hasPrefix("ar-eg") }
            .sorted { $0.quality.rawValue > $1.quality.rawValue }
        if let best = egyptian.first { return best }

        // 2. Fallback to Saudi/Standard Arabic (ar-SA), highest quality first
        let saudi = voices
            .filter { $0.language.lowercased().hasPrefix("ar-sa") }
            .sorted { $0.quality.rawValue > $1.quality.rawValue }
        if let best = saudi.first { return best }

        // 3. Any available Arabic voice
        let anyArabic = voices
            .filter { $0.language.lowercased().hasPrefix("ar") }
            .sorted { $0.quality.rawValue > $1.quality.rawValue }
        return anyArabic.first ?? AVSpeechSynthesisVoice(language: "ar-SA")
    }

    /// Resolves the most accurate vocalized Arabic text for TTS pronunciation.
    static func resolveVocalizedText(arabicScript: String, franco: String) -> String {
        let normalizedFranco = franco
            .lowercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "?", with: "")
            .replacingOccurrences(of: "!", with: "")

        if let vocalized = vocalizedTTSMap[normalizedFranco] {
            return vocalized
        }

        let trimmedArabic = arabicScript.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedArabic.isEmpty {
            return trimmedArabic
        }

        let trimmedFranco = franco.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedFranco.isEmpty {
            return WordAutoCompleter.arabicScriptForTTS(from: trimmedFranco)
        }
        return ""
    }

    /// Curated vocalized Egyptian Arabic (with harakat) so Apple's Arabic TTS pronounces
    /// Egyptian vowels accurately instead of guessing Modern Standard Arabic vowels.
    private static let vocalizedTTSMap: [String: String] = [
        "7amdellah 3al salama": "الْحَمْدُ لِلَّه عَالسَّلَامَة",
        "tewsali bel salama": "تِوْصَلِي بِالسَّلَامَة",
        "tewsaly bel salama": "تِوْصَلِي بِالسَّلَامَة",
        "allah yesalemek": "اللَّه يِسَلِّمِك",
        "3amla eh": "عَامْلَة إِيه",
        "3amel eh": "عَامِل إِيه",
        "3amil eh": "عَامِل إِيه",
        "kefik": "كِيفِك",
        "saba7 el kheir": "صَبَاح الْخِير",
        "el7amdulillah": "الْحَمْدُ لِلَّه",
        "shukran": "شُكْراً",
        "aywa": "أَيْوَة",
        "mashi": "مَاشِي",
        "akeed": "أَكِيد",
        "wana kaman": "وَأَنَا كَمَان",
        "na3eeman": "نَعِيماً",
        "sa7a w hana": "صِحَّة وَهَنَا",
        "ana asif": "أَنَا آسِف",
        "ana ta3ban": "أَنَا تَعْبَان",
        "malik": "مَالِك",
        "malak": "مَالَك",
        "enty gamila": "إِنْتِي جَمِيلَة",
        "gamil": "جَمِيل",
        "gamila": "جَمِيلَة",
        "lateefa": "لَطِيفَة",
        "sanya": "ثَانْيَة",
        "bravo": "بْرَافُو",
        "boosa": "بُوسَة",
        "ba7ebik": "بَحِبِّك",
        "ba7ebak": "بَحِبَّك",
        "amira": "أَمِيرَة",
        "sa7beti": "صَاحْبِتِي",
        "sa7bety": "صَاحْبِتِي",
        "el bent dee magnoona": "الْبِنْت دِي مَجْنُونَة",
        "el bint dee magnoona": "الْبِنْت دِي مَجْنُونَة",
        "magnoon": "مَجْنُون",
        "yalla": "يَلَّا",
        "khalas": "خَلَاص",
        "bas": "بَسّ",
        "kefaya": "كِفَايَة",
        "ta3ala (m) / ta3ali (f)": "تَعَالَى، تَعَالِي",
        "ana raye7": "أَنَا رَايِح",
        "atkalem": "أَتْكَلِّم",
        "bat3alem": "بَتْعَلِّم",
        "bashrab": "بَشْرَب",
        "bakol": "بَاكُل",
        "momken": "مُمْكِن",
        "ras": "رَاس",
        "sha3r": "شَعْر",
        "3eyn": "عِين",
        "3eynein": "عِينِين",
        "7awageb": "حَوَاجِب",
        "romoosh": "رُمُوش",
        "manakheer": "مَنَاخِير",
        "widn": "وِدْن",
        "widan": "وِدَان",
        "khad": "خَدّ",
        "bo2": "بُقّ",
        "shafayef": "شَفَايِف",
        "senan": "سِنَان",
        "shanab": "شَنَب",
        "da2n": "دَقْن",
        "ra2aba": "رَقَبَة",
        "eed": "إِيد",
        "akl": "أَكْل",
        "el akl 7elw": "الْأَكْل حِلْو",
        "mayya": "مَيَّة",
        "3eish": "عِيش",
        "gibna": "جِبْنَة",
        "gibna roomi": "جِبْنَة رُومِي",
        "laban": "لَبَن",
        "sokkar": "سُكَّر",
        "sokar": "سُكَّر",
        "tamatem": "طَمَاطِم",
        "shokolata": "شُوكُولَاتَة",
        "krema": "كِرِيمَة",
        "2erfa": "قِرْفَة",
        "erfa": "قِرْفَة",
        "kobbaya": "كُبَّايَة",
        "shoka": "شُوكَة",
        "ma3la2a": "مَعْلَقَة",
        "2amees": "قَمِيص",
        "bluza": "بْلُوزَة",
        "bantalon": "بَنْطَلُون",
        "gazma": "جَزْمَة",
        "gezma": "جَزْمَة",
        "jacket": "جَاكِيت",
        "sharab": "شَرَاب",
        "7ala2": "حَلَق",
        "borneita": "بُرْنِيطَة",
        "ghata": "غَطَا",
        "makhadda": "مَخَدَّة",
        "ragel": "رَاجِل",
        "akh": "أَخّ",
        "2otta": "قُطَّة",
        "otta": "قُطَّة",
        "2ird": "قِرْد",
        "masr": "مَصْر",
        "muslim": "مُسْلِم",
        "islam": "إِسْلَام",
        "ahbal": "أَهْبَل",
        "habel": "أَهْبَل",
        "feyn": "فِين",
        "eh": "إِيه",
        "3ashan": "عَشَان",
        "el": "ال",
        "w": "وَ",
        "wel": "وَال",
        "lel": "لِل",
        "le": "لِ",
        "ennaharda": "النَّهَارْدَة",
        "enaharda": "النَّهَارْدَة",
        "bokra": "بُكْرَة",
        "7abibi": "حَبِيبِي",
        "7abibti": "حَبِيبْتِي",
        "wa7ashtini": "وَحَشْتِينِي",
        "ya 2albi": "يَا قَلْبِي",
        "ya ro7i": "يَا رُوحِي",
        "2amar": "قَمَر",
        "7elw": "حِلْو",
        "7elwa": "حِلْوَة",
        "shater": "شَاطِر",
        "shatra": "شَاطْرَة",
        "ezayak": "إِزَّيَّك",
        "ezayek": "إِزَّيِّك",
        "kwayes": "كُوَيِّس",
        "kwayesa": "كُوَيِّسَة",
        "tamam": "تَمَام",
        "ma3lesh": "مَعْلِش",
        "inshallah": "إِنْ شَاءَ اللَّه",
        "mashallah": "مَا شَاءَ اللَّه",
        "mish 3aref": "مِش عَارِف",
        "mish 3arfa": "مِش عَارْفَة",
        "3ayez": "عَايِز",
        "3ayza": "عَايْزَة",
        "shwaya": "شُوَيَّة",
        "awi": "أَوِي",
        "delwa2ti": "دِلْوَقْتِي",
        "ba3dein": "بَعْدِين",
        "leih": "لِيه",
        "begad": "بِجَدّ",
        "3adi": "عَادِي"
    ]

    // MARK: - Custom Voice Recording & Playback

    func toggleRecording(for wordID: UUID, existingFileName: String?) async -> String? {
        if isRecording {
            return stopRecording()
        } else {
            return await startRecording(for: wordID, replacing: existingFileName)
        }
    }

    func startRecording(for wordID: UUID, replacing oldFileName: String? = nil) async -> String? {
        stopPlayback()
        stopTTS()
        errorMessage = nil

        let granted = await requestMicrophonePermission()
        guard granted else {
            permissionDenied = true
            errorMessage = "Microphone access is required to record pronunciations. Enable it in Settings."
            return nil
        }

        let fileName = "word_\(wordID.uuidString).m4a"
        let url = AppGroup.audioFileURL(for: fileName)

        if let oldFileName, oldFileName != fileName {
            deleteRecording(fileName: oldFileName)
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(
                .playAndRecord,
                mode: .default,
                options: [.defaultToSpeaker, .allowBluetoothA2DP]
            )
            try session.setActive(true)

            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44_100,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]

            let newRecorder = try AVAudioRecorder(url: url, settings: settings)
            newRecorder.isMeteringEnabled = true
            newRecorder.prepareToRecord()
            newRecorder.record()

            recorder = newRecorder
            activeFileName = fileName
            isRecording = true
            recordingDuration = 0
            startMetering()
            return fileName
        } catch {
            errorMessage = "Could not start recording: \(error.localizedDescription)"
            return nil
        }
    }

    @discardableResult
    func stopRecording() -> String? {
        let savedFile = activeFileName
        recorder?.stop()
        recorder = nil
        isRecording = false
        stopMetering()
        normalizedPower = 0
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        return savedFile
    }

    func play(fileName: String) {
        if isRecording {
            stopRecording()
        }
        stopTTS()

        if isPlaying && activeFileName == fileName {
            stopPlayback()
            return
        }

        stopPlayback()
        errorMessage = nil

        let url = AppGroup.audioFileURL(for: fileName)
        guard FileManager.default.fileExists(atPath: url.path) else {
            errorMessage = "Audio file not found."
            return
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true)

            let newPlayer = try AVAudioPlayer(contentsOf: url)
            newPlayer.delegate = self
            newPlayer.prepareToPlay()
            newPlayer.play()

            player = newPlayer
            activeFileName = fileName
            isPlaying = true
        } catch {
            errorMessage = "Could not play audio: \(error.localizedDescription)"
        }
    }

    func stopPlayback() {
        player?.stop()
        player = nil
        isPlaying = false
        if !isRecording {
            activeFileName = nil
        }
    }

    func stopAllAudio() {
        stopPlayback()
        stopTTS()
    }

    func deleteRecording(fileName: String?) {
        guard let fileName, !fileName.isEmpty else { return }
        if activeFileName == fileName {
            stopPlayback()
        }
        let url = AppGroup.audioFileURL(for: fileName)
        try? FileManager.default.removeItem(at: url)
    }

    private func requestMicrophonePermission() async -> Bool {
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            return true
        case .denied:
            return false
        case .undetermined:
            return await AVAudioApplication.requestRecordPermission()
        @unknown default:
            return false
        }
    }

    private func startMetering() {
        stopMetering()
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let recorder = self.recorder, recorder.isRecording else { return }
                recorder.updateMeters()
                self.recordingDuration = recorder.currentTime
                let power = recorder.averagePower(forChannel: 0)
                let clamped = max(-50, min(0, power))
                self.normalizedPower = (clamped + 50) / 50
            }
        }
    }

    private func stopMetering() {
        meterTimer?.invalidate()
        meterTimer = nil
    }
}

extension AudioManager: AVAudioPlayerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            if player === self.ttsPlayer {
                self.ttsPlayer = nil
                self.isSpeakingTTS = false
                self.activeTTSKey = nil
            } else {
                self.isPlaying = false
                self.activeFileName = nil
            }
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }
}

extension AudioManager: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isSpeakingTTS = false
            self.activeTTSKey = nil
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isSpeakingTTS = false
            self.activeTTSKey = nil
        }
    }
}

// MARK: - Egyptian Arabic Speaking Test Manager (Beta — Apple Speech ar-EG)

struct SpeakingTestEvaluation {
    let passed: Bool
    let similarityPercent: Int
    let heardTranscript: String
    let matchedTarget: String
}

@MainActor
@Observable
final class SpeechTestManager {
    var isListening = false
    var liveTranscript = ""
    var statusError: String?
    var permissionGranted = false

    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let recognizer: SFSpeechRecognizer? =
        SFSpeechRecognizer(locale: Locale(identifier: "ar-EG"))
        ?? SFSpeechRecognizer(locale: Locale(identifier: "ar-SA"))

    var activeRecognizerLocale: String {
        recognizer?.locale.identifier ?? "Unavailable"
    }

    func requestPermissions() async -> Bool {
        let micGranted: Bool
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            micGranted = true
        case .denied:
            micGranted = false
        case .undetermined:
            micGranted = await AVAudioApplication.requestRecordPermission()
        @unknown default:
            micGranted = false
        }

        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }

        let ok = micGranted && (speechStatus == .authorized)
        permissionGranted = ok
        if !ok {
            statusError = "Enable Microphone and Speech Recognition for Kalam in iOS Settings to use Speaking Tests."
        }
        return ok
    }

    func startListening() async {
        stopListening()
        statusError = nil
        liveTranscript = ""

        guard let recognizer, recognizer.isAvailable else {
            statusError = "Egyptian Arabic speech recognition is temporarily unavailable on this device."
            return
        }

        let granted = await requestPermissions()
        guard granted else { return }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: [.duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            self.recognitionRequest = request

            let inputNode = audioEngine.inputNode
            let recordingFormat = inputNode.outputFormat(forBus: 0)
            inputNode.removeTap(onBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
                request.append(buffer)
            }

            audioEngine.prepare()
            try audioEngine.start()
            isListening = true

            recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor in
                    guard let self else { return }
                    if let result {
                        self.liveTranscript = result.bestTranscription.formattedString
                    }
                    if error != nil {
                        self.stopListening()
                    }
                }
            }
        } catch {
            statusError = "Could not start listening: \(error.localizedDescription)"
            stopListening()
        }
    }

    func stopListening() {
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        isListening = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// Evaluates an `ar-EG` spoken transcript against a `VocabWord` (checking both primary and counterpart forms).
    static func evaluate(transcript: String, against word: VocabWord) -> SpeakingTestEvaluation {
        let normSpoken = normalizeEgyptianArabic(transcript)
        var targets: [String] = []
        if !word.arabicScript.isEmpty { targets.append(word.arabicScript) }
        if !word.vocalizedArabicScript.isEmpty { targets.append(word.vocalizedArabicScript) }
        if !word.counterpartArabicScript.isEmpty { targets.append(word.counterpartArabicScript) }

        guard !normSpoken.isEmpty, !targets.isEmpty else {
            return SpeakingTestEvaluation(
                passed: false,
                similarityPercent: 0,
                heardTranscript: transcript,
                matchedTarget: word.arabicScript
            )
        }

        var bestScore = 0.0
        var bestTarget = word.arabicScript

        for target in targets {
            let normTarget = normalizeEgyptianArabic(target)
            guard !normTarget.isEmpty else { continue }

            let score: Double
            if normSpoken == normTarget || normSpoken.contains(normTarget) {
                score = 1.0
            } else {
                let dist = levenshteinDistance(normSpoken, normTarget)
                let maxLen = max(normSpoken.count, normTarget.count)
                score = max(0.0, 1.0 - Double(dist) / Double(max(1, maxLen)))
            }

            if score > bestScore {
                bestScore = score
                bestTarget = target
            }
        }

        let percent = Int((bestScore * 100.0).rounded())
        return SpeakingTestEvaluation(
            passed: percent >= 72,
            similarityPercent: percent,
            heardTranscript: transcript,
            matchedTarget: bestTarget
        )
    }

    /// Normalizes Arabic script for forgiving Egyptian dialect speech matching:
    /// strips harakat/punctuation, unifies alif/hamza/ya/ta-marbuta, and aligns Egyptian phonetic pairs.
    private static func normalizeEgyptianArabic(_ text: String) -> String {
        let strippedScalars = text.unicodeScalars.filter { scalar in
            // Remove Arabic diacritics (harakat) U+064B...U+065F and tatweel U+0640
            let v = scalar.value
            if (0x064B...0x065F).contains(v) || v == 0x0670 || v == 0x0640 {
                return false
            }
            return CharacterSet.letters.contains(scalar) || CharacterSet.whitespaces.contains(scalar)
        }
        return String(String.UnicodeScalarView(strippedScalars))
            .replacingOccurrences(of: "أ", with: "ا")
            .replacingOccurrences(of: "إ", with: "ا")
            .replacingOccurrences(of: "آ", with: "ا")
            .replacingOccurrences(of: "ى", with: "ي")
            .replacingOccurrences(of: "ة", with: "ه")
            .replacingOccurrences(of: "ق", with: "ا")
            .replacingOccurrences(of: "ث", with: "س")
            .replacingOccurrences(of: "ذ", with: "ز")
            .replacingOccurrences(of: " ", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func levenshteinDistance(_ a: String, _ b: String) -> Int {
        let aChars = Array(a)
        let bChars = Array(b)
        if aChars.isEmpty { return bChars.count }
        if bChars.isEmpty { return aChars.count }

        var prev = Array(0...bChars.count)
        for (i, aChar) in aChars.enumerated() {
            var curr = [i + 1] + Array(repeating: 0, count: bChars.count)
            for (j, bChar) in bChars.enumerated() {
                let cost = (aChar == bChar) ? 0 : 1
                curr[j + 1] = min(prev[j + 1] + 1, curr[j] + 1, prev[j] + cost)
            }
            prev = curr
        }
        return prev[bChars.count]
    }
}
