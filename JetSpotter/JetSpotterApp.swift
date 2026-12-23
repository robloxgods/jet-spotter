import SwiftUI

@main
struct JetSpotterApp: App {
    // Starts checking right away, so the answer is ready before the Daily Challenge is tapped.
    private let connection = Connection.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
