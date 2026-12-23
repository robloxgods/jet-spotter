import Foundation

/// The challenge of one day. Days start at midnight UTC, so every device is on the same one.
///
/// The aircraft is worked out from the day alone, with fixed math instead of Swift's own
/// shuffling (which may change between iOS versions). Every device with the same aircraft list
/// gets the same result, without the internet.
struct DailyChallenge: Codable, Hashable {
    private static let secondsPerDay = 86_400.0

    /// Days since January 1, 1970, UTC.
    let day: Int

    init(day: Int) {
        self.day = day
    }

    init(date: Date) {
        day = Int((date.timeIntervalSince1970 / Self.secondsPerDay).rounded(.down))
    }

    static var today: DailyChallenge { DailyChallenge(date: .now) }

    /// When the next challenge starts.
    var end: Date {
        Date(timeIntervalSince1970: Double(day + 1) * Self.secondsPerDay)
    }

    /// The aircraft to guess. All of them come up once, in random order, before any repeats.
    func aircraft(in list: [Aircraft]) -> Aircraft {
        let sorted = list.sorted { $0.id < $1.id }
        let (round, position) = day.quotientAndRemainder(dividingBy: sorted.count)
        return Self.shuffled(sorted, round: round)[position]
    }

    /// A random other aircraft for the button, so its photo doesn't give away the answer.
    func buttonAircraft(in list: [Aircraft]) -> Aircraft {
        let answer = aircraft(in: list)
        let others = list
            .filter { $0.manufacturer != answer.manufacturer || $0.variant != answer.variant }
            .sorted { $0.id < $1.id }
        var random = FixedRandom(seed: UInt64(day) &+ 0xB077_0000_0000)
        return others[random.next(below: others.count)]
    }

    private static func shuffled(_ list: [Aircraft], round: Int) -> [Aircraft] {
        var result = shuffledOnce(list, round: round)
        // The last aircraft of one round never opens the next, so no two days in a row match.
        if round > 0, result.count > 2, shuffledOnce(list, round: round - 1).last?.id == result[0].id {
            result.swapAt(0, 1)
        }
        return result
    }

    private static func shuffledOnce(_ list: [Aircraft], round: Int) -> [Aircraft] {
        var random = FixedRandom(seed: UInt64(round) &+ 0xDA11_0000_0000)
        var result = list
        for index in result.indices.dropFirst().reversed() {
            result.swapAt(index, random.next(below: index + 1))
        }
        return result
    }
}

/// SplitMix64: random-looking numbers that are always the same for the same seed.
private struct FixedRandom {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next(below limit: Int) -> Int {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        value ^= value >> 31
        return Int(value % UInt64(limit))
    }
}
