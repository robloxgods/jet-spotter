import UIKit

/// The device the app is running on.
enum DeviceInfo {
    /// For example "iPhone18,3, iOS 27.3".
    static var summary: String {
        #if targetEnvironment(macCatalyst)
        // UIDevice would say that a Mac is an iPad.
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let patch = version.patchVersion == 0 ? "" : ".\(version.patchVersion)"
        return "\(identifier), macOS \(version.majorVersion).\(version.minorVersion)\(patch)"
        #else
        let device = UIDevice.current
        return "\(identifier), \(device.systemName) \(device.systemVersion)"
        #endif
    }

    /// Apple's code for the model, such as "iPhone18,3".
    private static var identifier: String {
        #if targetEnvironment(macCatalyst)
        var size = 0
        sysctlbyname("hw.model", nil, &size, nil, 0)
        var model = [UInt8](repeating: 0, count: size)
        sysctlbyname("hw.model", &model, &size, nil, 0)
        return String(decoding: model.prefix { $0 != 0 }, as: UTF8.self)
        #else
        // In the simulator, the code below would be the Mac's.
        if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] { return simulated }
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        #endif
    }
}
