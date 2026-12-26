import SwiftUI

@main
struct JetSpotterApp: App {
    @UIApplicationDelegateAdaptor private var appDelegate: AppDelegate
    // Starts checking right away, so the answer is ready before the Daily Challenge is tapped.
    private let connection = Connection.shared
    // Made here, so everyone gets theirs the first time the app opens.
    private let userID = UserID.value
    // Kept here, so it stays true for as long as the app is open.
    @State private var hasStarted = false

    init() {
        MenuBarHiding.resetIfNeeded()
        GuessingGame.shareDailyProgress()
    }

    var body: some Scene {
        WindowGroup {
            StartupView(hasStarted: $hasStarted)
                .task { await TipJar.shared.watchForLateTips() }
        }
    }
}
