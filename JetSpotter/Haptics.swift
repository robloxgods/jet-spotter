import CoreHaptics
import UIKit

/// What the phone can be felt doing.
enum Haptic {
    /// Any normal button.
    case press
    /// Picking something from a menu.
    case selection
    case win, loss
    /// A guess that isn't the answer yet.
    case nothingCorrect, somethingCorrect
    case nextAircraft
    case noConnection
}

/// Plays haptics if "Vibrations & Haptics" is on. It is off until someone turns it on.
enum Haptics {
    static let storageKey = "haptics"

    private static var engine: CHHapticEngine?

    static func play(_ haptic: Haptic) {
        guard UserDefaults.standard.bool(forKey: storageKey) else { return }
        switch haptic {
        case .press: UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .selection: UISelectionFeedbackGenerator().selectionChanged()
        // Three taps that get stronger, then a bright buzz.
        case .win:
            play([
                .tap(at: 0, strength: 0.5, sharpness: 0.5),
                .tap(at: 0.11, strength: 0.75, sharpness: 0.7),
                .tap(at: 0.22, strength: 1, sharpness: 0.9),
                .buzz(at: 0.32, for: 0.35, strength: 0.8, sharpness: 0.7),
            ])
        // A long, low buzz that sinks away.
        case .loss:
            play([
                .buzz(at: 0, for: 0.3, strength: 1, sharpness: 0.2),
                .buzz(at: 0.34, for: 0.3, strength: 0.65, sharpness: 0.1),
                .buzz(at: 0.68, for: 0.35, strength: 0.35, sharpness: 0),
            ])
        // Two dull thuds.
        case .nothingCorrect:
            play([
                .tap(at: 0, strength: 0.9, sharpness: 0.1),
                .tap(at: 0.14, strength: 0.9, sharpness: 0.1),
            ])
        // One thud and a crisp tap.
        case .somethingCorrect:
            play([
                .tap(at: 0, strength: 0.5, sharpness: 0.2),
                .tap(at: 0.12, strength: 0.9, sharpness: 0.9),
            ])
        // A short swoosh.
        case .nextAircraft:
            play([
                .buzz(at: 0, for: 0.12, strength: 0.35, sharpness: 0.3),
                .tap(at: 0.14, strength: 0.7, sharpness: 0.6),
            ])
        case .noConnection: UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
    }

    private static func play(_ events: [CHHapticEvent]) {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            let engine = try engine ?? makeEngine()
            self.engine = engine
            // Does nothing if it is still running from the last time.
            try engine.start()
            try engine.makePlayer(with: CHHapticPattern(events: events, parameters: [])).start(atTime: CHHapticTimeImmediate)
        } catch {
            // iOS can take the engine away, so the next haptic makes a new one.
            engine = nil
        }
    }

    private static func makeEngine() throws -> CHHapticEngine {
        let engine = try CHHapticEngine()
        engine.playsHapticsOnly = true
        engine.isAutoShutdownEnabled = true
        return engine
    }
}

private extension CHHapticEvent {
    static func tap(at time: TimeInterval, strength: Float, sharpness: Float) -> CHHapticEvent {
        CHHapticEvent(eventType: .hapticTransient, parameters: values(strength, sharpness), relativeTime: time)
    }

    static func buzz(at time: TimeInterval, for duration: TimeInterval, strength: Float, sharpness: Float) -> CHHapticEvent {
        CHHapticEvent(eventType: .hapticContinuous, parameters: values(strength, sharpness), relativeTime: time, duration: duration)
    }

    private static func values(_ strength: Float, _ sharpness: Float) -> [CHHapticEventParameter] {
        [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: strength),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
        ]
    }
}
