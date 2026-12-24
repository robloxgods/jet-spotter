import SwiftUI

struct SettingsView: View {
    @Environment(AppNavigation.self) private var navigation
    @AppStorage(AppTheme.storageKey) private var theme: AppTheme = .system
    @AppStorage(AppNavigation.restartKey) private var restartsOnLastPage = false
    @AppStorage(Orientation.storageKey) private var unlocksLandscape = false
    @AppStorage(MenuBarPosition.storageKey) private var menuBarPosition: MenuBarPosition = .middle
    @AppStorage(MenuBarHiding.memoryKey) private var remembersMenuBar = false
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
                        MenuBarPositionOption(position: $menuBarPosition, isEnabled: unlocksLandscape)
                        OptionSwitch(
                            title: "Menu Bar Preference Memory",
                            info: "Remembers if you hid the menu bar in Landscape mode. When this is off, the menu bar comes back after you close the app.",
                            isOn: $remembersMenuBar,
                            isEnabled: unlocksLandscape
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
            .clearOfLandscapeMenu()
            .navigationTitle("Settings")
            .onChange(of: unlocksLandscape) { Orientation.update() }
            .onChange(of: menuBarPosition) { Haptics.play(.selection) }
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
    /// Grayed out if not. The info button still works, so it can explain what the option is for.
    var isEnabled = true

    var body: some View {
        HStack(spacing: 4) {
            Text(title)
                .accessibilityHidden(true)
            if let info { InfoButton(title: title, info: info) }
            Spacer(minLength: 0)
            toggle
                .disabled(!isEnabled)
        }
        .frame(minHeight: 36)
        .opacity(isEnabled ? 1 : 0.4)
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
}

/// Moves the menu bar in landscape. Grayed out while landscape is locked.
private struct MenuBarPositionOption: View {
    private static let title = "Menu Bar Position"

    @Binding var position: MenuBarPosition
    let isEnabled: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text(Self.title)
                    .accessibilityHidden(true)
                InfoButton(
                    title: Self.title,
                    info: "This setting only changes the menu bar position in Landscape mode"
                )
            }
            Picker(Self.title, selection: $position) {
                ForEach(MenuBarPosition.allCases) { position in
                    Text(position.rawValue).tag(position)
                }
            }
            .pickerStyle(.segmented)
            .disabled(!isEnabled)
        }
        .padding(.bottom, 4)
        .opacity(isEnabled ? 1 : 0.4)
    }
}

private struct InfoButton: View {
    let title: String
    let info: String
    @State private var isShowingInfo = false

    var body: some View {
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
