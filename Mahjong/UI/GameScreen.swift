import SpriteKit
import SwiftUI

struct GameScreen: View {
    @ObservedObject var model: AppModel
    @State private var paused = false

    var body: some View {
        ZStack {
            GardenBackground(imageName: "bg_zen_garden")

            VStack(spacing: 8) {
                header
                BoardView(model: model)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                controls
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 10)

            if paused {
                pauseOverlay
            } else if let reward = model.winReward {
                winOverlay(reward: reward)
            } else if model.showStuck {
                stuckOverlay
            }

            if let message = model.statusMessage {
                VStack {
                    Spacer()
                    Text(message)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background { HUDPill() }
                        .padding(.bottom, 108)
                }
                .transition(.opacity)
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                        model.statusMessage = nil
                    }
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            AssetIconButton(imageName: "btn_back", label: "Home", size: 50) {
                model.leaveGame()
            }
            Spacer(minLength: 4)
            VStack(spacing: 1) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                Text(model.session?.level.difficulty.label ?? "")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.difficultyColor(model.session?.level.difficulty ?? .normal))
            }
            .padding(.horizontal, 18)
            .frame(height: 50)
            .background { HUDPill() }
            Spacer(minLength: 4)
            HStack(spacing: 6) {
                if let image = AssetLookup.image(named: "coin_icon") {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                }
                Text("\(model.progress.coins)")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(Theme.ink)
            }
            .padding(.horizontal, 12)
            .frame(minWidth: 92)
            .frame(height: 50)
            .background { HUDPill() }
            AssetIconButton(imageName: "btn_pause", label: "Pause", size: 50) {
                paused = true
            }
        }
        .padding(.top, 6)
    }

    private var title: String {
        guard let session = model.session else { return "Sakura Mahjong" }
        if session.level.isDaily { return "Daily" }
        return "Level \(session.level.number)"
    }

    private var controls: some View {
        HStack(spacing: 10) {
            controlButton("btn_hint", label: "Hint", cost: Economy.hintCost) { model.hint() }
            controlButton("btn_undo", label: "Undo", cost: nil) { model.undo() }
            controlButton("btn_shuffle", label: "Shuffle", cost: Economy.shuffleCost) { model.shuffle() }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background {
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 32, style: .continuous)
                        .fill(Theme.ivory.opacity(0.42))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 32, style: .continuous)
                        .stroke(Color.white.opacity(0.55), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.18), radius: 12, y: 4)
        }
    }

    private func controlButton(_ imageName: String, label: String, cost: Int?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                ZStack(alignment: .bottom) {
                    if let image = AssetLookup.image(named: imageName) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 92, height: 92)
                    }
                    Text(label)
                        .font(Theme.displayFont(13))
                        .foregroundStyle(Theme.ivory)
                        .shadow(color: .black.opacity(0.55), radius: 1.2, y: 1)
                        .padding(.bottom, 10)
                }
                if let cost {
                    costBadge(cost)
                        .offset(x: 6, y: -4)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .accessibilityLabel(cost.map { "\(label), \($0) coins" } ?? "\(label), free")
    }

    private func costBadge(_ cost: Int) -> some View {
        HStack(spacing: 3) {
            if let image = AssetLookup.image(named: "coin_icon") {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 12, height: 12)
            }
            Text("\(cost)")
                .font(.caption2.weight(.bold).monospacedDigit())
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(Theme.gold, in: Capsule())
        .overlay {
            Capsule().stroke(Theme.walnut.opacity(0.35), lineWidth: 0.8)
        }
    }

    private var pauseOverlay: some View {
        dialog {
            Text("Paused")
                .font(Theme.displayFont(28))
            Button("Resume") { paused = false }
                .font(.headline)
                .foregroundStyle(Theme.ivory)
                .padding(.horizontal, 28)
                .padding(.vertical, 12)
                .background(Theme.jade, in: Capsule())
            Button("Home") {
                paused = false
                model.leaveGame()
            }
            .foregroundStyle(Theme.ink)
        }
    }

    private func winOverlay(reward: Int) -> some View {
        let stars = model.session?.stars ?? 1
        return dialog {
            Text("Cleared")
                .font(Theme.displayFont(30))
            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { index in
                    starImage(filled: index < stars)
                }
            }
            Text("+\(reward) coins")
                .foregroundStyle(Theme.ink.opacity(0.85))
            Button("Continue") { model.advanceAfterWin() }
                .font(.headline)
                .foregroundStyle(Theme.ivory)
                .padding(.horizontal, 28)
                .padding(.vertical, 12)
                .background(Theme.jade, in: Capsule())
        }
    }

    private var stuckOverlay: some View {
        dialog {
            Text("No moves left")
                .font(.title2.weight(.semibold))
            Text("Shuffle the remaining tiles to keep going.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.ink.opacity(0.8))
            Button("Shuffle · \(Economy.shuffleCost) coins") { model.shuffle() }
                .font(.headline)
                .foregroundStyle(Theme.ivory)
                .padding(.horizontal, 22)
                .padding(.vertical, 12)
                .background(Theme.jade, in: Capsule())
            if model.progress.coins < Economy.shuffleCost {
                Button("Free rescue shuffle") { model.shuffle(freeRescue: true) }
                    .foregroundStyle(Theme.ink)
            }
        }
    }

    private func dialog<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        ZStack {
            Color.black.opacity(0.38).ignoresSafeArea()
            VStack(spacing: 12) {
                content()
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 36)
            .padding(.vertical, 32)
            .frame(maxWidth: 340)
            .background {
                if let image = AssetLookup.image(named: "panel_bg") {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                } else {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Theme.ivory)
                }
            }
            .padding(24)
        }
    }

    private func starImage(filled: Bool) -> some View {
        let name = filled ? "star_full" : "star_empty"
        return Group {
            if let image = AssetLookup.image(named: name) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 36, height: 36)
            } else {
                Text(filled ? "★" : "☆")
                    .font(.title)
                    .foregroundStyle(Theme.gold)
            }
        }
    }
}

private struct BoardView: UIViewRepresentable {
    @ObservedObject var model: AppModel

    func makeCoordinator() -> Coordinator {
        Coordinator(model: model)
    }

    func makeUIView(context: Context) -> SKView {
        let view = SKView()
        view.preferredFramesPerSecond = 120
        view.ignoresSiblingOrder = true
        view.allowsTransparency = true
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = false

        let scene = BoardScene(size: CGSize(width: 390, height: 640))
        scene.scaleMode = .resizeFill
        scene.boardDelegate = context.coordinator
        context.coordinator.scene = scene
        view.presentScene(scene)
        return view
    }

    func updateUIView(_ view: SKView, context: Context) {
        context.coordinator.model = model
        guard let session = model.session, let scene = context.coordinator.scene else { return }
        let signature = BoardSignature(session: session, hint: model.hintPair)
        if context.coordinator.signature != signature {
            let previous = context.coordinator.signature
            context.coordinator.signature = signature
            let matched = previous.map { $0.remaining == signature.remaining + 2 && $0.faces == signature.faces } ?? false
            if matched, let pair = session.history.last {
                scene.playMatch(pair) {
                    scene.render(tiles: session.tiles, selectedID: session.selectedID, hint: model.hintPair)
                    if session.isWon { scene.playWin() }
                }
            } else if previous?.removed != signature.removed || previous?.faces != signature.faces || previous == nil {
                scene.render(tiles: session.tiles, selectedID: session.selectedID, hint: model.hintPair)
                if session.isWon { scene.playWin() }
            } else {
                scene.setSelected(session.selectedID)
                if let hint = model.hintPair { scene.showHint(hint) }
            }
        }
    }

    final class Coordinator: NSObject, BoardSceneDelegate {
        var model: AppModel
        var scene: BoardScene?
        var signature: BoardSignature?

        init(model: AppModel) {
            self.model = model
        }

        func boardScene(_ scene: BoardScene, didTap tileID: Int) {
            MainActor.assumeIsolated {
                if case .blocked = model.tapTile(tileID) {
                    scene.playBlocked(tileID)
                }
            }
        }
    }
}

private struct BoardSignature: Equatable {
    var remaining: Int
    var selected: Int?
    var hint: MatchPair?
    var faces: [String]
    var removed: [Bool]

    init(session: GameSession, hint: MatchPair?) {
        remaining = session.remaining
        selected = session.selectedID
        self.hint = hint
        faces = session.tiles.map(\.face)
        removed = session.tiles.map(\.removed)
    }
}
