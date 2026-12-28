import SwiftUI

extension AppTab {
    @ViewBuilder
    var page: some View {
        switch self {
        case .home: HomeView()
        case .daily: DailyView()
        case .unlimited: UnlimitedView()
        case .minigames: MinigamesView()
        case .settings: SettingsView()
        }
    }
}

extension AppPage {
    @ViewBuilder
    var view: some View {
        Group {
            switch self {
            case .daily(let challenge): GuessingGameView(game: .daily(challenge))
            case .unlimited(let mode): GuessingGameView(game: .session(for: mode))
            case .airport(let mode): AirportGuessView(game: .session(for: mode))
            case .impostor(let mode): ImpostorSpotView(game: .session(for: mode))
            case .quiz(let mode): QuizView(game: .session(for: mode))
            case .soundboard: SoundboardView()
            case .todayInAviation: TodayInAviationView()
            case .settings(.tutorial): TutorialView()
            case .settings(.statistics): StatisticsView()
            case .settings(.appInfo): AppInfoView()
            case .settings(.imageCredit): ImageCreditView()
            case .settings(.terms): LegalView(document: .terms)
            case .settings(.privacy): LegalView(document: .privacy)
            }
        }
        .clearOfLandscapeMenu()
    }
}

private extension EdgeInsets {
    var mirrored: EdgeInsets { EdgeInsets(top: top, leading: trailing, bottom: bottom, trailing: leading) }
}

struct ContentView: View {
    /// False while the logo still covers the app.
    var hasStarted = true
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @AppStorage(AppTheme.storageKey) private var theme: AppTheme = .system
    @AppStorage(TextSize.storageKey) private var textSize: TextSize = .normal
    @Environment(\.dynamicTypeSize) private var deviceTextSize
    @Environment(\.scenePhase) private var scenePhase
    @Environment(SceneDelegate.self) private var sceneDelegate: SceneDelegate?
    @AppStorage(AppLanguage.storageKey) private var language: AppLanguage = .device
    @AppStorage(Localizer.manufacturersKey) private var translatesManufacturers = false
    @AppStorage(Localizer.airlinesKey) private var translatesAirlines = false
    @AppStorage(MenuBarPosition.storageKey) private var menuBarPosition: MenuBarPosition = .middle
    @AppStorage(MenuBarHiding.storageKey) private var hidesMenuBar = false
    @State private var safeArea = EdgeInsets()
    @State private var navigation = AppNavigation()
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    /// Changes after the window turned around for a language that is read the other way.
    @State private var readingDirection = Localizer.shared.language.isRightToLeft

    // A narrow iPad window has no room for a sidebar, so it uses the bottom tabs.
    private var usesSidebar: Bool {
        UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
    }

    private var isRightToLeft: Bool { Localizer.shared.language.isRightToLeft }

    private var isLandscapePhone: Bool {
        UIDevice.current.userInterfaceIdiom == .phone && verticalSizeClass == .compact
    }

    /// The menu bar from iOS is only replaced on the left and right, which it can't do.
    private var hidesNormalMenuBar: Bool {
        isLandscapePhone && (hidesMenuBar || menuBarPosition != .middle)
    }

    /// A Mac doesn't resize text, so a size from a Save Key makes no difference there.
    private var appTextSize: DynamicTypeSize {
        (MacVersion.isRunning ? .normal : textSize).applied(to: deviceTextSize)
    }

    var body: some View {
        Group {
            if usesSidebar {
                sidebar
            } else {
                bottomTabs
            }
        }
        // Without starting over, iOS leaves parts of the open pages mirrored.
        .id(readingDirection)
        .environment(navigation)
        // Before the text size, since the photo's credit follows it.
        .showsFullScreenPhoto(of: navigation)
        .showsWelcome(when: hasStarted)
        .environment(\.hasStarted, hasStarted)
        .dynamicTypeSize(appTextSize)
        .environment(\.appTextSize, appTextSize)
        .environment(\.locale, Localizer.shared.locale)
        .preferredColorScheme(theme.colorScheme)
        .onChange(of: navigation.openPage) {
            Haptics.play(.press)
            // Only when a widget or Home Screen button opens something else.
            if navigation.fullScreenPhoto != nil { navigation.showInFullScreen(nil) }
        }
        .onChange(of: sceneDelegate?.requestedPlace, initial: true) {
            if let place = sceneDelegate?.takeRequest() { navigation.go(to: place) }
        }
        .onChange(of: canOpenWidgetRequest, initial: true) { openWidgetRequest() }
        .onChange(of: theme) { Haptics.play(.selection) }
        .onChange(of: textSize) { Haptics.play(.selection) }
        .onChange(of: language) {
            Haptics.play(.selection)
            Localizer.shared.update()
            language.shareWithWidgets()
            DailyNotifications.update()
        }
        .onChange(of: scenePhase) { if scenePhase == .active { DailyNotifications.update() } }
        .onChange(of: [translatesManufacturers, translatesAirlines]) { Localizer.shared.update() }
        .onChange(of: isRightToLeft, initial: true) {
            ReadingDirection.update()
            readingDirection = isRightToLeft
        }
    }

    /// Only a window that is on the screen opens it, since an iPad can have more than one.
    private var canOpenWidgetRequest: Bool {
        WidgetRequest.shared.place != nil && scenePhase != .background
    }

    private func openWidgetRequest() {
        guard canOpenWidgetRequest, let place = WidgetRequest.shared.place else { return }
        WidgetRequest.shared.place = nil
        sceneDelegate?.closePopups()
        navigation.go(to: place)
    }

    private var bottomTabs: some View {
        TabView(selection: $navigation.tab) {
            ForEach(AppTab.allCases) { tab in
                Tab(tab.title, systemImage: tab.icon, value: tab) {
                    tab.page
                        .toolbarVisibility(hidesNormalMenuBar ? .hidden : .automatic, for: .tabBar)
                }
            }
        }
        .environment(\.landscapeMenuSpace, menuSpace)
        .onGeometryChange(for: EdgeInsets.self, of: \.safeAreaInsets) { safeArea = $0 }
        .overlay {
            if isLandscapePhone {
                LandscapeMenu(position: menuBarPosition, safeArea: sides, isHidden: $hidesMenuBar)
                    // Left and right are the same in every language.
                    .environment(\.layoutDirection, .leftToRight)
            }
        }
    }

    /// The safe area with the left as the leading side, also when the language is read from right to left.
    private var sides: EdgeInsets { isRightToLeft ? safeArea.mirrored : safeArea }

    /// The room for the menu bar on the left or right, and for its hide button on iPhones
    /// without an empty edge there.
    private var menuSpace: EdgeInsets {
        var space = EdgeInsets()
        guard isLandscapePhone else { return space }
        let bar = menuBarPosition == .middle || hidesMenuBar ? 0 : LandscapeMenu.barWidth
        if menuBarPosition == .right {
            space.trailing = max(LandscapeMenu.edgeWidth - sides.trailing, 0) + bar
        } else {
            space.leading = max(LandscapeMenu.edgeWidth - sides.leading, 0) + bar
        }
        return isRightToLeft ? space.mirrored : space
    }

    private var sidebar: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            List(AppTab.allCases, selection: sidebarSelection) { tab in
                Label(tab.title, systemImage: tab.icon)
            }
            .navigationTitle("JetSpotter")
            .navigationSplitViewColumnWidth(240)
        } detail: {
            navigation.tab.page
        }
        .navigationSplitViewStyle(.balanced)
    }

    // List selection is optional; ignore nil so a page is always selected.
    private var sidebarSelection: Binding<AppTab?> {
        Binding(
            get: { navigation.tab },
            set: { if let tab = $0 { navigation.tab = tab } }
        )
    }
}

#Preview {
    ContentView()
}
