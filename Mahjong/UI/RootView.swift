import SwiftUI

struct RootView: View {
    @StateObject private var model = AppModel()

    var body: some View {
        Group {
            if model.isReady {
                switch model.route {
                case .home:
                    HomeView(model: model)
                case .levels:
                    LevelSelectView(model: model)
                case .play:
                    GameScreen(model: model)
                }
            } else {
                ZStack {
                    GardenBackground(imageName: "bg_home")
                    if let image = AssetLookup.image(named: "logo_title") {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .padding(.horizontal, 28)
                    } else {
                        Text("Sakura Mahjong")
                            .font(Theme.displayFont(32))
                            .foregroundStyle(Theme.gold)
                    }
                }
            }
        }
        .task { await model.bootstrap() }
        .sheet(isPresented: $model.showSettings) {
            SettingsView(model: model)
        }
    }
}
