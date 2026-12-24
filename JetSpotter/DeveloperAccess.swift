import CommonCrypto
import Foundation
import Observation

/// Whether the developer tools are shown. It is never saved, so closing the app turns it off.
@Observable
final class DeveloperAccess {
    static let shared = DeveloperAccess()

    private(set) var isOn = false
    /// The puzzle whose answer is shown, so the next one starts out hidden. Not part of the page,
    /// since that is made again when the device rotates.
    var shownAnswer: String?

    private init() {}

    /// Returns false if the token is wrong.
    func request(with token: String) -> Bool {
        guard Self.isToken(token) else { return false }
        isOn = true
        return true
    }

    func turnOff() {
        isOn = false
        shownAnswer = nil
    }

    // MARK: Token

    // The token itself isn't here, only a salted hash of it that is slow on purpose, so it can't be
    // read from the code or from the app.
    private static let rounds: UInt32 = 1_000_000
    private static let salt: [UInt8] = [
        0x56, 0x41, 0x46, 0x29, 0x1a, 0x66, 0xb2, 0x27,
        0x18, 0xc9, 0xbb, 0x70, 0xa1, 0xaf, 0x75, 0xa5,
    ]
    private static let hash: [UInt8] = [
        0x37, 0xd8, 0xee, 0xee, 0x50, 0x1a, 0x56, 0xa9,
        0x77, 0x74, 0xf2, 0xb8, 0x90, 0xe3, 0xd3, 0xdd,
        0xc4, 0x4c, 0x89, 0x42, 0x51, 0xee, 0x15, 0xcf,
        0xa7, 0x9b, 0xe0, 0x4f, 0xd1, 0xdc, 0x8b, 0xc9,
    ]

    private static func isToken(_ text: String) -> Bool {
        var result = [UInt8](repeating: 0, count: hash.count)
        let status = CCKeyDerivationPBKDF(
            CCPBKDFAlgorithm(kCCPBKDF2), text, text.utf8.count, salt, salt.count,
            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), rounds, &result, result.count
        )
        return status == kCCSuccess && result == hash
    }
}
