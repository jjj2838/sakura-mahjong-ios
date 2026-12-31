import SwiftUI

enum Theme {
    static let walnut = Color(red: 0.28, green: 0.16, blue: 0.09)
    static let deep = Color(red: 0.22, green: 0.12, blue: 0.08)
    static let jade = Color(red: 0.33, green: 0.62, blue: 0.46)
    static let gold = Color(red: 0.90, green: 0.72, blue: 0.34)
    static let sakura = Color(red: 0.93, green: 0.62, blue: 0.68)
    static let ivory = Color(red: 0.99, green: 0.96, blue: 0.90)
    static let ink = Color(red: 0.22, green: 0.12, blue: 0.08)
    static let hard = Color(red: 0.86, green: 0.48, blue: 0.28)
    static let superHard = Color(red: 0.72, green: 0.32, blue: 0.42)

    static func difficultyColor(_ difficulty: Difficulty) -> Color {
        switch difficulty {
        case .normal: return jade
        case .hard: return hard
        case .superHard: return superHard
        }
    }

    static func displayFont(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .custom(weight == .regular ? "Cinzel-Regular" : "Cinzel-Bold", size: size)
    }
}

struct GardenBackground: View {
    var imageName: String

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.98, green: 0.78, blue: 0.62),
                    Color(red: 0.93, green: 0.70, blue: 0.52),
                    Color(red: 0.72, green: 0.52, blue: 0.38),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            if let image = AssetLookup.image(named: imageName) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
            }
        }
        .ignoresSafeArea()
    }
}

struct HUDPill: View {
    var body: some View {
        Capsule()
            .fill(.ultraThinMaterial)
            .overlay {
                Capsule().fill(Color.white.opacity(0.42))
            }
            .overlay {
                Capsule().stroke(Color.white.opacity(0.72), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.12), radius: 8, y: 2)
    }
}

struct AssetIconButton: View {
    var imageName: String
    var label: String
    var size: CGFloat = 52
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if let image = AssetLookup.image(named: imageName) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                } else {
                    Circle().fill(Theme.walnut)
                }
            }
            .frame(width: size, height: size)
        }
        .accessibilityLabel(label)
    }
}
