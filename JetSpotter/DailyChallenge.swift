import Foundation

/// One of the two challenges of a day. Days start at midnight UTC, so every device is on the same one.
///
/// The aircraft is worked out from the day alone, with fixed math instead of Swift's own
/// shuffling (which may change between iOS versions). Every device with the same aircraft list
/// gets the same result, without the internet.
struct DailyChallenge: Codable, Hashable {
    enum Kind: String, Codable, CaseIterable, Identifiable {
        case jets, turboprops

        var id: Self { self }

        var title: String {
            switch self {
            case .jets: "Daily Challenge - Jet Airliner".translated
            case .turboprops: "Daily Challenge - Turboprop".translated
            }
        }

        var details: String {
            switch self {
            case .jets: "Play today's daily challenge for Jet Airliners".translated
            case .turboprops: "Play today's daily challenge for Turboprops".translated
            }
        }

        var aircraft: [Aircraft] {
            switch self {
            case .jets: Aircraft.jets
            case .turboprops: Aircraft.turboprops
            }
        }
    }

    private static let secondsPerDay = 86_400.0
    /// The aircraft added last, by their first id, and the day they join (December 25, 2026).
    /// Starting at a midnight keeps the challenge of the day before the same with and without the update.
    /// When adding more, change both to the new ones.
    private static let latestAddition = (firstID: 401, day: 20_812)

    let kind: Kind
    /// Days since January 1, 1970, UTC.
    let day: Int

    static var today: Int { day(at: .now) }

    static func day(at date: Date) -> Int {
        Int((date.timeIntervalSince1970 / secondsPerDay).rounded(.down))
    }

    /// When the challenges of a day are over and the next ones start.
    static func end(of day: Int) -> Date {
        Date(timeIntervalSince1970: Double(day + 1) * secondsPerDay)
    }

    /// The aircraft to guess. All of them come up once, in random order, before any repeats.
    /// Jets and turboprops each have their own way of working out that order.
    func aircraft(in list: [Aircraft]) -> Aircraft {
        let sorted = pool(from: list)
        let (round, position) = day.quotientAndRemainder(dividingBy: sorted.count)
        return switch kind {
        case .jets: Self.shuffled(sorted, round: round)[position]
        case .turboprops: Self.ranked(sorted, round: round)[position]
        }
    }

    /// A random other aircraft for the button, so its photo doesn't give away the answer.
    func buttonAircraft(in list: [Aircraft]) -> Aircraft {
        let answer = aircraft(in: list)
        let others = pool(from: list)
            .filter { $0.manufacturer != answer.manufacturer || $0.variant != answer.variant }
        let seed: UInt64 = switch kind {
        case .jets: 0xB077_0000_0000
        case .turboprops: 0xB078_0000_0000
        }
        var random = FixedRandom(seed: UInt64(day) &+ seed)
        return others[random.next(below: others.count)]
    }

    /// The aircraft that take part on this day, always in the same order.
    private func pool(from list: [Aircraft]) -> [Aircraft] {
        list
            .filter { $0.id < Self.latestAddition.firstID || day >= Self.latestAddition.day }
            .sorted { $0.id < $1.id }
    }

    // MARK: Jet order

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

    // MARK: Turboprop order

    /// Every round, each turboprop draws a number from the round and its own id,
    /// and they come up from the lowest number to the highest.
    private static func ranked(_ list: [Aircraft], round: Int) -> [Aircraft] {
        var result = rankedOnce(list, round: round)
        // The same rule as for the jets: no two days in a row match.
        if round > 0, result.count > 2, rankedOnce(list, round: round - 1).last?.id == result[0].id {
            result.swapAt(0, 1)
        }
        return result
    }

    private static func rankedOnce(_ list: [Aircraft], round: Int) -> [Aircraft] {
        list
            .map { aircraft in
                var random = FixedRandom(seed: 0x7B0B_0000_0000 &+ UInt64(round) << 16 &+ UInt64(aircraft.id))
                return (aircraft: aircraft, number: random.next(below: .max))
            }
            .sorted { ($0.number, $0.aircraft.id) < ($1.number, $1.aircraft.id) }
            .map(\.aircraft)
    }
}

extension DailyChallenge {
    /// Challenges saved before there were turboprops have no kind.
    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        kind = try values.decodeIfPresent(Kind.self, forKey: .kind) ?? .jets
        day = try values.decode(Int.self, forKey: .day)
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
