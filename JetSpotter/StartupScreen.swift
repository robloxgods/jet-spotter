import SwiftUI

extension EnvironmentValues {
    /// False while the logo still covers the app.
    @Entry var hasStarted = true
}

/// Shows the logo for a moment when the app is opened from scratch, and the app after that.
/// Coming back from the background doesn't show it again.
struct StartupView: View {
    @Binding var hasStarted: Bool
    @State private var loadsApp = false
    @State private var isFading = false

    var body: some View {
        ZStack {
            if loadsApp || hasStarted {
                ContentView(hasStarted: hasStarted)
                    .accessibilityHidden(!hasStarted)
            }
            if !hasStarted {
                StartupLogo()
                    .opacity(isFading ? 0 : 1)
                    .allowsHitTesting(!isFading)
            }
        }
        .task {
            guard !hasStarted else { return }
            // The app loads behind the logo, after the logo had the time to appear.
            try? await Task.sleep(for: .milliseconds(50))
            loadsApp = true
            try? await Task.sleep(for: .seconds(1))
            withAnimation(.easeInOut(duration: 0.5)) {
                isFading = true
            } completion: {
                hasStarted = true
                // New players are asked after they accept the terms.
                if Welcome.isAccepted { DailyNotifications.askForPermission() }
            }
        }
    }
}

/// This matches the launch screen in Info.plist, which iOS shows before the app can.
private struct StartupLogo: View {
    @AppStorage(AppTheme.storageKey) private var theme: AppTheme = .system

    var body: some View {
        // The image has the same size on every iPhone and is slightly larger on iPad.
        Image("StartupLogo")
            .accessibilityLabel("JetSpotter")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemBackground))
            .ignoresSafeArea()
            .preferredColorScheme(theme.colorScheme)
    }
}
