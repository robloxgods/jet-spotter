import SwiftUI

struct UnlimitedView: View {
    @Environment(AppNavigation.self) private var navigation

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.unlimitedPath) {
            ScrollViewReader { scroll in
                BannerPage(
                    name: "Unlimited",
                    photo: "MenuUnlimited",
                    details: "Go through any amount of aircraft to practice your skills!"
                ) {
                    VStack(spacing: 28) {
                        ForEach(UnlimitedCategory.allCases) { category in
                            DropDownSection(photo: category.photo, title: category.title) {
                                ForEach(category.modes) { mode in
                                    ModeButton(mode: mode)
                                }
                            }
                            .id(category)
                        }
                    }
                    .frame(maxWidth: 640)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 32)
                }
                .task(id: navigation.unlimitedTarget) { await showTarget(with: scroll) }
            }
            .navigationDestination(for: AppPage.self, destination: \.view)
        }
    }

    /// Scrolls to the part a Home button asked for.
    private func showTarget(with scroll: ScrollViewProxy) async {
        guard let target = navigation.unlimitedTarget else { return }
        // The page may have only just opened, so its layout has to settle first.
        try? await Task.sleep(for: .milliseconds(150))
        guard !Task.isCancelled else { return }
        withAnimation {
            switch target {
            case .jets: scroll.scrollTo(BannerPageTop(), anchor: .top)
            case .turboprops: scroll.scrollTo(target, anchor: .top)
            }
        }
        navigation.unlimitedTarget = nil
    }
}

private struct ModeButton: View {
    let mode: UnlimitedMode

    var body: some View {
        NavigationLink(value: AppPage.unlimited(mode)) {
            ModeCard(photo: mode.photo, title: mode.title, details: mode.details, isAvailable: mode.isAvailable)
        }
        .buttonStyle(PressableCardStyle())
        .disabled(!mode.isAvailable)
    }
}

#Preview {
    UnlimitedView()
        .environment(AppNavigation())
}
