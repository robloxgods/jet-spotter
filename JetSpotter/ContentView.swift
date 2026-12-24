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
        switch self {
        case .daily(let challenge): GuessingGameView(game: .daily(challenge))
        case .unlimited(let mode): GuessingGameView(game: .session(for: mode))
        case .settings(.tutorial): TutorialView()
        case .settings(.statistics): StatisticsView()
        case .settings(.imageCredit): ImageCreditView()
        case .settings(.terms): LegalView(document: .terms)
        case .settings(.privacy): LegalView(document: .privacy)
        }
    }
}

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @AppStorage(AppTheme.storageKey) private var theme: AppTheme = .system
    @State private var navigation = AppNavigation()
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    // A narrow iPad window has no room for a sidebar, so it uses the bottom tabs.
    private var usesSidebar: Bool {
        UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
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
        .preferredColorScheme(theme.colorScheme)
        .onChange(of: navigation.openPage) { Haptics.play(.press) }
        .onChange(of: theme) { Haptics.play(.selection) }
    }

    private var bottomTabs: some View {
        TabView(selection: $navigation.tab) {
            ForEach(AppTab.allCases) { tab in
                Tab(tab.rawValue, systemImage: tab.icon, value: tab) {
                    tab.page
                }
            }
        }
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
