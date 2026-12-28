import Foundation
import Security

/// Something that the app leaves for its widgets. They can't see what the app saves,
/// so this goes into the keychain that they share.
struct WidgetItem<Value: Codable>: Sendable {
    let name: String

    #if targetEnvironment(macCatalyst)
    private var file: URL? { SharedFolder.url?.appending(path: "\(name).json") }

    /// Nil if the app never saved it, or if it was not signed by a team.
    var value: Value? {
        guard let file, let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(Value.self, from: data)
    }

    func save(_ value: Value) {
        guard let file, let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: file, options: .atomic)
    }
    #else
    private var item: [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: name,
            kSecAttrAccount: name,
        ]
    }

    /// Nil if the app never saved it, or if the way it was installed doesn't let widgets see this.
    var value: Value? {
        var query = item
        query[kSecReturnData] = true
        var data: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &data) == errSecSuccess, let data = data as? Data else { return nil }
        return try? JSONDecoder().decode(Value.self, from: data)
    }

    func save(_ value: Value) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        let values: [CFString: Any] = [
            kSecValueData: data,
            // Widgets also update while the device is locked.
            kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        if SecItemUpdate(item as CFDictionary, values as CFDictionary) == errSecItemNotFound {
            SecItemAdd(item.merging(values) { $1 } as CFDictionary, nil)
        }
    }
    #endif
}

#if targetEnvironment(macCatalyst)
/// A Mac shares it in a folder instead, which works without a provisioning profile.
/// Its name is in the entitlements, and starts with the team that signed the app. Without a team there is no folder.
private enum SharedFolder {
    static let url: URL? = {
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
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
    }()
}
#endif
