import Foundation

/// The things to guess. Each mode uses some of them.
enum GuessField: String, CaseIterable, Codable, Identifiable, Sendable {
    case manufacturer = "Manufacturer"
    case variant = "Variant"
    case subvariant = "Sub-Variant"
    case airline = "Airline"

    /// Shown for aircraft without an airline (mostly test planes) or without sub-variants.
    static let none = "None"

    var id: Self { self }

    var title: String { rawValue.translated }

    /// One of the answers in the language of the app. Aircraft names are the same in every language.
    func title(of answer: String) -> String {
        if answer == Self.none { return answer.translated }
        return switch self {
        case .manufacturer: answer.manufacturerName
        case .variant, .subvariant: answer.leftToRight
        case .airline: answer.airlineName
        }
    }

    /// The right answer for an aircraft, or nil if its variant has no sub-variants.
    /// Look-alikes share one answer, such as "-100/-200/SR" for the 747.
    func answer(for aircraft: Aircraft) -> String? {
        switch self {
        case .manufacturer:
            aircraft.manufacturer
        case .variant:
            Self.grouped(aircraft.variant, in: LookAlikes.variants)
        case .subvariant:
            aircraft.subvariant.isEmpty
                ? Self.originals[aircraft.variant]
                : Self.grouped(aircraft.subvariant, in: LookAlikes.subvariants[aircraft.variant] ?? [])
        case .airline:
            aircraft.airline.isEmpty ? Self.none : aircraft.airline
        }
    }

    /// Every answer in the list, in alphabetical order, with "None" at the top.
    func options(in list: [Aircraft]) -> [String] {
        Set(list.compactMap(answer(for:))).sorted {
            if ($0 == Self.none) != ($1 == Self.none) { return $0 == Self.none }
            return $0.localizedStandardCompare($1) == .orderedAscending
        }
    }

    /// Names for the original version of types that also have a newer one (neo or -E2).
    /// The first Il-62 and VC10 have no name of their own next to the Il-62M and Super VC10.
    private static let originals = ["A319": "ceo", "E190": "-E1", "E195": "-E1", "Il-62": none, "VC10": none]

    private static func grouped(_ value: String, in groups: [[String]]) -> String {
        groups.first { $0.contains(value) }?.joined(separator: "/") ?? value
    }
}

/// Types that are almost impossible to tell apart from a photo.
private enum LookAlikes {
    static let variants = [
        ["MD-81", "MD-82", "MD-83", "MD-88"],
        ["CRJ100", "CRJ200"],
        ["CRJ550", "CRJ700"],
        ["CRJ705", "CRJ900"],
        ["An-72", "An-74"],
        ["146", "Avro RJ"],
    ]

    /// Sub-variants, by the variant they belong to.
    static let subvariants = [
        "737": [["-900", "-900ER"]],
        "747": [["-100", "-200", "SR"]],
        "767": [["-300", "-300ER"]],
        "777": [["-200", "-200ER"]],
        "A300": [["B2", "B4"]],
        "A321": [["-100", "-200"], ["neo", "LR", "XLR"]],
        "DC-8": [["-20", "-30"]],
        "DC-9": [["-10", "-20"]],
        "DC-10": [["-10", "-15"]],
        "ATR 42": [["-500", "-600"]],
        "ATR 72": [["-500", "-600"]],
        "Dash 8": [["-100", "-200"]],
    ]
}
