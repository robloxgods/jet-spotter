import SwiftUI

struct HomeView: View {
    // Nothing opens from here yet, but every tab needs the same path type. See `AppPage`.
    @State private var path: [AppPage] = []

    var body: some View {
        NavigationStack(path: $path) {
            BannerPage(
                name: "Home",
                photo: "MenuHome",
                details: "Welcome to JetSpotter, the plane spotting guessing game!"
            )
        }
    }
}

#Preview {
    HomeView()
}
