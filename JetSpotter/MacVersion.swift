import SwiftUI

/// The Mac runs the iPad app. This has what is different there, because a Mac can't do the same as an iPad.
enum MacVersion {
    #if targetEnvironment(macCatalyst)
    static let isRunning = true
    #else
    static let isRunning = false
    #endif
}

#if targetEnvironment(macCatalyst)
extension MacVersion {
    /// Opens the notification settings of the app.
    static var notificationSettingsLink: String {
        "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=\(Bundle.main.bundleIdentifier ?? "")"
    }

    /// Smaller than this, the photos and menus next to the sidebar get too narrow.
    private static let smallestWindow = CGSize(width: 760, height: 560)

    /// Leaves out the name at the top, which an iPad doesn't have and which would cover the photos.
    static func setUp(_ scene: UIWindowScene) {
        scene.titlebar?.titleVisibility = .hidden
        scene.sizeRestrictions?.minimumSize = smallestWindow
    }

    /// Those for documents, fonts and a help book, which the app doesn't have.
    static func removeUnusedMenus(from builder: UIMenuBuilder) {
        guard builder.system == .main else { return }
        for menu in [UIMenu.Identifier.document, .openRecent, .format, .help] { builder.remove(menu: menu) }
    }
}

extension View {
    /// The Mac tints the top of a page after switching to it, which would cover the photo of the banner.
    @ViewBuilder
    func withoutTopStrip() -> some View {
        if #available(iOS 26, *) {
            scrollEdgeEffectHidden(true, for: .top)
        } else {
            toolbarBackgroundVisibility(.hidden, for: .navigationBar)
        }
    }
}

/// A Mac can't change the icon of an app, only the one in the Dock while the app is open.
/// So the app remembers the choice, and shows it again every time it opens.
extension AppIcon {
    private static let dockKey = "dockIcon"

    static var saved: AppIcon {
        UserDefaults.standard.string(forKey: dockKey).flatMap(AppIcon.init) ?? .concorde
    }

    func showInDock() {
        UserDefaults.standard.set(rawValue, forKey: Self.dockKey)
        // NSApplication can't be used directly in an app that was made for iPad.
        let app = (NSClassFromString("NSApplication") as? NSObject.Type)?.value(forKey: "sharedApplication") as? NSObject
        // Without an image, the Dock shows the normal icon.
        app?.setValue(self == .concorde ? nil : dockImage, forKey: "applicationIconImage")
    }

    /// The Dock shows images as they are, so this adds the round corners and the space around it that Mac icons have.
    private var dockImage: NSObject? {
        let size = CGSize(width: 512, height: 512)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let png = UIGraphicsImageRenderer(size: size, format: format).pngData { _ in
            let icon = CGRect(origin: .zero, size: size).insetBy(dx: 50, dy: 50)
            UIBezierPath(roundedRect: icon, cornerRadius: icon.width * 0.225).addClip()
            UIImage(resource: preview).draw(in: icon)
        }
        let made = (NSClassFromString("NSImage") as? NSObject.Type)?.perform(NSSelectorFromString("alloc"))?.takeUnretainedValue()
        return made?.perform(NSSelectorFromString("initWithData:"), with: png)?.takeRetainedValue() as? NSObject
    }
}
#endif
