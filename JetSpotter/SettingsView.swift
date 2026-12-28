import SwiftUI

/// Everything that can be found on the Settings page.
private enum SettingsItem: Hashable {
    case theme, textSize, appIcon
    case language, manufacturerNames, airlineNames
    case restart, landscape, menuBarPosition, menuBarMemory, haptics, miles, imageZoom, soundboardMute
    case notifications, newChallenges, challengeWarnings, todayInAviation
    case page(SettingsPage)
    case restoreData, eraseData
    case reportIssue

    var title: String { englishTitle.translated }

    var isNotification: Bool { [.notifications, .newChallenges, .challengeWarnings, .todayInAviation].contains(self) }

    var englishTitle: String {
        switch self {
        case .theme: "Theme"
        case .textSize: "Text Size"
        case .appIcon: "App Icon"
        case .language: "Language"
        case .manufacturerNames: "Translate Manufacturer Names"
        case .airlineNames: "Translate Airline Names"
        case .restart: "Restart on last page"
        case .landscape: "Unlock Landscape mode"
        case .menuBarPosition: "Menu Bar Position"
        case .menuBarMemory: "Menu Bar Preference Memory"
        case .haptics: "Vibrations & Haptics"
        case .miles: "Distance in Miles"
        case .imageZoom: "Allow Image Zoom"
        case .soundboardMute: "Mute soundboard on Silent"
        case .notifications: "Enable Notifications"
        case .newChallenges: "New Daily Challenges"
        case .challengeWarnings: "Daily Challenge Warnings"
        case .todayInAviation: "Today in Aviation"
        case .page(let page): page.rawValue
        case .restoreData: "Restore Data"
        case .eraseData: "Erase all Data"
        case .reportIssue: "Report Issue"
        }
    }
}

private struct SettingsGroup: Identifiable {
    /// In English.
    let title: String
    let items: [SettingsItem]

    var id: String { title }

    static var all: [SettingsGroup] {
        // iPads can always rotate, and have nothing to vibrate with.
        let isPhone = UIDevice.current.userInterfaceIdiom == .phone
        return [
            // A Mac doesn't resize text.
            SettingsGroup(title: "Appearance", items: MacVersion.isRunning ? [.theme, .appIcon] : [.theme, .textSize, .appIcon]),
            SettingsGroup(
                title: "Options",
                items: [.language, .manufacturerNames, .airlineNames, .restart]
                    + (isPhone ? [.landscape, .menuBarPosition, .menuBarMemory, .haptics] : []) + [.miles, .imageZoom]
                    // Macs have no Silent Mode.
                    + (MacVersion.isRunning ? [] : [.soundboardMute])
            ),
            SettingsGroup(title: "Notifications", items: [.notifications, .newChallenges, .challengeWarnings, .todayInAviation]),
            SettingsGroup(title: "Information", items: SettingsPage.information.map(SettingsItem.page)),
            SettingsGroup(title: "Data management", items: [.restoreData, .eraseData]),
            SettingsGroup(
                title: "Help and Legal",
                items: SettingsPage.helpAndLegal.map(SettingsItem.page) + [.reportIssue]
            ),
        ]
    }

    /// Only the groups and items that match. The name of a group finds everything in it.
    /// The English names work in every language.
    static func matching(_ search: String) -> [SettingsGroup] {
        all.compactMap { group in
            let isFound = { (title: String) in
                title.translated.matches(search: search) || title.matches(search: search)
            }
            if isFound(group.title) { return group }
            let items = group.items.filter { isFound($0.englishTitle) }
            return items.isEmpty ? nil : SettingsGroup(title: group.title, items: items)
        }
    }
}

struct SettingsView: View {
    @Environment(AppNavigation.self) private var navigation
    @AppStorage(AppTheme.storageKey) private var theme: AppTheme = .system
    @AppStorage(TextSize.storageKey) private var textSize: TextSize = .normal
    @AppStorage(AppLanguage.storageKey) private var language: AppLanguage = .device
    @AppStorage(Localizer.manufacturersKey) private var translatesManufacturers = false
    @AppStorage(Localizer.airlinesKey) private var translatesAirlines = false
    @AppStorage(AppNavigation.restartKey) private var restartsOnLastPage = false
    @AppStorage(Orientation.storageKey) private var unlocksLandscape = false
    @AppStorage(MenuBarPosition.storageKey) private var menuBarPosition: MenuBarPosition = .middle
    @AppStorage(MenuBarHiding.memoryKey) private var remembersMenuBar = false
    @AppStorage(Haptics.storageKey) private var playsHaptics = false
    @AppStorage(DistanceUnit.milesKey) private var usesMiles = false
    @AppStorage(ImageZoom.storageKey) private var allowsImageZoom = false
    @AppStorage(Soundboard.muteKey) private var mutesSoundboardOnSilent = true
    @AppStorage(DailyNotifications.enabledKey) private var enablesNotifications = true
    @AppStorage(DailyNotifications.newChallengesKey) private var notifiesAboutNewChallenges = true
    @AppStorage(DailyNotifications.warningsKey) private var warnsBeforeChallengesEnd = true
    @AppStorage(DailyNotifications.historyKey) private var notifiesAboutHistory = true
    @Environment(\.scenePhase) private var scenePhase
    @State private var areNotificationsBlocked = false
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
                    SearchBox(prompt: "Search Settings".translated, search: $search)
                        .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
                }
                ForEach(groups) { group in
                    Section {
                        ForEach(group.items, id: \.self) { row(for: $0) }
                    } header: {
                        Text(group.title.translated)
                    } footer: {
                        if areNotificationsBlocked, group.items.contains(where: \.isNotification) { BlockedNotifications() }
                    }
                }
                if groups.isEmpty { NoSearchResults() }
                if search.isEmpty { MadeBy() }
            }
            .scrollDismissesKeyboard(.immediately)
            .clearOfLandscapeMenu()
            .navigationTitle(AppTab.settings.title)
            .onChange(of: unlocksLandscape) { Orientation.update() }
            .onChange(of: menuBarPosition) { Haptics.play(.selection) }
            .onChange(of: enablesNotifications) { DailyNotifications.askForPermission() }
            .onChange(of: [enablesNotifications, notifiesAboutNewChallenges, warnsBeforeChallengesEnd, notifiesAboutHistory]) {
                DailyNotifications.update()
            }
            // Also after coming back from the device's settings.
            .task(id: scenePhase) { areNotificationsBlocked = await DailyNotifications.areBlocked() }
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
                        Text(theme.title).tag(theme)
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
        case .language:
            LanguageOption(title: item.title, language: $language)
        case .manufacturerNames:
            OptionSwitch(
                title: item.title,
                info: "Includes translation of names of manufacturers. The English name will be displayed if the manufacturer does not have a name in the selected language.".translated,
                isOn: $translatesManufacturers
            )
        case .airlineNames:
            OptionSwitch(
                title: item.title,
                info: "Translates airline names to the chosen language. WARNING: This may significantly affect gameplay and is not recommended!".translated,
                isOn: $translatesAirlines
            )
        case .restart:
            OptionSwitch(
                title: item.title,
                info: "Opens the app to where you left off instead of on the home page when you re-open it after closing.".translated,
                isOn: $restartsOnLastPage
            )
        case .landscape:
            OptionSwitch(
                title: item.title,
                info: "Allows Landscape orientation on iPhone. May cause formatting issues".translated,
                isOn: $unlocksLandscape
            )
        case .menuBarPosition:
            MenuBarPositionOption(title: item.title, position: $menuBarPosition, isEnabled: unlocksLandscape)
        case .menuBarMemory:
            OptionSwitch(
                title: item.title,
                info: "Remembers if you hid the menu bar in Landscape mode. When this is off, the menu bar comes back after you close the app.".translated,
                isOn: $remembersMenuBar,
                isEnabled: unlocksLandscape
            )
        case .haptics:
            OptionSwitch(title: item.title, isOn: $playsHaptics)
        case .miles:
            OptionSwitch(
                title: item.title,
                info: "Shows the distance of your guesses in the airport guessing games in miles instead of kilometers.".translated,
                isOn: $usesMiles
            )
        case .imageZoom:
            OptionSwitch(
                title: item.title,
                info: "Allows you to zoom into certain images. May provide an advantage, which is why this is off by default.".translated,
                isOn: $allowsImageZoom
            )
        case .soundboardMute:
            OptionSwitch(
                title: item.title,
                info: "Keeps the Soundboard quiet while your device is in Silent Mode. When this is off, its sounds always play.".translated,
                isOn: $mutesSoundboardOnSilent
            )
        case .notifications:
            OptionSwitch(title: item.title, isOn: $enablesNotifications)
        case .newChallenges:
            OptionSwitch(title: item.title, isOn: $notifiesAboutNewChallenges, isEnabled: enablesNotifications)
        case .challengeWarnings:
            OptionSwitch(title: item.title, isOn: $warnsBeforeChallengesEnd, isEnabled: enablesNotifications)
        case .todayInAviation:
            OptionSwitch(title: item.title, isOn: $notifiesAboutHistory, isEnabled: enablesNotifications)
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

/// Under the notification switches, which can't do anything while the device blocks notifications.
private struct BlockedNotifications: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Notifications for JetSpotter are turned off in your device's settings.".translated)
            Button("Open Device Settings".translated) {
                Haptics.play(.press)
                #if targetEnvironment(macCatalyst)
                let settings = MacVersion.notificationSettingsLink
                #else
                let settings = UIApplication.openNotificationSettingsURLString
                #endif
                if let link = URL(string: settings) { openURL(link) }
            }
            .font(.footnote)
        }
    }
}

/// Who made the app, at the very bottom. Looks like the message at the bottom of Home.
private struct MadeBy: View {
    var body: some View {
        let text = "JetSpotter made by %@".translated(with: "TheRealZakhar".leftToRight)
        Section {
            HStack(spacing: 0) {
                Text(text)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                InfoButton(title: text, info: "Also known as %@ on GitHub".translated(with: "robloxgods".leftToRight))
            }
            .font(.footnote)
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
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

private struct LanguageOption: View {
    let title: String
    @Binding var language: AppLanguage

    var body: some View {
        // A long name such as "Dispositivo (Português)" goes below the title if the text is large.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 4) {
                label
                Spacer(minLength: 0)
                // Otherwise the name breaks onto a second line, even with enough space.
                picker.layoutPriority(1)
            }
            VStack(alignment: .leading, spacing: 0) {
                label
                picker.frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .frame(minHeight: 36)
    }

    private var label: some View {
        HStack(spacing: 4) {
            Text(title)
                .accessibilityHidden(true)
            if language == .device, AppLanguage.ofDevice == nil {
                InfoButton(
                    title: title,
                    info: "JetSpotter is not available in your device's language, so it has defaulted to English.".translated
                )
            }
        }
    }

    private var picker: some View {
        Picker(title, selection: $language) {
            ForEach(AppLanguage.allCases) { language in
                Text(language.title).tag(language)
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
    }
}

/// Moves the menu bar in landscape. Grayed out while landscape is locked.
private struct MenuBarPositionOption: View {
    let title: String
    @Binding var position: MenuBarPosition
    let isEnabled: Bool
    @Environment(\.layoutDirection) private var layoutDirection

    /// Keeps Left on the left, also in languages that are read from right to left.
    private var positions: [MenuBarPosition] {
        layoutDirection == .rightToLeft ? MenuBarPosition.allCases.reversed() : MenuBarPosition.allCases
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text(title)
                    .accessibilityHidden(true)
                InfoButton(
                    title: title,
                    info: "This setting only changes the menu bar position in Landscape mode".translated
                )
            }
            Picker(title, selection: $position) {
                ForEach(positions) { position in
                    Text(position.title).tag(position)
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
        .accessibilityLabel("About %@".translated(with: title))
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
