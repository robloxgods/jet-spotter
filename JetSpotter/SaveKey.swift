import CryptoKit
import Foundation
import Observation

/// Turns the save data into 64 letters and numbers, and back.
///
/// The data itself is in the key, so nothing has to be stored anywhere else. It is packed as
/// tightly as possible and then encrypted. Part of the key is a seal that is worked out from
/// the data, so made-up or mistyped keys are noticed.
enum SaveKey {
    static let length = 64

    private static let secret = "JetSpotter/SaveKey/1/c7Qm2VxR9tLw4ZsK8nHdY3bF"
    private static let alphabet = Array("JSq7Lm0XvTa9KdRw3FzYb6HnGc1PuEs8WkVi4ZoCt5MyBhQ2UjAxNgfIOeDplr")
    /// Together 376 bits, which is what fits into 64 characters.
    private static let sealSize = 5
    private static let dataSize = 42

    /// The key for right now.
    static var current: String {
        make(for: .current(), change: SaveKeyChanges.shared.count)
    }

    /// The change is any number. It makes the key different, even if the data is the same.
    static func make(for data: SaveData, change: Int) -> String {
        // Everything normally fits. With many thousands of puzzles, the open rounds are left out
        // first, and after that large numbers are rounded.
        for rounds in stride(from: SaveKeyLayout.maxRounds, through: 0, by: -1) {
            if let bytes = pack(data, change, rounds: rounds, precision: SaveKeyLayout.fullPrecision) { return seal(bytes) }
        }
        for precision in stride(from: SaveKeyLayout.fullPrecision - 1, through: 0, by: -1) {
            if let bytes = pack(data, change, rounds: 0, precision: precision) { return seal(bytes) }
        }
        fatalError("The save data does not fit into a Save Key")
    }

    /// Nil if this isn't a real Save Key.
    static func read(_ key: String) -> SaveData? {
        guard let bytes = open(key.filter { !$0.isWhitespace }) else { return nil }
        var layout = SaveKeyLayout(coder: NumberCoder(reading: bytes))
        var data = SaveData()
        guard layout.run(&data), layout.coder.isFinished else { return nil }
        return data
    }

    private static func pack(_ data: SaveData, _ change: Int, rounds: Int, precision: Int) -> [UInt8]? {
        var layout = SaveKeyLayout(coder: NumberCoder(), change: change, rounds: rounds, precision: precision)
        var data = data
        guard layout.run(&data) else { return nil }
        return layout.coder.packed(into: dataSize)
    }

    // MARK: Encryption

    private static func hash(_ purpose: String, _ bytes: [UInt8]) -> [UInt8] {
        let key = SymmetricKey(data: SHA256.hash(data: Data((secret + purpose).utf8)))
        return Array(HMAC<SHA256>.authenticationCode(for: bytes, using: key))
    }

    /// The seal is also what the encryption starts from, so any change to the data changes the whole key.
    private static func encrypt(_ bytes: [UInt8], seal: [UInt8]) -> [UInt8] {
        let pad = hash("pad", seal + [0]) + hash("pad", seal + [1])
        return zip(bytes, pad).map { $0 ^ $1 }
    }

    private static func seal(_ bytes: [UInt8]) -> String {
        let seal = Array(hash("seal", bytes).prefix(sealSize))
        var number = BigNumber(bytes: seal + encrypt(bytes, seal: seal))
        let digits = (0..<length).map { _ in number.divide(by: alphabet.count) }
        return String(digits.reversed().map { alphabet[$0] })
    }

    private static func open(_ key: String) -> [UInt8]? {
        guard key.count == length else { return nil }
        var number = BigNumber(size: sealSize + dataSize)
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
///
/// Version 0 is from before Impostor Spot. New keys are always made in the newest version.
private struct SaveKeyLayout {
    private static let newestVersion = 1
    static let changes = 64
    static let maxRounds = SaveData.unlimitedModes.count + AirportMode.allCases.count
    static let fullPrecision = 19

    private static let jets = Aircraft.jets.map(\.id).sorted()
    private static let turboprops = Aircraft.turboprops.map(\.id).sorted()
    private static let airports = Airport.all.map(\.id).sorted()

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
    /// How many open rounds there is room for.
    var rounds = 0
    /// How many digits large numbers keep, in binary.
    var precision = fullPrecision

    /// Returns false if the key is from a version this app doesn't know.
    mutating func run(_ data: inout SaveData) -> Bool {
        var version = Self.newestVersion
        coder.code(&version, below: 4)
        guard version <= Self.newestVersion else { return false }
        coder.code(&change, below: Self.changes)
        var isRounded = precision < Self.fullPrecision
        coder.choose(&isRounded, from: [false, true])
        if isRounded { coder.code(&precision, below: Self.fullPrecision) }
        var day = data.day - 20_000
        coder.code(&day, below: 8_192)
        data.day = day + 20_000

        run(&data.settings)
        // The first version had 16 places.
        coder.choose(&data.place, from: version == 0 ? Array(AppPlace.allCases.prefix(16)) : AppPlace.allCases)
        run(&data.statistics, impostorModes: version == 0 ? [] : ImpostorMode.allCases)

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
        return true
    }

    private mutating func run(_ settings: inout SaveData.Settings) {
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
    }

    private mutating func run(_ statistics: inout Statistics.Summary, impostorModes: [ImpostorMode]) {
        // The rating is never rounded.
        coder.code(&statistics.score, maxDigits: 27, precision: 27)
        let modes = SaveData.unlimitedModes, airportModes = AirportMode.allCases, kinds = DailyChallenge.Kind.allCases
        var counts = modes.map { statistics.solved[$0] ?? 0 }
            + airportModes.map { statistics.airportsSolved[$0] ?? 0 }
            + kinds.map { statistics.daily[$0]?.attempted ?? 0 }
            + impostorModes.map { statistics.impostorDone[$0] ?? 0 }
        run(&counts)
        var rest = counts[...]
        for mode in modes { statistics.solved[mode] = rest.removeFirst() }
        for mode in airportModes {
            statistics.airportsSolved[mode] = rest.removeFirst()
            coder.code(&statistics.airportGuesses[mode, default: 0], maxDigits: Self.fullPrecision + 1, precision: precision)
        }
        for kind in kinds {
            var daily = statistics.daily[kind] ?? .init()
            daily.attempted = rest.removeFirst()
            // The others can't be higher than what they are part of.
            coder.code(&daily.completed, below: daily.attempted + 1)
            coder.code(&daily.attemptStreak, below: daily.attempted + 1)
            coder.code(&daily.completionStreak, below: daily.completed + 1)
            coder.choose(&daily.today, from: Statistics.Today.allCases)
            statistics.daily[kind] = daily
        }
        for mode in impostorModes {
            let done = rest.removeFirst()
            statistics.impostorDone[mode] = done
            coder.code(&statistics.impostorSolved[mode, default: 0], below: done + 1)
        }
    }

    /// Several numbers, after the largest of them. If they are all about as large, it is shortest to
    /// save each as one of the numbers up to the largest. Otherwise each gets its own length.
    private mutating func run(_ counts: inout [Int]) {
        var largest = counts.max() ?? 0
        coder.code(&largest, maxDigits: Self.fullPrecision + 1, precision: precision)
        let maxDigits = NumberCoder.digits(of: largest)
        let evenSize = Double(counts.count) * log2(Double(largest + 1))
        let ownSize = counts.reduce(0) { $0 + log2(Double(maxDigits + 1)) + Double(max(NumberCoder.digits(of: $1) - 1, 0)) }
        var isEven = precision == Self.fullPrecision && evenSize <= ownSize
        coder.choose(&isEven, from: [false, true])
        for index in counts.indices {
            if isEven {
                coder.code(&counts[index], below: largest + 1)
            } else {
                coder.code(&counts[index], maxDigits: maxDigits, precision: precision)
            }
        }
    }

    /// Saved as the position in the list, since the ids have gaps. New ones always go to the end.
    private mutating func round(_ id: inout Int?, from ids: [Int], room: Int) {
        var index = id.flatMap(ids.firstIndex(of:)) ?? -1
        var isOpen = index >= 0 && index < room && rounds > 0
        coder.choose(&isOpen, from: [false, true])
        guard isOpen else {
            id = nil
            return
        }
        rounds -= 1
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

    mutating func choose<Choice: Equatable>(_ choice: inout Choice, from choices: [Choice]) {
        var index = choices.firstIndex(of: choice) ?? 0
        code(&index, below: choices.count)
        choice = choices[index]
    }

    /// For numbers without a known limit. Small ones take up less room.
    mutating func code(_ value: inout Int, maxDigits: Int, precision: Int) {
        value = min(max(value, 0), 1 << maxDigits - 1)
        var digits = Self.digits(of: value)
        code(&digits, below: maxDigits + 1)
        guard digits > 1 else {
            value = digits
            return
        }
        // The first digit is always a one.
        let kept = min(digits - 1, precision)
        let dropped = digits - 1 - kept
        var rest = value >> dropped & (1 << kept - 1)
        code(&rest, below: 1 << kept)
        value = (1 << kept | rest) << dropped
    }

    /// In binary.
    static func digits(of value: Int) -> Int { Int.bitWidth - value.leadingZeroBitCount }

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

/// A whole number that is too large for Int.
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
