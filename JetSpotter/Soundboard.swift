import AVFoundation

/// The buttons on the Soundboard, in order. The names are also the names of the files in Sounds.
nonisolated enum SoundboardSound: String, CaseIterable, Identifiable {
    case pullUp = "Whoop Whoop Pull Up"
    case stall = "Stall Alarm"
    case bankAngle = "Bank Angle"
    case cabinAltitude = "Cabin Altitude"
    case overspeed = "Overspeed"
    case airbusMasterWarn = "Airbus Master Warn"
    case tcasTraffic = "TCAS Traffic"
    case tcasClimb = "TCAS Climb"
    case tcasDescend = "TCAS Descend"
    case runwayTooShort = "Runway Too Short"
    case sinkRate = "Sink Rate"
    case windshear = "Windshear"
    case mdMasterWarn = "MD Master Warn"
    case fireLeftEngine = "Fire Left Engine"
    case fireRightEngine = "Fire Right Engine"
    case engine1Fire = "Engine 1 Fire"
    case engine2Fire = "Engine 2 Fire"
    case engine3Fire = "Engine 3 Fire"
    case airbusAutopilot = "Airbus Autopilot"
    case boeingAutopilot = "Boeing Autopilot"
    case tooLowTerrain = "Too Low Terrain"
    case terrainPullUp = "Terrain Terrain Pull Up"
    case boeingMasterWarn = "Boeing Master Warn"
    case mdAutopilot = "MD Autopilot"

    var id: Self { self }

    @MainActor var title: String { rawValue.translated }

    /// The number on its button, starting at 1.
    var number: Int { Self.allCases.firstIndex(of: self)! + 1 }

    var file: URL? { Bundle.main.url(forResource: rawValue, withExtension: "m4a") }
}

/// Plays the sounds, one at a time. Every press stops the sound before it, and pressing the same button starts it again.
/// It works in the background, since waking up the speaker can take a moment and would freeze the page.
actor Soundboard {
    static let muteKey = "mutesSoundboardOnSilent"
    static let shared = Soundboard()

    @MainActor static var title: String { "Soundboard".translated }
    @MainActor static var details: String { "Your toolbox for plane sound effects".translated }

    /// Read only once, so a sound starts right when its button is pressed.
    private var files: [SoundboardSound: Data] = [:]
    /// The latest sound. It would stop if nothing held on to it.
    private(set) var player: AVAudioPlayer?
    /// Plays without a sound while the page is open, so the speaker stays awake between presses.
    private var silentPlayer: AVAudioPlayer?

    private init() {}

    /// Music from other apps keeps playing either way.
    func prepare(mutesOnSilent: Bool) {
        let session = AVAudioSession.sharedInstance()
        if mutesOnSilent {
            try? session.setCategory(.ambient)
        } else {
            try? session.setCategory(.playback, options: .mixWithOthers)
        }
        try? session.setActive(true)
        for sound in SoundboardSound.allCases where files[sound] == nil {
            files[sound] = sound.file.flatMap { try? Data(contentsOf: $0) }
        }
        if silentPlayer == nil {
            silentPlayer = files[.stall].flatMap { try? AVAudioPlayer(data: $0) }
            silentPlayer?.volume = 0
            silentPlayer?.numberOfLoops = -1
        }
        silentPlayer?.play()
    }

    /// For when the page closes. A sound that is still playing finishes.
    func rest() {
        silentPlayer?.pause()
    }

    func play(_ sound: SoundboardSound) {
        player?.stop()
        player = files[sound].flatMap { try? AVAudioPlayer(data: $0) }
        guard let player else { return }
        if !player.play() {
            // Something like a phone call ended the session.
            try? AVAudioSession.sharedInstance().setActive(true)
            player.play()
        }
    }
}
