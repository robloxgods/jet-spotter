import SwiftUI

struct DailyView: View {
    var body: some View {
        NavigationStack {
            BannerPage(
                name: "Daily",
                photo: "MenuDaily",
                details: "Come back every day for a new aircraft to guess!"
            )
        }
    }
}

#Preview {
    DailyView()
}
