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
    func noConnectionAlert(isPresented: Binding<Bool>) -> some View {
        alert("No Internet Connection", isPresented: isPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Playing the daily challenge requires an internet connection. Check your connection and try again.")
        }
        .onChange(of: isPresented.wrappedValue) { _, isShown in
            if isShown { Haptics.play(.noConnection) }
        }
    }
}
