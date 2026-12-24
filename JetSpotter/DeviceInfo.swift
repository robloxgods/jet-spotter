import UIKit

/// The device the app is running on.
enum DeviceInfo {
    /// For example "iPhone 17, iOS 27.3".
    static var summary: String {
        let device = UIDevice.current
        return "\(name(for: identifier)), \(device.systemName) \(device.systemVersion)"
    }

    /// Apple's code for the model, such as "iPhone18,3". iOS doesn't tell apps the real name.
    private static var identifier: String {
        // In the simulator, the code below would be the Mac's.
        if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] { return simulated }
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }

    /// The names are from Xcode. A model that is newer than this list shows its code.
    static func name(for identifier: String) -> String {
        switch identifier {
        case "iPhone11,2": "iPhone XS"
        case "iPhone11,4", "iPhone11,6": "iPhone XS Max"
        case "iPhone11,8": "iPhone XR"
        case "iPhone12,1": "iPhone 11"
        case "iPhone12,3": "iPhone 11 Pro"
        case "iPhone12,5": "iPhone 11 Pro Max"
        case "iPhone12,8": "iPhone SE (2nd generation)"
        case "iPhone13,1": "iPhone 12 mini"
        case "iPhone13,2": "iPhone 12"
        case "iPhone13,3": "iPhone 12 Pro"
        case "iPhone13,4": "iPhone 12 Pro Max"
        case "iPhone14,2": "iPhone 13 Pro"
        case "iPhone14,3": "iPhone 13 Pro Max"
        case "iPhone14,4": "iPhone 13 mini"
        case "iPhone14,5": "iPhone 13"
        case "iPhone14,6": "iPhone SE (3rd generation)"
        case "iPhone14,7": "iPhone 14"
        case "iPhone14,8": "iPhone 14 Plus"
        case "iPhone15,2": "iPhone 14 Pro"
        case "iPhone15,3": "iPhone 14 Pro Max"
        case "iPhone15,4": "iPhone 15"
        case "iPhone15,5": "iPhone 15 Plus"
        case "iPhone16,1": "iPhone 15 Pro"
        case "iPhone16,2": "iPhone 15 Pro Max"
        case "iPhone17,1": "iPhone 16 Pro"
        case "iPhone17,2": "iPhone 16 Pro Max"
        case "iPhone17,3": "iPhone 16"
        case "iPhone17,4": "iPhone 16 Plus"
        case "iPhone17,5": "iPhone 16e"
        case "iPhone18,1": "iPhone 17 Pro"
        case "iPhone18,2": "iPhone 17 Pro Max"
        case "iPhone18,3": "iPhone 17"
        case "iPhone18,4": "iPhone Air"
        case "iPhone18,5": "iPhone 17e"
        case "iPhone19,2": "iPhone 18 Pro"
        case "iPhone19,3", "iPhone19,7": "iPhone 18 Pro Max"
        case "iPhone19,4": "iPhone Duo"
        case "iPad7,11", "iPad7,12": "iPad (7th generation)"
        case "iPad8,1", "iPad8,2", "iPad8,3", "iPad8,4": "iPad Pro (11-inch)"
        case "iPad8,5", "iPad8,6", "iPad8,7", "iPad8,8": "iPad Pro (12.9-inch) (3rd generation)"
        case "iPad8,9", "iPad8,10": "iPad Pro (11-inch) (2nd generation)"
        case "iPad8,11", "iPad8,12": "iPad Pro (12.9-inch) (4th generation)"
        case "iPad11,1", "iPad11,2": "iPad mini (5th generation)"
        case "iPad11,3", "iPad11,4": "iPad Air (3rd generation)"
        case "iPad11,6", "iPad11,7": "iPad (8th generation)"
        case "iPad12,1", "iPad12,2": "iPad (9th generation)"
        case "iPad13,1", "iPad13,2": "iPad Air (4th generation)"
        case "iPad13,4", "iPad13,5", "iPad13,6", "iPad13,7": "iPad Pro (11-inch) (3rd generation)"
        case "iPad13,8", "iPad13,9", "iPad13,10", "iPad13,11": "iPad Pro (12.9-inch) (5th generation)"
        case "iPad13,16", "iPad13,17": "iPad Air (5th generation)"
        case "iPad13,18", "iPad13,19": "iPad (10th generation)"
        case "iPad14,1", "iPad14,2": "iPad mini (6th generation)"
        case "iPad14,3", "iPad14,4": "iPad Pro (11-inch) (4th generation)"
        case "iPad14,5", "iPad14,6": "iPad Pro (12.9-inch) (6th generation)"
        case "iPad14,8", "iPad14,9": "iPad Air 11-inch (M2)"
        case "iPad14,10", "iPad14,11": "iPad Air 13-inch (M2)"
        case "iPad15,3", "iPad15,4": "iPad Air 11-inch (M3)"
        case "iPad15,5", "iPad15,6": "iPad Air 13-inch (M3)"
        case "iPad15,7", "iPad15,8": "iPad (A16)"
        case "iPad16,1", "iPad16,2": "iPad mini (A17 Pro)"
        case "iPad16,3", "iPad16,4": "iPad Pro 11-inch (M4)"
        case "iPad16,5", "iPad16,6": "iPad Pro 13-inch (M4)"
        case "iPad16,8", "iPad16,9": "iPad Air 11-inch (M4)"
        case "iPad16,10", "iPad16,11": "iPad Air 13-inch (M4)"
        case "iPad17,1", "iPad17,2": "iPad Pro 11-inch (M5)"
        case "iPad17,3", "iPad17,4": "iPad Pro 13-inch (M5)"
        case "iPad19,1", "iPad19,2": "iPad mini (A20 Pro)"
        default: identifier
        }
    }
}
