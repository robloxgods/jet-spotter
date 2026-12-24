import SwiftUI

struct SettingsView: View {
    @Environment(AppNavigation.self) private var navigation
    @AppStorage(AppTheme.storageKey) private var theme: AppTheme = .system
    @AppStorage(AppNavigation.restartKey) private var restartsOnLastPage = false
    @AppStorage(Orientation.storageKey) private var unlocksLandscape = false
    @AppStorage(Haptics.storageKey) private var playsHaptics = false
    @State private var isReporting = false

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.settingsPath) {
            Form {
                Section("Appearance") {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Theme")
                        Picker("Theme", selection: $theme) {
                            ForEach(AppTheme.allCases) { theme in
                                Text(theme.rawValue).tag(theme)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("App Icon")
                        AppIconPicker()
                    }
                    .padding(.vertical, 4)
                }

                Section("Options") {
                    OptionSwitch(
                        title: "Restart on last page",
                        info: "Opens the app to where you left off instead of on the home page when you re-open it after closing.",
                        isOn: $restartsOnLastPage
                    )
                    // iPads can always rotate, and have nothing to vibrate with.
                    if UIDevice.current.userInterfaceIdiom == .phone {
                        OptionSwitch(
                            title: "Unlock Landscape mode",
                            info: "Allows Landscape orientation on iPhone. May cause formatting issues",
                            isOn: $unlocksLandscape
                        )
                        OptionSwitch(title: "Vibrations & Haptics", isOn: $playsHaptics)
                    }
                }

                Section("Information") {
                    links(to: SettingsPage.information)
                }

                Section("Help and Legal") {
                    links(to: SettingsPage.helpAndLegal)
                    Button {
                        Haptics.play(.press)
                        isReporting = true
                    } label: {
                        SettingsLabel(title: "Report Issue", icon: "flag.fill", color: .red)
                    }
                }
            }
            .navigationTitle("Settings")
            .onChange(of: unlocksLandscape) { Orientation.update() }
            .navigationDestination(for: AppPage.self, destination: \.view)
            .sheet(isPresented: $isReporting) {
                ReportIssueMenu()
            }
        }
    }

    private func links(to pages: [SettingsPage]) -> some View {
        ForEach(pages) { page in
            NavigationLink(value: AppPage.settings(page)) {
                SettingsLabel(title: page.rawValue, icon: page.icon, color: .primary)
            }
        }
    }
}

/// An option that can be on or off, with an optional explanation behind an info button.
private struct OptionSwitch: View {
    let title: String
    var info: String?
    @Binding var isOn: Bool
    @State private var isShowingInfo = false

    var body: some View {
        HStack(spacing: 4) {
            Text(title)
                .accessibilityHidden(true)
            if let info { infoButton(info) }
            Spacer(minLength: 0)
            toggle
        }
        .frame(minHeight: 36)
    }

    /// iOS switches play their own haptic when touched, even if Vibrations & Haptics is off.
    /// So the switch is only for show, and the taps go to a clear area on top of it.
    private var toggle: some View {
        Toggle(title, isOn: $isOn)
            .labelsHidden()
            .allowsHitTesting(false)
            .overlay {
                Color.clear
                    .contentShape(.rect)
                    .onTapGesture {
                        withAnimation { isOn.toggle() }
                        Haptics.play(.press)
                    }
            }
            .accessibilityRepresentation { Toggle(title, isOn: $isOn) }
    }

    private func infoButton(_ info: String) -> some View {
        Button {
            Haptics.play(.press)
            isShowingInfo = true
        } label: {
            Image(systemName: "info.circle")
                .foregroundStyle(.secondary)
                .frame(width: 36, height: 36)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("About \(title)")
        .popover(isPresented: $isShowingInfo) {
            Text(info)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: 250, alignment: .leading)
                .padding(16)
                .presentationCompactAdaptation(.popover)
        }
    }
}

private struct SettingsLabel: View {
    let title: String
    let icon: String
    let color: Color

    var body: some View {
        Label {
            Text(title)
        } icon: {
            Image(systemName: icon)
        }
        .foregroundStyle(color)
        .tint(color)
        .listItemTint(color)
    }
}

#Preview {
    SettingsView()
        .environment(AppNavigation())
}
