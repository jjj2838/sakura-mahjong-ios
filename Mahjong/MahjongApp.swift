import SwiftUI

@main
struct MahjongApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.light)
                .statusBarHidden(false)
        }
    }
}
