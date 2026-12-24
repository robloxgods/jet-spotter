import SwiftUI

/// Where the menu bar is on an iPhone in landscape. In portrait it is always at the bottom.
enum MenuBarPosition: String, CaseIterable, Identifiable {
    case left = "Left"
    case middle = "Middle"
    case right = "Right"

    static let storageKey = "menuBarPosition"

    var id: Self { self }

    var title: String { rawValue.translated }
}

/// Whether the menu bar was hidden with the button in landscape.
enum MenuBarHiding {
    static let storageKey = "hidesMenuBar"
    static let memoryKey = "remembersMenuBar"

    /// Call this when the app opens. The menu bar comes back unless "Menu Bar Preference Memory" is on.
    static func resetIfNeeded(in defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: memoryKey) else { return }
        defaults.removeObject(forKey: storageKey)
    }
}

/// The hide button in the bottom corner, and the menu bar above it when that is on the left or right.
/// In the middle, the menu bar is the normal one from iOS.
struct LandscapeMenu: View {
    /// The empty edge of the screen that the hide button sits in, next to the Dynamic Island.
    static let edgeWidth: CGFloat = 62
    /// The room a menu bar on the left or right takes up.
    static let barWidth: CGFloat = 76
    /// The room at the top for the back button.
    private static let topSpace: CGFloat = 72
    private static let buttonSize: CGFloat = 44
    private static let spacing: CGFloat = 6
    private static let barPadding: CGFloat = 4

    let position: MenuBarPosition
    let safeArea: EdgeInsets
    @Binding var isHidden: Bool
    @Environment(AppNavigation.self) private var navigation

    private var isOnRight: Bool { position == .right }
    private var showsBar: Bool { position != .middle && !isHidden }

    // At most 21, because the safe area also grows with the keyboard.
    private var bottomSpace: CGFloat { min(max(safeArea.bottom, 16), 21) }

    /// The bar has to clear the Dynamic Island. Without the bar, the button goes into the corner.
    private var sideSpace: CGFloat {
        guard showsBar else { return Self.edgeWidth - Self.buttonSize }
        return max(isOnRight ? safeArea.trailing : safeArea.leading, Self.edgeWidth) + Self.barPadding
    }

    var body: some View {
        GeometryReader { screen in
            VStack(spacing: Self.spacing) {
                if showsBar {
                    bar(tabHeight: tabHeight(in: screen.size.height))
                        .transition(.move(edge: isOnRight ? .trailing : .leading).combined(with: .opacity))
                }
                hideButton
            }
            .padding(isOnRight ? .trailing : .leading, sideSpace)
            .padding(.bottom, bottomSpace)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: isOnRight ? .bottomTrailing : .bottomLeading)
        }
        .ignoresSafeArea()
    }

    /// Smaller on small iPhones, so the bar fits between the back button and the hide button.
    private func tabHeight(in screenHeight: CGFloat) -> CGFloat {
        let room = screenHeight - Self.topSpace - Self.spacing - Self.buttonSize - bottomSpace - Self.barPadding * 2
        return min(room / CGFloat(AppTab.allCases.count), 53)
    }

    private func bar(tabHeight: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    // Like the normal menu bar, the tab that is already open goes back to its first page.
                    if navigation.tab == tab { navigation.open(tab) } else { navigation.tab = tab }
                } label: {
                    label(for: tab, height: tabHeight)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(navigation.tab == tab ? .isSelected : [])
            }
        }
        .padding(Self.barPadding)
        .menuGlass(in: .rect(cornerRadius: 30))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Menu Bar".translated)
    }

    private func label(for tab: AppTab, height: CGFloat) -> some View {
        let isSelected = navigation.tab == tab
        return VStack(spacing: 2) {
            Image(systemName: tab.icon)
                .symbolVariant(.fill)
                .font(.system(size: 19, weight: .medium))
                .frame(height: 24)
            Text(tab.title)
                .font(.system(size: 10, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .foregroundStyle(isSelected ? Color.accentColor : .primary)
        .frame(width: 60, height: height)
        .background(isSelected ? Color(.tertiarySystemFill) : .clear, in: .rect(cornerRadius: 26))
        .contentShape(.rect)
    }

    private var hideButton: some View {
        Button {
            Haptics.play(.press)
            withAnimation(.smooth(duration: 0.3)) { isHidden.toggle() }
        } label: {
            Image(systemName: hideSymbol)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: Self.buttonSize, height: Self.buttonSize)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .menuGlass(in: .circle)
        .accessibilityLabel(isHidden ? "Show menu bar".translated : "Hide menu bar".translated)
    }

    /// No arrows on the left and right, where they would look like a second back button.
    private var hideSymbol: String {
        switch position {
        case .left: "sidebar.left"
        case .middle: isHidden ? "chevron.up" : "chevron.down"
        case .right: "sidebar.right"
        }
    }
}

extension EnvironmentValues {
    /// The room the landscape menu takes up at the sides.
    @Entry var landscapeMenuSpace = EdgeInsets()
}

extension View {
    /// Every page needs this, because a navigation stack doesn't pass on extra space at its sides.
    func clearOfLandscapeMenu() -> some View {
        modifier(ClearOfLandscapeMenu())
    }
}

private struct ClearOfLandscapeMenu: ViewModifier {
    @Environment(\.landscapeMenuSpace) private var space

    func body(content: Content) -> some View {
        content.safeAreaPadding(space)
    }
}

private extension View {
    /// The same look as the normal menu bar. Glass needs iOS 26.
    @ViewBuilder
    func menuGlass(in shape: some Shape) -> some View {
        if #available(iOS 26, *) {
            glassEffect(.regular.interactive(), in: shape)
        } else {
            background(.regularMaterial, in: shape)
        }
    }
}
