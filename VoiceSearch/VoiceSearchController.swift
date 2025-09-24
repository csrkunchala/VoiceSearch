import Foundation
import Speech
import AVFoundation

final class VoiceSearchController: NSObject {
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))!
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    var onFinalTranscript: ((String) -> Void)?
    var onPartialTranscript: ((String) -> Void)?

    func start() throws {
        
        
#if targetEnvironment(simulator)
        // Skip AVAudioEngine on Simulator; inject a sample command.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.onFinalTranscript?("show 2018-2021 toyota run and drive under 120k miles buy now near Newark")
        }
        return
#endif
        
        SFSpeechRecognizer.requestAuthorization { status in
            // Optional: handle status
        }

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: [.duckOthers])
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        request = SFSpeechAudioBufferRecognitionRequest()
        request?.shouldReportPartialResults = true

        let input = audioEngine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.request?.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()

        task = recognizer.recognitionTask(with: request!) { [weak self] result, error in
            guard let self else { return }
            if let t = result?.bestTranscription.formattedString {
                self.onPartialTranscript?(t)
                print(result?.isFinal)
                if result?.isFinal == true { self.stop(); self.onFinalTranscript?(t) }
            }
            if error != nil { self.stop() }
        }
    }

    func stop() {
        audioEngine.stop()
        request?.endAudio()
        task?.cancel()
        task = nil
    }
}
