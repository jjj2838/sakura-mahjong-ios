import SceneKit
import SwiftUI

struct GameScreen: View {
    @ObservedObject var model: AppModel
    @State private var paused = false

    var body: some View {
        ZStack {
            Board3DView(model: model)
                .ignoresSafeArea()

            VStack(spacing: 8) {
                header
                Spacer(minLength: 0)
                controls
            }
            .padding(.horizontal, 14)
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
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 1_600_000_000)
                        model.statusMessage = nil
                    }
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text(title)
                .font(Theme.displayFont(16))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 18)
                .frame(height: 46)
                .background { HUDPill() }
            Spacer(minLength: 4)
            HStack(spacing: 6) {
                if let image = AssetLookup.image(named: "coin_icon") {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                }
                Text(coinText)
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(Theme.ink)
                Button {
                    model.statusMessage = "Clear boards to earn coins"
                } label: {
                    Image(systemName: "plus")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(Theme.jade, in: Circle())
                }
                .accessibilityLabel("How to earn coins")
            }
            .padding(.horizontal, 12)
            .frame(height: 46)
            .background { HUDPill() }
            Button {
                paused = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.ink.opacity(0.82))
                    .frame(width: 46, height: 46)
                    .background { HUDPill() }
            }
            .accessibilityLabel("Settings")
        }
        .padding(.top, 6)
    }

    private var title: String {
        guard let session = model.session else { return "SAKURA" }
        if session.level.isDaily { return "DAILY" }
        return "LEVEL \(session.level.number)"
    }

    private var coinText: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: model.progress.coins)) ?? "\(model.progress.coins)"
    }

    private var controls: some View {
        HStack(spacing: 10) {
            controlButton("btn_hint", label: "Hint", cost: Economy.hintCost) { model.hint() }
            controlButton("btn_shuffle", label: "Shuffle", cost: Economy.shuffleCost) { model.shuffle() }
            controlButton("btn_undo", label: "Undo", cost: nil) { model.undo() }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background {
            RoundedRectangle(cornerRadius: 36, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 36, style: .continuous)
                        .fill(Theme.ivory.opacity(0.38))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 36, style: .continuous)
                        .stroke(Color.white.opacity(0.55), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.18), radius: 12, y: 4)
        }
    }

    private func controlButton(_ imageName: String, label: String, cost: Int?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack(alignment: .bottom) {
                if let image = AssetLookup.image(named: imageName) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 96, height: 96)
                }
                Text(label)
                    .font(Theme.displayFont(14))
                    .foregroundStyle(Theme.ivory)
                    .shadow(color: .black.opacity(0.55), radius: 1.2, y: 1)
                    .padding(.bottom, 11)
            }
            .frame(maxWidth: .infinity)
        }
        .accessibilityLabel(cost.map { "\(label), \($0) coins" } ?? "\(label), free")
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
            Button("Settings") {
                paused = false
                model.showSettings = true
            }
            .foregroundStyle(Theme.ink)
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

private struct Board3DView: UIViewRepresentable {
    @ObservedObject var model: AppModel

    func makeCoordinator() -> Coordinator {
        Coordinator(model: model)
    }

    func makeUIView(context: Context) -> SCNView {
        let view = BoardSCNView()
        view.preferredFramesPerSecond = 120
        view.antialiasingMode = .multisampling4X
        view.autoenablesDefaultLighting = false
        view.allowsCameraControl = false
        view.backgroundColor = .clear
        view.isPlaying = true

        let scene = Board3DScene()
        scene.boardDelegate = context.coordinator
        view.scene = scene
        view.pointOfView = scene.cameraNode
        context.coordinator.scene = scene
        context.coordinator.view = view
        view.onLayout = { [weak scene] size in
            MainActor.assumeIsolated {
                scene?.resize(to: size)
            }
        }

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        view.addGestureRecognizer(tap)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        context.coordinator.model = model
        guard let session = model.session, let scene = context.coordinator.scene else { return }
        scene.resize(to: view.bounds.size)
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

    @MainActor
    final class Coordinator: NSObject, Board3DSceneDelegate {
        var model: AppModel
        var scene: Board3DScene?
        weak var view: SCNView?
        var signature: BoardSignature?

        init(model: AppModel) {
            self.model = model
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            MainActor.assumeIsolated {
                guard let view, let scene else { return }
                let point = gesture.location(in: view)
                if let tileID = scene.tileID(at: point, in: view) {
                    boardScene(scene, didTap: tileID)
                }
            }
        }

        func boardScene(_ scene: Board3DScene, didTap tileID: Int) {
            MainActor.assumeIsolated {
                if case .blocked = model.tapTile(tileID) {
                    scene.playBlocked(tileID)
                }
            }
        }
    }
}

private final class BoardSCNView: SCNView {
    var onLayout: ((CGSize) -> Void)?

    override func layoutSubviews() {
        super.layoutSubviews()
        onLayout?(bounds.size)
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
