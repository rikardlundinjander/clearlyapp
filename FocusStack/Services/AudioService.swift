@preconcurrency import AVFoundation
import Observation

@MainActor
@Observable
final class AudioService {
    private var audioEngine = AVAudioEngine()
    private var mainMixer: AVAudioMixerNode { audioEngine.mainMixerNode }

    init() {
        prepare()
    }

    private func prepare() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            try audioEngine.start()
        } catch {
            print("AudioService: setup failed — \(error)")
        }
    }

    func playStart() {
        playTone(frequency: 440, duration: 0.15, amplitude: 0.3)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            self.playTone(frequency: 550, duration: 0.12, amplitude: 0.2)
        }
    }

    func playDone() {
        playTone(frequency: 523, duration: 0.1, amplitude: 0.4)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            self.playTone(frequency: 659, duration: 0.1, amplitude: 0.4)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            self.playTone(frequency: 784, duration: 0.25, amplitude: 0.5)
        }
    }

    private func playTone(frequency: Float, duration: TimeInterval, amplitude: Float) {
        let sampleRate: Double = 44100
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(
            pcmFormat: AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!,
            frameCapacity: frameCount
        ) else { return }

        buffer.frameLength = frameCount
        let data = buffer.floatChannelData![0]

        for frame in 0..<Int(frameCount) {
            let t = Float(frame) / Float(sampleRate)
            let envelope = min(1.0, min(t / 0.01, (Float(duration) - t) / 0.02))
            data[frame] = amplitude * envelope * sin(2 * .pi * frequency * t)
        }

        let playerNode = AVAudioPlayerNode()
        audioEngine.attach(playerNode)
        audioEngine.connect(playerNode, to: mainMixer, format: buffer.format)
        playerNode.scheduleBuffer(buffer, completionHandler: {
            Task { @MainActor in
                self.audioEngine.detach(playerNode)
            }
        })
        playerNode.play()
    }
}
