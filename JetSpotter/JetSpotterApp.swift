import SwiftUI

@main
struct JetSpotterApp: App {
    @UIApplicationDelegateAdaptor private var appDelegate: AppDelegate
    // Starts checking right away, so the answer is ready before the Daily Challenge is tapped.
    private let connection = Connection.shared
    // Made here, so everyone gets theirs the first time the app opens.
    private let userID = UserID.value

    init() {
        MenuBarHiding.resetIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
