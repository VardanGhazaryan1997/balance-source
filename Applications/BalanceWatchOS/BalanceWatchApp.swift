import BalanceFeatures
import SwiftUI

@main
struct BalanceWatchApp: App {
    // Created at launch, so that HealthKit can deliver updates that started the app.
    @State private var model = Composition.shared.model

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
        }
    }
}
