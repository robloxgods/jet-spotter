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

    #if targetEnvironment(macCatalyst)
    /// A Mac shares this in a folder instead, which works without a provisioning profile.
    /// Its name is in the entitlements, and starts with the team that signed the app. Without a team there is no folder.
    private static let file: URL? = {
        var code: SecCode?
        var signed: SecStaticCode?
        var details: CFDictionary?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
              SecCodeCopyStaticCode(code, [], &signed) == errSecSuccess, let signed,
              SecCodeCopySigningInformation(signed, SecCSFlags(rawValue: kSecCSSigningInformation | kSecCSRequirementInformation), &details) == errSecSuccess,
              let details = details as? [CFString: Any],
              let team = details[kSecCodeInfoTeamIdentifier] as? String,
              let entitlements = details[kSecCodeInfoEntitlementsDict] as? [String: Any],
              let group = (entitlements["com.apple.security.application-groups"] as? [String])?.first, group.hasPrefix(team)
        else { return nil }
        return FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: group)?
            .appending(path: "DailyProgress.json")
    }()

    /// Nil if the app was never opened, or if it was not signed by a team.
    static var shared: DailyProgress? {
        guard let file, let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(DailyProgress.self, from: data)
    }

    func share() {
        guard let file = Self.file, let data = try? JSONEncoder().encode(self) else { return }
        try? data.write(to: file, options: .atomic)
    }
    #else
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
    #endif
}

extension DailyProgress {
    static let lockScreenWidgetName = "DailyLockScreen"
}

extension DailyChallenge.Kind {
    /// Tells iOS which widgets to update.
    var widgetName: String { "Daily.\(rawValue)" }
}
