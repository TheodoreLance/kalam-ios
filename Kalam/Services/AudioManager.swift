import AVFoundation
import Foundation
import Observation

/// Handles both custom microphone recordings (stored in the shared App Group `Audio/` folder)
/// and on-device Arabic Robot Pronunciation (AVSpeechSynthesizer preferring `ar-EG` with vocalized harakat).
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

    // Robot TTS state
    var isSpeakingTTS = false
    var activeTTSKey: String?

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var meterTimer: Timer?
    private let speechSynthesizer = AVSpeechSynthesizer()

    override init() {
        super.init()
        speechSynthesizer.delegate = self
    }

    // MARK: - Robot Pronunciation (Arabic TTS)

    /// Returns true if an `ar-EG` (Egyptian Arabic) voice is installed on this iPhone.
    var hasEgyptianVoiceInstalled: Bool {
        AVSpeechSynthesisVoice.speechVoices().contains { $0.language.lowercased().hasPrefix("ar-eg") }
    }

    /// Name of the active Arabic TTS voice selected on this device.
    var activeArabicVoiceName: String {
        guard let voice = bestArabicVoice() else { return "Arabic (Default)" }
        let region = voice.language.lowercased().hasPrefix("ar-eg") ? "Egyptian" : voice.language
        return "\(voice.name) (\(region))"
    }

    /// Speaks an Egyptian Arabic word or phrase using on-device Arabic TTS.
    /// Uses vocalized Arabic (with harakat) when available so vowels sound accurate.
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

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true)
        } catch {
            // Still attempt to speak even if audio session configuration fails
        }

        let utterance = AVSpeechUtterance(string: textToSpeak)
        utterance.voice = bestArabicVoice() ?? AVSpeechSynthesisVoice(language: "ar-SA")
        utterance.rate = slow ? 0.28 : 0.44
        utterance.pitchMultiplier = 1.0
        utterance.volume = 1.0

        activeTTSKey = key
        isSpeakingTTS = true
        speechSynthesizer.speak(utterance)
    }

    func stopTTS() {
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
            self.isPlaying = false
            self.activeFileName = nil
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
