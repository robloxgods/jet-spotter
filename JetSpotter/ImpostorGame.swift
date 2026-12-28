import Foundation
import Observation

/// Impostor Spot in one mode: two photos of the same type of plane and one of a lookalike.
/// The round is saved after every change, so it is still there after leaving the page or closing the app.
@MainActor @Observable
final class ImpostorGame {
    struct Round {
        /// In the order they are shown.
        let planes: [Aircraft]
        let impostor: Aircraft

        /// One of the two that are not the impostor.
        var other: Aircraft { planes.first { $0.id != impostor.id } ?? impostor }
    }

    /// Everything needed to continue a round later. Aircraft are saved by id.
    private struct SavedRound: Codable {
        let planes: [Int]
        let impostor: Int
        let picked: Int?
        let recentPhotos: [Int]
        let recentTypes: [String]
    }

    static let points = 5
    /// How long photos and types are kept from coming up again.
    private static let photoMemory = 45
    private static let typeMemory = 10

    private static var sessions: [ImpostorMode: ImpostorGame] = [:]

    let mode: ImpostorMode
    private(set) var round: Round
    /// The photo that was tapped, or nil if this round isn't answered yet.
    private(set) var picked: Aircraft?

    private let defaults: UserDefaults
    private let statistics: Statistics
    private let photos: [String: [Aircraft]]
    private let lookalikes: [String: Set<String>]
    /// The latest ones are at the end.
    private var recentPhotos: [Int] = []
    private var recentTypes: [String] = []

    /// The open game of a mode, continued from where it was left.
    static func session(for mode: ImpostorMode) -> ImpostorGame {
        if let game = sessions[mode] { return game }
        let game = ImpostorGame(mode: mode)
        sessions[mode] = game
        return game
    }

    /// Call this after replacing the saved rounds.
    static func closeSessions() {
        sessions = [:]
    }

    init(mode: ImpostorMode, defaults: UserDefaults = .standard, statistics: Statistics = .shared) {
        self.mode = mode
        self.defaults = defaults
        self.statistics = statistics
        photos = Dictionary(grouping: mode.aircraft, by: \.impostorType)
        lookalikes = mode.lookalikes
        round = Round(planes: [], impostor: mode.aircraft[0])
        if !restore() { startRound() }
    }

    var isAnswered: Bool { picked != nil }
    var isCorrect: Bool { picked?.id == round.impostor.id }

    func pick(_ plane: Aircraft) {
        guard !isAnswered else { return }
        picked = plane
        statistics.recordRound(in: mode, isCorrect: isCorrect)
        save()
    }

    func nextRound() {
        guard isAnswered else { return }
        startRound()
    }

    // MARK: Making a round

    private func startRound() {
        let type = pickType()
        let others = (lookalikes[type] ?? []).filter { photos[$0] != nil }
        let pair = pickPhotos(2, of: type)
        // The type of the last few impostors doesn't come up again either, if there is a choice.
        let fresh = others.filter { !recentTypes.suffix(4).contains($0) }
        let impostor = pickPhotos(1, of: (fresh.isEmpty ? others : fresh).randomElement()!)[0]

        round = Round(planes: (pair + [impostor]).shuffled(), impostor: impostor)
        picked = nil
        recentTypes = Array((recentTypes + [impostor.impostorType, type]).suffix(Self.typeMemory))
        recentPhotos = Array((recentPhotos + round.planes.map(\.id)).suffix(Self.photoMemory))
        save()
    }

    /// The type that is shown twice. All types are equally likely, so the ones with many photos don't take over.
    private func pickType() -> String {
        let types = lookalikes.keys.filter { photos[$0, default: []].count >= 2 }
        let fresh = types.filter { !recentTypes.contains($0) }
        let choices = fresh.isEmpty ? types : fresh
        guard mode == .mixed else { return choices.randomElement()! }
        // There are more types of jets, so without this, turboprops would be rare in Mixed.
        let kind = [true, false].randomElement()!
        let ofKind = choices.filter { (photos[$0]?.first?.type == "Jet") == kind }
        return (ofKind.isEmpty ? choices : ofKind).randomElement()!
    }

    /// Photos that weren't shown lately come first, and after those the ones from the longest ago.
    private func pickPhotos(_ count: Int, of type: String) -> [Aircraft] {
        let shuffled = photos[type, default: []].shuffled()
        let age = { (plane: Aircraft) in self.recentPhotos.lastIndex(of: plane.id) ?? -1 }
        return Array(shuffled.sorted { age($0) < age($1) }.prefix(count))
    }

    // MARK: Saving

    private var saveKey: String { "round.impostor.\(mode.rawValue)" }

    private func save() {
        let saved = SavedRound(
            planes: round.planes.map(\.id),
            impostor: round.impostor.id,
            picked: picked?.id,
            recentPhotos: recentPhotos,
            recentTypes: recentTypes
        )
        defaults.set(try? JSONEncoder().encode(saved), forKey: saveKey)
    }

    /// Returns false if there is no saved round, or one of its photos is no longer used.
    private func restore() -> Bool {
        guard let data = defaults.data(forKey: saveKey),
              let saved = try? JSONDecoder().decode(SavedRound.self, from: data)
        else { return false }
        let byID = Dictionary(uniqueKeysWithValues: photos.values.joined().map { ($0.id, $0) })
        let planes = saved.planes.compactMap { byID[$0] }
        guard planes.count == 3, let impostor = planes.first(where: { $0.id == saved.impostor }) else { return false }
        round = Round(planes: planes, impostor: impostor)
        picked = planes.first { $0.id == saved.picked }
        recentPhotos = saved.recentPhotos
        recentTypes = saved.recentTypes
        return true
    }
}
