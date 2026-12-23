import AVFoundation

@MainActor
final class Voice: ObservableObject {
    @Published var recording: UUID? = nil
    @Published var denied = false
    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?

    func toggle(_ item: Item) {
        if recording == item.id { stop(); return }
        stop()
        AVAudioApplication.requestRecordPermission { ok in
            Task { @MainActor in
                if ok { self.start(item) } else { self.denied = true }
            }
        }
    }

    private func start(_ item: Item) {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try? session.setActive(true)
        let settings: [String: Any] = [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 1]
        recorder = try? AVAudioRecorder(url: Library.voiceURL(item), settings: settings)
        // שלוש שניות וחצי מספיקות ל"סבתא רחל!"
        if recorder?.record(forDuration: 3.5) == true {
            recording = item.id
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 3_600_000_000)
                if self.recording == item.id { self.stop() }
            }
        }
    }

    func stop() {
        recorder?.stop()
        recorder = nil
        recording = nil
    }

    func play(_ item: Item) {
        guard Library.hasVoice(item) else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)
        player = try? AVAudioPlayer(contentsOf: Library.voiceURL(item))
        player?.play()
    }
}
