import UIKit

/// The device the app is running on.
enum DeviceInfo {
    /// For example "iPhone18,3, iOS 27.3".
    static var summary: String {
        let device = UIDevice.current
        return "\(identifier), \(device.systemName) \(device.systemVersion)"
    }

    /// Apple's code for the model, such as "iPhone18,3".
    private static var identifier: String {
        // In the simulator, the code below would be the Mac's.
        if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] { return simulated }
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }
}
