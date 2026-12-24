import SwiftUI
import WidgetKit

@main
struct JetSpotterWidgets: WidgetBundle {
    var body: some Widget {
        AirportsWidget()
        UnlimitedWidget()
        DailyWidget(challenge: .jets)
        DailyWidget(challenge: .turboprops)
        AllPagesWidget()
        LockScreenWidget()
        DailyLockScreenWidget()
    }
}
