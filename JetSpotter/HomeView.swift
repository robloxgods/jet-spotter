import SwiftUI

struct HomeView: View {
    var body: some View {
        NavigationStack {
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
