@preconcurrency import AVFoundation
import Observation

@MainActor
@Observable
final class AudioService {
    private var audioEngine: AVAudioEngine?
    private var isReady = false

    init() {}

    private func ensureReady() {
        #if targetEnvironment(simulator)
        return
        #endif
        guard !isReady else { return }
        isReady = true
        setupEngine()
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification,
            object: nil,
            queue: nil
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.isReady = false
                self?.audioEngine = nil
                self?.setupEngine()
            }
        }
    }

    private func setupEngine() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: .mixWithOthers)
            try AVAudioSession.sharedInstance().setActive(true)
            let engine = AVAudioEngine()
            _ = engine.mainMixerNode
            try engine.start()
            audioEngine = engine
            isReady = true
        } catch {
            print("AudioService: setup failed — \(error)")
            audioEngine = nil
            isReady = false
        }
    }

    func playStart() {
        ensureReady()
        playTone(frequency: 440, duration: 0.15, amplitude: 0.3)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            self.playTone(frequency: 550, duration: 0.12, amplitude: 0.2)
        }
    }

    func playDone() {
        ensureReady()
        // Single warm bell strike — 330 Hz (E4), natural exponential decay, harmonic overtones
        playBell(frequency: 330, duration: 0.75, amplitude: 0.36)
    }

    /// Renders a warm bell/marimba tone: soft attack, exponential decay, fundamental + harmonics.
    /// Sounds like quality hardware feedback — nothing sharp or synthetic.
    private func playBell(frequency: Float, duration: TimeInterval, amplitude: Float) {
        guard let engine = audioEngine else { return }
        let sampleRate: Double = 44100
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }

        buffer.frameLength = frameCount
        let data = buffer.floatChannelData![0]

        let attackFrames = Float(0.008 * sampleRate)   // 8 ms soft attack
        let decayRate: Float = 7.0                     // e^(-7t) → ~5 % at 0.43 s

        for frame in 0..<Int(frameCount) {
            let t = Float(frame) / Float(sampleRate)

            // Smooth attack → natural exponential ring-off
            let attack  = min(Float(frame) / attackFrames, 1.0)
            let decay   = exp(-decayRate * t)
            let env     = attack * decay

            // Fundamental + harmonics → warm body, not a thin sine whistle
            let sig = 1.00 * sin(2 * .pi * frequency        * t)   // fundamental
                    + 0.25 * sin(2 * .pi * frequency * 2.0  * t)   // 2nd harmonic
                    + 0.10 * sin(2 * .pi * frequency * 3.0  * t)   // 3rd harmonic
                    + 0.04 * sin(2 * .pi * frequency * 4.0  * t)   // 4th — bell shimmer

            data[frame] = amplitude * env * sig
        }

        let playerNode = AVAudioPlayerNode()
        engine.attach(playerNode)
        engine.connect(playerNode, to: engine.mainMixerNode, format: buffer.format)
        playerNode.scheduleBuffer(buffer, completionHandler: {
            Task { @MainActor in engine.detach(playerNode) }
        })
        playerNode.play()
    }

    private func playTone(frequency: Float, duration: TimeInterval, amplitude: Float) {
        guard let engine = audioEngine else { return }
        let sampleRate: Double = 44100
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }

        buffer.frameLength = frameCount
        let data = buffer.floatChannelData![0]

        for frame in 0..<Int(frameCount) {
            let t = Float(frame) / Float(sampleRate)
            let envelope = min(1.0, min(t / 0.01, (Float(duration) - t) / 0.02))
            data[frame] = amplitude * envelope * sin(2 * .pi * frequency * t)
        }

        let playerNode = AVAudioPlayerNode()
        engine.attach(playerNode)
        engine.connect(playerNode, to: engine.mainMixerNode, format: buffer.format)
        playerNode.scheduleBuffer(buffer, completionHandler: {
            Task { @MainActor in engine.detach(playerNode) }
        })
        playerNode.play()
    }
}
