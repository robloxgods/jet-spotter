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

    /// The one of the chosen aircraft for Whoop Whoop Pull Up.
    var file: URL? { self == .pullUp ? PullUpAircraft.chosen.file : Bundle.main.url(forResource: rawValue, withExtension: "m4a") }
}

/// The aircraft that Whoop Whoop Pull Up can come from, in the order of its menu.
nonisolated enum PullUpAircraft: String, CaseIterable, Identifiable {
    case boeing727 = "Boeing 727"
    case boeing737 = "Boeing 737"
    case boeing747 = "Boeing 747"
    case concorde = "Concorde"
    case a300 = "A300"
    case a330 = "A330"
    case dc10 = "DC-10"
    case md11 = "MD-11"
    case l1011 = "L-1011 TriStar"

    /// Only on this device, and not a part of the Save Key.
    static let storageKey = "pullUpAircraft"
    static let standard = boeing747

    static var chosen: Self {
        UserDefaults.standard.string(forKey: storageKey).flatMap(Self.init) ?? standard
    }

    var id: Self { self }

    var file: URL? {
        let name = self == .boeing747 ? SoundboardSound.pullUp.rawValue : "Pull Up \(rawValue)"
        return Bundle.main.url(forResource: name, withExtension: "m4a")
    }
}

/// Plays the sounds, one at a time. Every press stops the sound before it, and pressing the same button starts it again.
/// It works in the background, since waking up the speaker can take a moment and would freeze the page.
actor Soundboard {
    /// On until the player turns it off.
    static let muteKey = "mutesSoundboardOnSilent"
    /// Missing until the player closes the disclaimer, also for players of versions that didn't have it.
    static let disclaimerKey = "hasSeenSoundboardDisclaimer"
    static let shared = Soundboard()

    @MainActor static var title: String { "Soundboard".translated }
    @MainActor static var details: String { "Your toolbox for plane sound effects".translated }

    /// Read only once, so a sound starts right when its button is pressed.
    private var files: [URL: Data] = [:]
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
        let all = SoundboardSound.allCases.compactMap(\.file) + PullUpAircraft.allCases.compactMap(\.file)
        for file in all where files[file] == nil {
            files[file] = try? Data(contentsOf: file)
        }
        if silentPlayer == nil {
            silentPlayer = data(of: .stall).flatMap { try? AVAudioPlayer(data: $0) }
            silentPlayer?.volume = 0
            silentPlayer?.numberOfLoops = -1
        }
        silentPlayer?.play()
    }

    /// For when the page closes. A sound that is still playing finishes.
    func rest() {
        silentPlayer?.pause()
    }

    private func data(of sound: SoundboardSound) -> Data? {
        sound.file.flatMap { files[$0] }
    }

    func play(_ sound: SoundboardSound) {
        player?.stop()
        player = data(of: sound).flatMap { try? AVAudioPlayer(data: $0) }
        guard let player else { return }
        if !player.play() {
            // Something like a phone call ended the session.
            try? AVAudioSession.sharedInstance().setActive(true)
            player.play()
        }
    }
}
