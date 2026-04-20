import CoreHaptics
import Observation

@MainActor
@Observable
final class HapticsService {
    private var engine: CHHapticEngine?

    init() {
        prepare()
    }

    private func prepare() {
        #if targetEnvironment(simulator)
        return
        #endif
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            engine = try CHHapticEngine()
            engine?.stoppedHandler = { [weak self] _ in
                Task { @MainActor in self?.prepare() }
            }
            engine?.resetHandler = { [weak self] in
                Task { @MainActor in
                    do { try self?.engine?.start() }
                    catch { print("HapticsService: reset failed — \(error)") }
                }
            }
            try engine?.start()
        } catch {
            print("HapticsService: failed to start engine — \(error)")
        }
    }

    func playStart() {
        play(pattern: startPattern())
    }

    func playDone() {
        play(pattern: donePattern())
    }

    func playReminder() {
        play(pattern: reminderPattern())
    }

    private func play(pattern: CHHapticPattern?) {
        guard let engine, let pattern else { return }
        do {
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: 0)
        } catch {
            print("HapticsService: playback error — \(error)")
        }
    }

    // MARK: Patterns

    private func startPattern() -> CHHapticPattern? {
        let events = [
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.4)
            ], relativeTime: 0),
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.4),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)
            ], relativeTime: 0.1)
        ]
        return try? CHHapticPattern(events: events, parameters: [])
    }

    private func donePattern() -> CHHapticPattern? {
        let events = [
            CHHapticEvent(eventType: .hapticContinuous, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
            ], relativeTime: 0, duration: 0.3),
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
            ], relativeTime: 0.35)
        ]
        return try? CHHapticPattern(events: events, parameters: [])
    }

    private func reminderPattern() -> CHHapticPattern? {
        let events = [
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6)
            ], relativeTime: 0),
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6)
            ], relativeTime: 0.15)
        ]
        return try? CHHapticPattern(events: events, parameters: [])
    }
}
