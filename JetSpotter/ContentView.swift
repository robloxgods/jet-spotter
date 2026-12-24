import SwiftUI

enum AppTab: String, CaseIterable, Codable, Identifiable {
    case home = "Home"
    case daily = "Daily"
    case unlimited = "Unlimited"
    case airports = "Airports"
    case settings = "Settings"

    var id: Self { self }

    var icon: String {
        switch self {
        case .home: "house"
        case .daily: "calendar"
        case .unlimited: "infinity"
        case .airports: "airplane.departure"
        case .settings: "gearshape"
        }
    }

    @ViewBuilder
    var page: some View {
        switch self {
        case .home: HomeView()
        case .daily: DailyView()
        case .unlimited: UnlimitedView()
        case .airports: AirportsView()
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

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @AppStorage(AppTheme.storageKey) private var theme: AppTheme = .system
    @AppStorage(TextSize.storageKey) private var textSize: TextSize = .normal
    @Environment(\.dynamicTypeSize) private var deviceTextSize
    @Environment(SceneDelegate.self) private var sceneDelegate: SceneDelegate?
    @AppStorage(MenuBarPosition.storageKey) private var menuBarPosition: MenuBarPosition = .middle
    @AppStorage(MenuBarHiding.storageKey) private var hidesMenuBar = false
    @State private var safeArea = EdgeInsets()
    @State private var navigation = AppNavigation()
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    // A narrow iPad window has no room for a sidebar, so it uses the bottom tabs.
    private var usesSidebar: Bool {
        UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
    }

    private var isLandscapePhone: Bool {
        UIDevice.current.userInterfaceIdiom == .phone && verticalSizeClass == .compact
    }

    /// The menu bar from iOS is only replaced on the left and right, which it can't do.
    private var hidesNormalMenuBar: Bool {
        isLandscapePhone && (hidesMenuBar || menuBarPosition != .middle)
    }

    var body: some View {
        Group {
            if usesSidebar {
                sidebar
            } else {
                bottomTabs
            }
        }
        .environment(navigation)
        .dynamicTypeSize(textSize.applied(to: deviceTextSize))
        .environment(\.appTextSize, textSize.applied(to: deviceTextSize))
        .preferredColorScheme(theme.colorScheme)
        .onChange(of: navigation.openPage) { Haptics.play(.press) }
        .onChange(of: sceneDelegate?.requestedTab, initial: true) {
            if let tab = sceneDelegate?.takeRequest() { navigation.open(tab) }
        }
        .onChange(of: theme) { Haptics.play(.selection) }
        .onChange(of: textSize) { Haptics.play(.selection) }
    }

    private var bottomTabs: some View {
        TabView(selection: $navigation.tab) {
            ForEach(AppTab.allCases) { tab in
                Tab(tab.rawValue, systemImage: tab.icon, value: tab) {
                    tab.page
                        .toolbarVisibility(hidesNormalMenuBar ? .hidden : .automatic, for: .tabBar)
                }
            }
        }
        .environment(\.landscapeMenuSpace, menuSpace)
        .onGeometryChange(for: EdgeInsets.self, of: \.safeAreaInsets) { safeArea = $0 }
        .overlay {
            if isLandscapePhone {
                LandscapeMenu(position: menuBarPosition, safeArea: safeArea, isHidden: $hidesMenuBar)
            }
        }
    }

    /// The room for the menu bar on the left or right, and for its hide button on iPhones
    /// without an empty edge there.
    private var menuSpace: EdgeInsets {
        var space = EdgeInsets()
        guard isLandscapePhone else { return space }
        let bar = menuBarPosition == .middle || hidesMenuBar ? 0 : LandscapeMenu.barWidth
        if menuBarPosition == .right {
            space.trailing = max(LandscapeMenu.edgeWidth - safeArea.trailing, 0) + bar
        } else {
            space.leading = max(LandscapeMenu.edgeWidth - safeArea.leading, 0) + bar
        }
        return space
    }

    private var sidebar: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            List(AppTab.allCases, selection: sidebarSelection) { tab in
                Label(tab.rawValue, systemImage: tab.icon)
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
