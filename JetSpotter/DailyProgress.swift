import Foundation
import Security

/// How the challenges of a day went, for the widgets. They can't see what the app saves,
/// so the app leaves this in the keychain that they share.
struct DailyProgress: Codable, Equatable {
    enum Result: String, Codable {
        case notCompleted, completed, outOfGuesses
    }

    let day: Int
    let jets: Result
    let turboprops: Result

    /// Every day starts with nothing completed.
    func result(of challenge: DailyChallenge) -> Result {
        guard challenge.day == day else { return .notCompleted }
        return switch challenge.kind {
        case .jets: jets
        case .turboprops: turboprops
        }
    }

    /// Whether both challenges are over, no matter how they went.
    func isFinished(on day: Int) -> Bool {
        DailyChallenge.Kind.allCases.allSatisfy { result(of: DailyChallenge(kind: $0, day: day)) != .notCompleted }
    }

    // MARK: Sharing

    private static var item: [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: "DailyProgress",
            kSecAttrAccount: "DailyProgress",
        ]
    }

    /// Nil if the app was never opened, or if the way it was installed doesn't let widgets see this.
    static var shared: DailyProgress? {
        var query = item
        query[kSecReturnData] = true
        var data: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &data) == errSecSuccess, let data = data as? Data else { return nil }
        return try? JSONDecoder().decode(DailyProgress.self, from: data)
    }

    func share() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        let values: [CFString: Any] = [
            kSecValueData: data,
            // Widgets also update while the device is locked.
            kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        if SecItemUpdate(Self.item as CFDictionary, values as CFDictionary) == errSecItemNotFound {
            SecItemAdd(Self.item.merging(values) { $1 } as CFDictionary, nil)
        }
    }
}

extension DailyProgress {
    static let lockScreenWidgetName = "DailyLockScreen"
}

extension DailyChallenge.Kind {
    /// Tells iOS which widgets to update.
    var widgetName: String { "Daily.\(rawValue)" }
}
