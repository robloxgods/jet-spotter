import Foundation

enum ImpostorMode: String, CaseIterable, Codable, Identifiable {
    case jets, turboprops, mixed

    static var gameTitle: String { "Impostor Spot".translated }
    static var question: String { "Which Impostor is sus?".translated }

    var id: Self { self }

    var title: String {
        switch self {
        case .jets: "Jet Airliners".translated
        case .turboprops: "Turboprops".translated
        case .mixed: "Mixed".translated
        }
    }

    var details: String {
        switch self {
        case .jets: "Spot the Impostor from Jet Airliners!".translated
        case .turboprops: "Spot the Impostor from Turboprops!".translated
        case .mixed: "Spot the Impostor from Jets and Turboprops!".translated
        }
    }

    var photo: String {
        switch self {
        case .jets: "Jet, McDonnell Douglas DC-10-40, McDonnell Douglas, DC-10, -40, Japan Airlines"
        case .turboprops: "Turboprop, Fokker 50, Fokker, 50, none, VLM Airlines"
        // A jet that is built like a turboprop.
        case .mixed: "Jet, Antonov An-148, Antonov, An-148, none, Ukraine International Airlines"
        }
    }

    var aircraft: [Aircraft] {
        let all = switch self {
        case .jets: Aircraft.jets
        case .turboprops: Aircraft.turboprops
        case .mixed: Aircraft.jets + Aircraft.turboprops
        }
        return all.filter { !Self.unclearPhotos.contains($0.id) }
    }

    /// Photos from the front or from far away, where the length can't be seen.
    private static let unclearPhotos: Set = [29, 92, 111, 182, 196, 197]

    /// The types that can be the impostor among photos of a type, see Aircraft.impostorType.
    var lookalikes: [String: Set<String>] {
        let pairs = switch self {
        case .jets: Self.jetPairs
        case .turboprops: Self.turbopropPairs
        case .mixed: Self.jetPairs + Self.turbopropPairs + Self.mixedPairs
        }
        var lookalikes: [String: Set<String>] = [:]
        for (some, others) in pairs {
            for one in some {
                for other in others {
                    lookalikes[one, default: []].insert(other)
                    lookalikes[other, default: []].insert(one)
                }
            }
        }
        return lookalikes
    }

    // MARK: Lookalikes

    /// Every type on the left can be mixed up with every type on the right, and the other way around.
    /// The photos are picked at random from all of a type, so new ones take part by themselves.
    /// Types that can hardly be told apart, such as the MD-82 and MD-83, must not be paired.
    private typealias Pairs = [([String], [String])]

    private static let jetPairs: Pairs = [
        // Two engines under the wings, one aisle
        (["737"], ["A318", "A319", "A320", "A321", "A220", "E190", "E195", "757", "Tu-204", "Tu-214", "C919", "Mercure"]),
        (["A220"], ["A318", "A319", "A320", "E170", "E175", "E190", "E195"]),
        (["A321"], ["A318", "A319", "A320"]),
        (["A318"], ["A320"]),
        (["C919"], ["A220", "A320", "A321", "757", "Tu-204", "Tu-214"]),
        (["Mercure"], ["A319", "A320"]),
        (["Superjet 100"], ["A220", "A318", "E170", "E175", "E190", "E195"]),
        (["E170"], ["E190", "E195"]),
        (["E175"], ["E195"]),
        (["757"], ["A321", "767", "Tu-204", "Tu-214"]),
        (["Tu-204", "Tu-214"], ["A321"]),
        // Two engines under the wings, two aisles
        (["767"], ["A300", "A310", "A330", "A350", "777", "787"]),
        (["A300"], ["A310", "A330", "777", "787"]),
        (["A310"], ["A330", "757", "787"]),
        (["777"], ["A330", "A350", "787"]),
        (["A350"], ["A330", "787"]),
        (["A330"], ["787"]),
        // Four engines
        // The short 747SP is a type of its own.
        (["747SP"], ["747"]),
        (["A340"], ["A330", "A350", "Il-86", "Il-96"]),
        (["Il-86"], ["Il-96"]),
        (["747"], ["A380", "An-124"]),
        (["An-124"], ["A380", "An-225"]),
        (["DC-8"], ["707", "720"]),
        (["880", "990"], ["707", "720", "DC-8"]),
        (["VC10"], ["Il-62"]),
        (["146", "Avro RJ"], ["An-148", "An-158"]),
        // Three engines
        (["DC-10"], ["MD-11", "L-1011"]),
        (["MD-11"], ["L-1011"]),
        (["727"], ["Tu-154", "DC-9", "Trident", "Yak-42"]),
        (["Tu-154"], ["Trident", "Yak-42"]),
        (["Trident"], ["Yak-42"]),
        (["Yak-40"], ["Yak-42", "ERJ 135", "CRJ100", "CRJ200"]),
        // Engines at the back
        (["717"], ["DC-9", "MD-81", "MD-82", "MD-83", "MD-88", "MD-90", "Tu-134", "Tu-334"]),
        (["DC-9"], ["MD-90", "Tu-134", "Tu-334"]),
        (["MD-87"], ["MD-81", "MD-82", "MD-83", "MD-88", "MD-90", "Tu-334"]),
        (["MD-90"], ["MD-81", "MD-82", "MD-83", "MD-88"]),
        (["Tu-134"], ["Tu-104", "Tu-124", "Tu-154", "Tu-334"]),
        (["ERJ 135", "ERJ 140", "ERJ 145"], ["CRJ100", "CRJ200", "CRJ550", "CRJ700"]),
        (["ERJ 145"], ["CRJ900", "CRJ1000"]),
        (["CRJ100", "CRJ200"], ["CRJ700", "CRJ900", "CRJ1000"]),
        (["CRJ1000"], ["CRJ550", "CRJ700"]),
        (["F28"], ["70", "100", "DC-9", "717", "Caravelle", "Tu-134", "Tu-334"]),
        (["70"], ["100", "717", "DC-9", "CRJ700", "Tu-334"]),
        (["100"], ["717", "DC-9", "MD-87", "MD-90", "CRJ900", "CRJ1000", "Tu-134", "Tu-334"]),
        (["ARJ21"], ["717", "DC-9", "MD-87", "MD-90", "70", "100", "CRJ900", "CRJ1000", "Tu-334"]),
        (["Caravelle"], ["DC-9", "717", "Tu-134"]),
        // Engines inside the wings
        (["Comet"], ["Tu-104", "Tu-124", "Caravelle"]),
        // The rest
        (["An-148", "An-158"], ["An-72", "An-74", "An-178"]),
        (["Concorde"], ["Tu-144"]),
    ]

    private static let turbopropPairs: Pairs = [
        // High wings
        (["ATR 72"], ["ATR 42", "Dash 8", "50", "F27", "An-24", "An-140"]),
        (["ATR 42"], ["Dash 8", "50", "F27", "Herald", "An-24", "An-140", "328"]),
        (["Dash 8"], ["Dash 7", "50", "F27", "An-140", "328"]),
        (["50"], ["An-24", "Herald", "328"]),
        (["An-24"], ["F27", "Herald", "An-140"]),
        (["An-140"], ["50", "F27", "Herald", "328"]),
        (["F27"], ["Herald"]),
        (["Twin Otter", "228"], ["330", "360"]),
        (["Twin Otter"], ["228"]),
        (["330"], ["360"]),
        // Low wings
        (["ATP"], ["HS 748", "YS-11", "CV-580", "Il-114", "2000"]),
        (["HS 748"], ["YS-11", "CV-580", "Il-114"]),
        (["YS-11"], ["CV-580", "Il-114"]),
        (["2000"], ["340", "Il-114", "EMB 120", "Jetstream 41"]),
        (["340"], ["1900", "EMB 120", "Jetstream 32", "Jetstream 41"]),
        (["EMB 120"], ["1900", "Metro", "Jetstream 32", "Jetstream 41"]),
        (["1900"], ["Jetstream 32", "Jetstream 41", "Metro", "EMB 110"]),
        (["Metro"], ["Jetstream 41", "EMB 110"]),
        (["EMB 110"], ["EMB 120"]),
        (["Jetstream 32"], ["Jetstream 41", "Metro", "EMB 110"]),
        // Four engines
        (["Britannia"], ["Il-18", "L-188 Electra", "Vanguard", "Viscount", "Tu-114"]),
        (["Il-18"], ["L-188 Electra", "Vanguard", "Viscount", "Tu-114"]),
        (["L-188 Electra"], ["Vanguard", "Viscount"]),
        (["Vanguard"], ["Viscount"]),
    ]

    /// Jets and turboprops that share the same shape.
    private static let mixedPairs: Pairs = [
        (["An-148", "An-158"], ["ATR 42", "ATR 72", "Dash 8", "An-140"]),
        (["146", "Avro RJ"], ["Dash 7"]),
        (["707", "DC-8", "880", "990"], ["Britannia", "Il-18", "Vanguard"]),
        (["Comet"], ["Britannia", "Vanguard", "Viscount"]),
    ]
}

extension Aircraft {
    /// What counts as the same type of plane in Impostor Spot: the variant, apart from the 747SP.
    var impostorType: String {
        variant == "747" && subvariant == "SP" ? "747SP" : variant
    }
}
