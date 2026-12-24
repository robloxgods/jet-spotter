import Network
import SwiftUI

/// Knows whether the device has a connection. It only asks iOS, so nothing is sent anywhere.
@Observable
final class Connection {
    static let shared = Connection()

    /// Nil until iOS answers, right after the app opens.
    private(set) var isOffline: Bool?

    private let monitor = NWPathMonitor()

    private init() {
        monitor.pathUpdateHandler = { path in
            let isOffline = path.status == .unsatisfied
            MainActor.assumeIsolated { Connection.shared.isOffline = isOffline }
        }
        // The handler runs on the main queue, so it may change the state above.
        monitor.start(queue: .main)
    }
}

extension View {
    func noConnectionPopup(isPresented: Binding<Bool>) -> some View {
        popup(isPresented: isPresented) { close in
            NoConnectionMessage(action: "Playing the daily challenge", close: close)
        }
    }
}

/// The inside of a popup.
struct NoConnectionMessage: View {
    /// What can't be done, such as "Restoring data".
    let action: String
    let close: () -> Void

    var body: some View {
        PopupText(
            title: "No Connection",
            details: "\(action) requires an internet connection. Check your connection and try again."
        )
        .onAppear { Haptics.play(.noConnection) }
        PopupButton("OK", .white, action: close)
    }
}
