import CryptoKit
import Foundation
import Observation

/// Turns the save data into 256 letters and numbers, and back.
///
/// The data itself is in the key, so nothing has to be stored anywhere else. It is packed as
/// tightly as possible and then encrypted. Part of the key is a seal that is worked out from
/// the data, so made-up or mistyped keys are noticed.
enum SaveKey {
    static let length = 256
    /// The keys of older versions of the app, which can still be restored.
    private static let olderLength = 128

    private static let secret = "JetSpotter/SaveKey/2/c7Qm2VxR9tLw4ZsK8nHdY3bF"
    private static let alphabet = Array("JSq7Lm0XvTa9KdRw3FzYb6HnGc1PuEs8WkVi4ZoCt5MyBhQ2UjAxNgfIOeDplr")
    // Together 1,520 bits, which is what fits into 256 characters. For 128 characters it is 760.
    private static let sealSize = 8
    private static let dataSize = 182
    private static let olderDataSize = 87

    /// The key for right now.
    static var current: String {
        make(for: .current(), change: SaveKeyChanges.shared.count)
    }

    /// The change is any number. It makes the key different, even if the data is the same.
    static func make(for data: SaveData, change: Int) -> String {
        // Every number, open round and daily challenge always fits, even at the highest numbers.
        var layout = SaveKeyLayout(coder: NumberCoder(), change: change)
        var data = data
        guard layout.run(&data), let bytes = layout.coder.packed(into: dataSize) else {
            fatalError("The save data does not fit into a Save Key")
        }
        return seal(bytes)
    }

    /// Nil if this isn't a real Save Key.
    static func read(_ key: String) -> SaveData? {
        guard let bytes = open(characters(of: key)) else { return nil }
        var layout = SaveKeyLayout(coder: NumberCoder(reading: bytes))
        var data = SaveData()
        guard layout.run(&data), layout.coder.isFinished else { return nil }
        return data
    }

    /// Whether a real key was made by an older version of the app.
    static func isOlder(_ key: String) -> Bool {
        open(characters(of: key)).map { SaveKeyLayout.isOlder(NumberCoder(reading: $0)) } ?? false
    }

    private static func characters(of key: String) -> String { key.filter { !$0.isWhitespace } }

    // MARK: Encryption

    private static func hash(_ purpose: String, _ bytes: [UInt8]) -> [UInt8] {
        let key = SymmetricKey(data: SHA256.hash(data: Data((secret + purpose).utf8)))
        return Array(HMAC<SHA256>.authenticationCode(for: bytes, using: key))
    }

    /// The seal is also what the encryption starts from, so any change to the data changes the whole key.
    private static func encrypt(_ bytes: [UInt8], seal: [UInt8]) -> [UInt8] {
        // Every hash is 32 bytes long.
        let pad = (0...UInt8(bytes.count / 32)).flatMap { hash("pad", seal + [$0]) }
        return zip(bytes, pad).map { $0 ^ $1 }
    }

    private static func seal(_ bytes: [UInt8]) -> String {
        let seal = Array(hash("seal", bytes).prefix(sealSize))
        var number = BigNumber(bytes: seal + encrypt(bytes, seal: seal))
        let digits = (0..<length).map { _ in number.divide(by: alphabet.count) }
        return String(digits.reversed().map { alphabet[$0] })
    }

    private static func open(_ key: String) -> [UInt8]? {
        guard key.count == length || key.count == olderLength else { return nil }
        var number = BigNumber(size: sealSize + (key.count == length ? dataSize : olderDataSize))
        for character in key {
            guard let digit = alphabet.firstIndex(of: character),
                  number.multiply(by: alphabet.count, adding: digit)
            else { return nil }
        }
        let seal = Array(number.bytes.prefix(sealSize))
        let bytes = encrypt(Array(number.bytes.dropFirst(sealSize)), seal: seal)
        return Array(hash("seal", bytes).prefix(sealSize)) == seal ? bytes : nil
    }
}

/// Counts everything the app saves, so doing anything gives a new Save Key.
@Observable
final class SaveKeyChanges {
    static let shared = SaveKeyChanges()

    private(set) var count = Int.random(in: 0..<SaveKeyLayout.changes)

    private init() {
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { SaveKeyChanges.shared.add() }
        }
    }

    func add() {
        count = (count + 1) % SaveKeyLayout.changes
    }
}

// MARK: - What is in a key

/// The order of everything in a key. The same steps write and read it, so they can't get out of sync.
///
/// Changing anything here makes older keys unreadable, unless they get their own steps by version.
/// New modes, places and choices also count as a change.
private struct SaveKeyLayout {
    /// Version 1 added "Allow Image Zoom", and version 2 the language options. Version 3 has
    /// 256 characters, with room for much higher numbers. Version 4 added the Quizzes. The numbers
    /// had to get a bit shorter for that. Version 5 added the Soundboard and its option.
    /// Version 6 added the options for notifications. Version 7 has room for many more questions.
    private static let newestVersion = 7
    static let changes = 64
    /// The longest numbers there is always room for, in binary. That is a bit more than what
    /// developer access allows, so playing on from there still counts.
    private static let countDigits = 54
    private static let countDigitsInVersion3 = 60
    private static let dailyDigits = 17

    private static let jets = Aircraft.jets.map(\.id).sorted()
    private static let turboprops = Aircraft.turboprops.map(\.id).sorted()
    private static let airports = Airport.all.map(\.id).sorted()
    private static let quizzes = Dictionary(uniqueKeysWithValues: QuizMode.allCases.map { ($0, $0.questions.map(\.id).sorted()) })

    /// In each quiz. Up to version 6 they grew together with the other lists.
    private static let quizRoom = 1_024

    private static let maxGrowth = 7
    /// How many times the lists needed more room since this was made.
    private static let growth = (0..<maxGrowth).first {
        jets.count <= room(for: 352, after: $0)
            && turboprops.count <= room(for: 96, after: $0)
            && airports.count <= room(for: 96, after: $0)
    } ?? maxGrowth

    /// A quarter more every time.
    private static func room(for start: Int, after growth: Int) -> Int {
        (0..<growth).reduce(start) { room, _ in room * 5 / 4 }
    }

    var coder: NumberCoder
    var change = 0

    /// The places that keys of this version know.
    private static func places(in version: Int) -> [AppPlace] {
        AppPlace.allCases.filter {
            switch $0.page {
            case .quiz: version >= 4
            case .soundboard: version >= 5
            default: true
            }
        }
    }

    /// The version is always the first number.
    static func isOlder(_ coder: NumberCoder) -> Bool {
        var coder = coder, version = newestVersion
        coder.code(&version, below: 16)
        return version < newestVersion
    }

    /// Returns false if the key is from a version this app doesn't know.
    mutating func run(_ data: inout SaveData) -> Bool {
        var version = Self.newestVersion
        coder.code(&version, below: 16)
        guard version <= Self.newestVersion else { return false }
        coder.code(&change, below: Self.changes)
        var day = data.day - 20_000
        coder.code(&day, below: 8_192)
        data.day = day + 20_000

        run(&data.settings, version: version)
        coder.choose(&data.place, from: Self.places(in: version))
        run(&data.statistics, version: version)
        if version >= 3 { coder.choose(&data.hasFoundMaxPhoto, from: [false, true]) }

        // Lists that grow with an update get more room. The key says how much, so older keys still work.
        var growth = Self.growth
        coder.code(&growth, below: Self.maxGrowth + 1)
        for mode in SaveData.unlimitedModes {
            if UnlimitedCategory.jets.modes.contains(mode) {
                round(&data.aircraft[mode], from: Self.jets, room: Self.room(for: 352, after: growth))
            } else {
                round(&data.aircraft[mode], from: Self.turboprops, room: Self.room(for: 96, after: growth))
            }
        }
        for mode in AirportMode.allCases {
            round(&data.airports[mode], from: Self.airports, room: Self.room(for: 96, after: growth))
        }
        if version >= 4 {
            for mode in QuizMode.allCases {
                let room = version >= 7 ? Self.quizRoom : Self.room(for: 96, after: growth)
                round(&data.quizzes[mode], from: Self.quizzes[mode] ?? [], room: room)
            }
        }
        return true
    }

    private mutating func run(_ settings: inout SaveData.Settings, version: Int) {
        coder.choose(&settings.theme, from: AppTheme.allCases)
        coder.choose(&settings.textSize, from: TextSize.allCases)
        coder.choose(&settings.icon, from: AppIcon.allCases)
        coder.choose(&settings.menuBarPosition, from: MenuBarPosition.allCases)
        coder.choose(&settings.restartsOnLastPage, from: [false, true])
        coder.choose(&settings.unlocksLandscape, from: [false, true])
        coder.choose(&settings.remembersMenuBar, from: [false, true])
        coder.choose(&settings.hidesMenuBar, from: [false, true])
        coder.choose(&settings.playsHaptics, from: [false, true])
        coder.choose(&settings.usesMiles, from: [false, true])
        if version >= 1 { coder.choose(&settings.allowsImageZoom, from: [false, true]) }
        if version >= 2 {
            coder.choose(&settings.language, from: AppLanguage.allCases)
            coder.choose(&settings.translatesManufacturers, from: [false, true])
            coder.choose(&settings.translatesAirlines, from: [false, true])
        }
        if version >= 5 { coder.choose(&settings.mutesSoundboardOnSilent, from: [false, true]) }
        if version >= 6 {
            coder.choose(&settings.enablesNotifications, from: [false, true])
            coder.choose(&settings.notifiesAboutNewChallenges, from: [false, true])
            coder.choose(&settings.warnsBeforeChallengesEnd, from: [false, true])
        }
    }

    private mutating func run(_ statistics: inout Statistics.Summary, version: Int) {
        let counts = SaveData.unlimitedModes.map { \Statistics.Summary.solved[count: $0] }
            + AirportMode.allCases.map { \.airportsSolved[count: $0] }
            + AirportMode.allCases.map { \.airportGuesses[count: $0] }
            + ImpostorMode.allCases.map { \.impostorDone[count: $0] }
            + ImpostorMode.allCases.map { \.impostorSolved[count: $0] }
        if version >= 4 {
            let quizzes = QuizMode.allCases.map { \Statistics.Summary.quizAnswered[count: $0] }
            for number in [\.score] + counts + quizzes {
                coder.code(&statistics[keyPath: number], digits: Self.countDigits)
            }
        } else if version == 3 {
            for number in [\.score] + counts {
                coder.code(&statistics[keyPath: number], digits: Self.countDigitsInVersion3)
            }
        } else {
            coder.code(&statistics.score, digits: 40)
            // They all have as much room as the largest one needed.
            var digits = 0
            coder.code(&digits, below: 27)
            for count in counts { coder.code(&statistics[keyPath: count], digits: digits) }
        }

        for kind in DailyChallenge.Kind.allCases {
            var daily = statistics.daily[of: kind]
            coder.code(&daily.attempted, digits: version >= 3 ? Self.dailyDigits : 14)
            // The others can't be higher than what they are part of.
            coder.code(&daily.completed, below: daily.attempted + 1)
            coder.code(&daily.attemptStreak, below: daily.attempted + 1)
            coder.code(&daily.completionStreak, below: daily.completed + 1)
            coder.choose(&daily.today, from: Statistics.Today.allCases)
            statistics.daily[of: kind] = daily
        }
    }

    /// Saved as the position in the list, since the ids have gaps. New ones always go to the end.
    private mutating func round(_ id: inout Int?, from ids: [Int], room: Int) {
        var index = id.flatMap(ids.firstIndex(of:)) ?? -1
        var isOpen = index >= 0 && index < room
        coder.choose(&isOpen, from: [false, true])
        guard isOpen else {
            id = nil
            return
        }
        coder.code(&index, below: room)
        id = ids.indices.contains(index) ? ids[index] : nil
    }
}

// MARK: - Packing numbers

/// Packs numbers into bytes without wasting any room: a choice out of three takes up exactly that,
/// instead of the two bits it would need by itself.
private struct NumberCoder {
    private var written: [(value: Int, limit: Int)] = []
    private var source: BigNumber?

    init() {}

    init(reading bytes: [UInt8]) {
        source = BigNumber(bytes: bytes)
    }

    /// Whether nothing is left over after reading everything.
    var isFinished: Bool { source?.isZero ?? true }

    /// Writes the value, or replaces it with the one that was read.
    mutating func code(_ value: inout Int, below limit: Int) {
        if source != nil {
            value = source!.divide(by: limit)
        } else {
            value = min(max(value, 0), limit - 1)
            written.append((value, limit))
        }
    }

    /// For a number with up to this many digits in binary.
    mutating func code(_ value: inout Int, digits: Int) {
        // In two halves, since BigNumber can't work with the longest numbers at once.
        value = min(max(value, 0), 1 << digits - 1)
        let half = digits / 2
        var low = value % (1 << half), high = value >> half
        code(&low, below: 1 << half)
        code(&high, below: 1 << (digits - half))
        value = high << half + low
    }

    mutating func choose<Choice: Equatable>(_ choice: inout Choice, from choices: [Choice]) {
        var index = choices.firstIndex(of: choice) ?? 0
        code(&index, below: choices.count)
        choice = choices[index]
    }

    /// Nil if it doesn't fit.
    func packed(into size: Int) -> [UInt8]? {
        var number = BigNumber(size: size)
        // Backwards, because reading starts with what was added last.
        for (value, limit) in written.reversed() {
            guard number.multiply(by: limit, adding: value) else { return nil }
        }
        return number.bytes
    }
}

/// A whole number that is too large for Int. What it is multiplied or divided by can have up to
/// 50 digits in binary.
private struct BigNumber {
    /// The first byte is the largest.
    private(set) var bytes: [UInt8]

    init(bytes: [UInt8]) { self.bytes = bytes }

    init(size: Int) { bytes = Array(repeating: 0, count: size) }

    var isZero: Bool { bytes.allSatisfy { $0 == 0 } }

    /// Returns false if the result has no room.
    mutating func multiply(by factor: Int, adding value: Int) -> Bool {
        var carry = value
        for index in bytes.indices.reversed() {
            carry += Int(bytes[index]) * factor
            bytes[index] = UInt8(carry & 0xFF)
            carry >>= 8
        }
        return carry == 0
    }

    /// Returns the remainder.
    mutating func divide(by divisor: Int) -> Int {
        var remainder = 0
        for index in bytes.indices {
            remainder = remainder << 8 | Int(bytes[index])
            bytes[index] = UInt8(remainder / divisor)
            remainder %= divisor
        }
        return remainder
    }
}
