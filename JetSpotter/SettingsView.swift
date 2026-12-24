import SwiftUI

/// Everything that can be found on the Settings page.
private enum SettingsItem: Hashable {
    case theme, textSize, appIcon
    case restart, landscape, menuBarPosition, menuBarMemory, haptics, miles, imageZoom
    case page(SettingsPage)
    case restoreData, eraseData
    case reportIssue

    var title: String {
        switch self {
        case .theme: "Theme"
        case .textSize: "Text Size"
        case .appIcon: "App Icon"
        case .restart: "Restart on last page"
        case .landscape: "Unlock Landscape mode"
        case .menuBarPosition: "Menu Bar Position"
        case .menuBarMemory: "Menu Bar Preference Memory"
        case .haptics: "Vibrations & Haptics"
        case .miles: "Distance in Miles"
        case .imageZoom: "Allow Image Zoom"
        case .page(let page): page.rawValue
        case .restoreData: "Restore Data"
        case .eraseData: "Erase all Data"
        case .reportIssue: "Report Issue"
        }
    }
}

private struct SettingsGroup: Identifiable {
    let title: String
    let items: [SettingsItem]

    var id: String { title }

    static var all: [SettingsGroup] {
        // iPads can always rotate, and have nothing to vibrate with.
        let isPhone = UIDevice.current.userInterfaceIdiom == .phone
        return [
            SettingsGroup(title: "Appearance", items: [.theme, .textSize, .appIcon]),
            SettingsGroup(
                title: "Options",
                items: [.restart] + (isPhone ? [.landscape, .menuBarPosition, .menuBarMemory, .haptics] : []) + [.miles, .imageZoom]
            ),
            SettingsGroup(title: "Information", items: SettingsPage.information.map(SettingsItem.page)),
            SettingsGroup(title: "Data management", items: [.restoreData, .eraseData]),
            SettingsGroup(
                title: "Help and Legal",
                items: SettingsPage.helpAndLegal.map(SettingsItem.page) + [.reportIssue]
            ),
        ]
    }

    /// Only the groups and items that match. The name of a group finds everything in it.
    static func matching(_ search: String) -> [SettingsGroup] {
        all.compactMap { group in
            if group.title.matches(search: search) { return group }
            let items = group.items.filter { $0.title.matches(search: search) }
            return items.isEmpty ? nil : SettingsGroup(title: group.title, items: items)
        }
    }
}

struct SettingsView: View {
    @Environment(AppNavigation.self) private var navigation
    @AppStorage(AppTheme.storageKey) private var theme: AppTheme = .system
    @AppStorage(TextSize.storageKey) private var textSize: TextSize = .normal
    @AppStorage(AppNavigation.restartKey) private var restartsOnLastPage = false
    @AppStorage(Orientation.storageKey) private var unlocksLandscape = false
    @AppStorage(MenuBarPosition.storageKey) private var menuBarPosition: MenuBarPosition = .middle
    @AppStorage(MenuBarHiding.memoryKey) private var remembersMenuBar = false
    @AppStorage(Haptics.storageKey) private var playsHaptics = false
    @AppStorage(DistanceUnit.milesKey) private var usesMiles = false
    @AppStorage(ImageZoom.storageKey) private var allowsImageZoom = false
    @State private var search = ""
    @State private var isReporting = false
    @State private var isRestoring = false
    @State private var isErasing = false

    var body: some View {
        @Bindable var navigation = navigation
        let groups = SettingsGroup.matching(search)
        NavigationStack(path: $navigation.settingsPath) {
            Form {
                Section {
                    SearchBox(prompt: "Search Settings", search: $search)
                        .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
                }
                ForEach(groups) { group in
                    Section(group.title) {
                        ForEach(group.items, id: \.self) { row(for: $0) }
                    }
                }
                if groups.isEmpty {
                    Text("No results")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                }
            }
            .scrollDismissesKeyboard(.immediately)
            .clearOfLandscapeMenu()
            .navigationTitle("Settings")
            .onChange(of: unlocksLandscape) { Orientation.update() }
            .onChange(of: menuBarPosition) { Haptics.play(.selection) }
            .navigationDestination(for: AppPage.self, destination: \.view)
            .popup(isPresented: $isReporting) { close in
                ReportIssuePopup(close: close)
            }
            .popup(isPresented: $isRestoring) { close in
                RestorePopup(close: close) { leave(for: $0.place) }
            }
            .popup(isPresented: $isErasing) { close in
                ErasePopup(close: close) { leave(for: .home) }
            }
        }
    }

    /// The other tabs may still have pages open with the old data, so this closes them all.
    private func leave(for place: AppPlace) {
        search = ""
        navigation.reset(to: place)
    }

    @ViewBuilder
    private func row(for item: SettingsItem) -> some View {
        switch item {
        case .theme:
            VStack(alignment: .leading, spacing: 10) {
                Text(item.title)
                Picker(item.title, selection: $theme) {
                    ForEach(AppTheme.allCases) { theme in
                        Text(theme.rawValue).tag(theme)
                    }
                }
                .pickerStyle(.segmented)
            }
            .padding(.vertical, 4)
        case .textSize:
            VStack(alignment: .leading, spacing: 10) {
                Text(item.title)
                Picker(item.title, selection: $textSize) {
                    ForEach(TextSize.allCases) { size in
                        Text("\(size.rawValue)").tag(size)
                    }
                }
                .pickerStyle(.segmented)
            }
            .padding(.vertical, 4)
        case .appIcon:
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                AppIconPicker()
            }
            .padding(.vertical, 4)
        case .restart:
            OptionSwitch(
                title: item.title,
                info: "Opens the app to where you left off instead of on the home page when you re-open it after closing.",
                isOn: $restartsOnLastPage
            )
        case .landscape:
            OptionSwitch(
                title: item.title,
                info: "Allows Landscape orientation on iPhone. May cause formatting issues",
                isOn: $unlocksLandscape
            )
        case .menuBarPosition:
            MenuBarPositionOption(title: item.title, position: $menuBarPosition, isEnabled: unlocksLandscape)
        case .menuBarMemory:
            OptionSwitch(
                title: item.title,
                info: "Remembers if you hid the menu bar in Landscape mode. When this is off, the menu bar comes back after you close the app.",
                isOn: $remembersMenuBar,
                isEnabled: unlocksLandscape
            )
        case .haptics:
            OptionSwitch(title: item.title, isOn: $playsHaptics)
        case .miles:
            OptionSwitch(
                title: item.title,
                info: "Shows the distance of your guesses in the airport guessing games in miles instead of kilometers.",
                isOn: $usesMiles
            )
        case .imageZoom:
            OptionSwitch(
                title: item.title,
                info: "Allows you to zoom into certain images. May provide an advantage, which is why this is off by default.",
                isOn: $allowsImageZoom
            )
        case .page(let page):
            NavigationLink(value: AppPage.settings(page)) {
                SettingsLabel(title: item.title, icon: page.icon, color: .primary)
            }
        case .restoreData:
            Button {
                Haptics.play(.press)
                isRestoring = true
            } label: {
                SettingsLabel(title: item.title, icon: "arrow.counterclockwise", color: .primary)
            }
        case .eraseData:
            Button {
                Haptics.play(.press)
                isErasing = true
            } label: {
                SettingsLabel(title: item.title, icon: "trash", color: .red)
            }
        case .reportIssue:
            Button {
                Haptics.play(.press)
                isReporting = true
            } label: {
                SettingsLabel(title: item.title, icon: "flag.fill", color: .red)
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
    let title: String
    @Binding var position: MenuBarPosition
    let isEnabled: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text(title)
                    .accessibilityHidden(true)
                InfoButton(
                    title: title,
                    info: "This setting only changes the menu bar position in Landscape mode"
                )
            }
            Picker(title, selection: $position) {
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

struct InfoButton: View {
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
                .keepsAppTextSize()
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
