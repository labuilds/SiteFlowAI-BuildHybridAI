import Foundation
import Speech
import AVFoundation
import UIKit

@MainActor
public class SpeechRecognitionService: ObservableObject {
    public static let shared = SpeechRecognitionService()
    
    @Published public var transcript: String = ""
    @Published public var isRecording: Bool = false
    @Published public var isAvailable: Bool = false
    @Published public var errorMessage: String? = nil
    
    private var audioEngine: AVAudioEngine?
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var simulationTimer: Timer?
    
    private init() {
        self.speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
        self.isAvailable = speechRecognizer?.isAvailable ?? false
    }
    
    public func requestAuthorization() {
        SFSpeechRecognizer.requestAuthorization { status in
            Task { @MainActor in
                switch status {
                case .authorized:
                    self.isAvailable = true
                default:
                    self.isAvailable = false
                }
            }
        }
    }
    
    /// Requests Speech Recognition and Microphone permissions sequentially; returns true only if both are granted.
    public func ensurePermissions() async -> Bool {
        var speechStatus = SFSpeechRecognizer.authorizationStatus()
        if speechStatus == .notDetermined {
            speechStatus = await withCheckedContinuation { continuation in
                SFSpeechRecognizer.requestAuthorization { status in
                    continuation.resume(returning: status)
                }
            }
        }
        guard speechStatus == .authorized else {
            self.isAvailable = false
            self.errorMessage = "Speech recognition permission is required. Enable it in Settings."
            return false
        }
        self.isAvailable = true
        
        let micGranted: Bool
        let currentMic = AVAudioApplication.shared.recordPermission
        if currentMic == .undetermined {
            micGranted = await AVAudioApplication.requestRecordPermission()
        } else {
            micGranted = (currentMic == .granted)
        }
        guard micGranted else {
            self.errorMessage = "Microphone permission is required. Enable it in Settings."
            return false
        }
        return true
    }
    
    public func startTranscribingChecked(preservingTranscript: Bool = false) async -> Bool {
        guard !isRecording else { return true }
        guard await ensurePermissions() else { return false }
        startRecording(preservingTranscript: preservingTranscript)
        return isRecording
    }
    
    public func startRecording(preservingTranscript: Bool = false) {
        guard !isRecording else { return }
        
        // Reset state unless appending
        if !preservingTranscript {
            transcript = ""
        }
        errorMessage = nil
        
        startHardwareRecording()
    }
    
    private func startHardwareRecording() {
        // 1. Check Speech Authorization
        let authStatus = SFSpeechRecognizer.authorizationStatus()
        if authStatus == .notDetermined {
            SFSpeechRecognizer.requestAuthorization { [weak self] status in
                Task { @MainActor in
                    if status == .authorized {
                        self?.startHardwareRecording()
                    } else {
                        self?.errorMessage = "Speech recognition permission denied. You can type directly below."
                    }
                }
            }
            return
        } else if authStatus != .authorized {
            self.errorMessage = "Speech recognition permission required. You can type directly below."
            return
        }
        
        // 2. Configure Audio Session for High-Noise Construction Environments
        let audioSession = AVAudioSession.sharedInstance()
        do {
            // .voiceChat mode engages iOS hardware voice isolation, AGC, and directional beamforming
            // which filters out continuous ambient construction noise (drills, generators, wind).
            try audioSession.setCategory(.playAndRecord, mode: .voiceChat, options: [.duckOthers, .defaultToSpeaker, .allowBluetooth])
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            self.errorMessage = "Audio session failed: \(error.localizedDescription)."
            return
        }
        
        let engine = AVAudioEngine()
        self.audioEngine = engine
        
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        
        // Prefer on-device neural acoustic model for dead-zone reliability without throwing error 1700 if assets are updating
        if speechRecognizer?.supportsOnDeviceRecognition == true {
            request.requiresOnDeviceRecognition = false
        }
        
        self.recognitionRequest = request
        
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        
        // Verify audio hardware stream
        guard format.sampleRate > 0 && format.channelCount > 0 else {
            self.errorMessage = "No microphone hardware detected."
            return
        }
        
        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak request] buffer, _ in
            request?.append(buffer)
        }
        
        do {
            engine.prepare()
            try engine.start()
            isRecording = true
            // Tactile feedback for loud job sites (user wears hearing protection)
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            
            recognitionTask = speechRecognizer?.recognitionTask(with: request) { [weak self] result, error in
                guard let self = self else { return }
                if let result = result {
                    Task { @MainActor in
                        self.transcript = result.bestTranscription.formattedString
                    }
                }
                if let error = error {
                    Task { @MainActor in
                        // Filter out normal cancellation errors
                        let nsErr = error as NSError
                        if nsErr.domain != "kAFAssistantErrorDomain" && nsErr.code != 216 && nsErr.code != 301 {
                            self.errorMessage = error.localizedDescription
                        }
                        self.stopRecording()
                    }
                } else if result?.isFinal ?? false {
                    Task { @MainActor in
                        self.stopRecording()
                    }
                }
            }
        } catch {
            self.errorMessage = "Microphone error: \(error.localizedDescription). You can type directly below."
            stopRecording()
        }
    }
    
    public func stopRecording() {
        simulationTimer?.invalidate()
        simulationTimer = nil
        
        if let engine = audioEngine {
            if engine.isRunning {
                engine.stop()
            }
            engine.inputNode.removeTap(onBus: 0)
            self.audioEngine = nil
        }
        
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        
        recognitionTask?.finish()
        recognitionTask = nil
        
        if isRecording {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        isRecording = false
    }
    
    public func startTranscribing() throws {
        startRecording()
    }
    
    public func stopTranscribing() -> String {
        let text = transcript
        stopRecording()
        return text
    }
    
    /// Quick mock voice simulation for instant 1-tap testing
    public func simulateVoiceInput(sample: String) {
        stopRecording()
        transcript = sample
    }
}


// MARK: - Walkthrough Audio Recorder (Pause/Resume, Timestamped Photos, Silence Auto-Pause)
@MainActor
public class WalkthroughAudioRecorder: NSObject, ObservableObject, AVAudioRecorderDelegate {
    public static let shared = WalkthroughAudioRecorder()
    
    @Published public var isRecording: Bool = false
    @Published public var isPaused: Bool = false
    @Published public var elapsedSeconds: Double = 0
    @Published public var autoPauseOnSilence: Bool = true
    @Published public var autoPausedDueToSilence: Bool = false
    @Published public var hadSpeech: Bool = false
    @Published public var errorMessage: String? = nil
    @Published public var currentPowerLevel: Float = -60
    
    private var recorder: AVAudioRecorder?
    private var activeFileName: String?
    private var meteringTimer: Timer?
    private var silentSecondsAccumulated: Double = 0
    private let silenceThresholdDb: Float = -42.0
    private let speechPeakThresholdDb: Float = -35.0
    private let autoPauseAfterSeconds: Double = 15.0
    
    public static var audioDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("WalkthroughAudio", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }
    
    public static func fileURL(for fileName: String) -> URL {
        audioDirectory.appendingPathComponent(fileName)
    }
    
    public func startNewRecording() {
        stopTimers()
        errorMessage = nil
        autoPausedDueToSilence = false
        hadSpeech = false
        elapsedSeconds = 0
        silentSecondsAccumulated = 0
        
        let session = AVAudioSession.sharedInstance()
        switch session.recordPermission {
        case .granted:
            beginAudioRecorderSession(session)
        case .denied:
            errorMessage = "Microphone access is required. Enable it in Settings."
        case .undetermined:
            session.requestRecordPermission { [weak self] granted in
                Task { @MainActor in
                    guard let self else { return }
                    if granted {
                        self.beginAudioRecorderSession(session)
                    } else {
                        self.errorMessage = "Microphone access is required to record walkthroughs."
                    }
                }
            }
        @unknown default:
            beginAudioRecorderSession(session)
        }
    }
    
    private func beginAudioRecorderSession(_ session: AVAudioSession) {
        do {
            try session.setCategory(.playAndRecord, mode: .voiceChat, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true)
        } catch {
            errorMessage = "Audio session error: \(error.localizedDescription)"
            return
        }
        
        let fileName = "walk_\(UUID().uuidString).m4a"
        let url = Self.fileURL(for: fileName)
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 22050,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue
        ]
        
        do {
            let rec = try AVAudioRecorder(url: url, settings: settings)
            rec.delegate = self
            rec.isMeteringEnabled = true
            rec.record()
            self.recorder = rec
            self.activeFileName = fileName
            self.isRecording = true
            self.isPaused = false
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            startMeteringTimer()
        } catch {
            errorMessage = "Could not start recorder: \(error.localizedDescription)"
        }
    }
    
    public func pauseRecording(autoTriggered: Bool = false) {
        guard isRecording, !isPaused, let rec = recorder else { return }
        rec.pause()
        isPaused = true
        autoPausedDueToSilence = autoTriggered
        stopTimers()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
    
    public func resumeRecording() {
        guard isRecording, isPaused, let rec = recorder else { return }
        rec.record()
        isPaused = false
        autoPausedDueToSilence = false
        silentSecondsAccumulated = 0
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        startMeteringTimer()
    }
    
    public func stopRecording() -> (fileName: String, duration: Double, hadSpeech: Bool)? {
        stopTimers()
        guard let rec = recorder, let fileName = activeFileName else {
            isRecording = false
            isPaused = false
            return nil
        }
        rec.stop()
        let finalDuration = max(elapsedSeconds, 1.0)
        let speechDetected = hadSpeech
        self.recorder = nil
        self.activeFileName = nil
        self.isRecording = false
        self.isPaused = false
        self.autoPausedDueToSilence = false
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        return (fileName: fileName, duration: finalDuration, hadSpeech: speechDetected)
    }
    
    public func discardCurrentRecording() {
        if let result = stopRecording() {
            try? FileManager.default.removeItem(at: Self.fileURL(for: result.fileName))
        }
    }
    
    public func resetSilenceCounter() {
        silentSecondsAccumulated = 0
    }
    
    private func startMeteringTimer() {
        stopTimers()
        meteringTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tickMetering()
            }
        }
    }
    
    private func stopTimers() {
        meteringTimer?.invalidate()
        meteringTimer = nil
    }
    
    private func tickMetering() {
        guard isRecording, !isPaused, let rec = recorder else { return }
        elapsedSeconds += 0.5
        rec.updateMeters()
        let avg = rec.averagePower(forChannel: 0)
        let peak = rec.peakPower(forChannel: 0)
        currentPowerLevel = avg
        
        if peak > speechPeakThresholdDb || avg > silenceThresholdDb {
            hadSpeech = true
            silentSecondsAccumulated = 0
        } else {
            silentSecondsAccumulated += 0.5
            if autoPauseOnSilence && silentSecondsAccumulated >= autoPauseAfterSeconds {
                pauseRecording(autoTriggered: true)
            }
        }
    }
}
