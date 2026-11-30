import AVFoundation
import Foundation
import Observation

/// Handles microphone recording and loud-speaker playback of pronunciation clips
/// stored inside the shared App Group `Audio/` folder.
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

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var meterTimer: Timer?

    func toggleRecording(for wordID: UUID, existingFileName: String?) async -> String? {
        if isRecording {
            return stopRecording()
        } else {
            return await startRecording(for: wordID, replacing: existingFileName)
        }
    }

    func startRecording(for wordID: UUID, replacing oldFileName: String? = nil) async -> String? {
        stopPlayback()
        errorMessage = nil

        let granted = await requestMicrophonePermission()
        guard granted else {
            permissionDenied = true
            errorMessage = "Microphone access is required to record pronunciations. Enable it in Settings."
            return nil
        }

        let fileName = "word_\(wordID.uuidString).m4a"
        let url = AppGroup.audioFileURL(for: fileName)

        // Remove any previous file with a different name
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

        // Toggle off if tapping the currently playing clip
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
                let power = recorder.averagePower(forChannel: 0) // -160...0 dB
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
