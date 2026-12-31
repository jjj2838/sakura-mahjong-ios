import SpriteKit
import UIKit

protocol BoardSceneDelegate: AnyObject {
    func boardScene(_ scene: BoardScene, didTap tileID: Int)
}

final class BoardScene: SKScene {
    weak var boardDelegate: BoardSceneDelegate?

    private var tileNodes: [Int: TileNode] = [:]
    private var acceptingInput = true
    private var lastTiles: [Tile] = []
    private var lastSelected: Int?
    private var lastHint: MatchPair?
    private let petalTexture = AssetLookup.texture(named: "petal_particle")
    private let sparkleTexture = AssetLookup.texture(named: "sparkle_particle")

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        scaleMode = .resizeFill
        view.preferredFramesPerSecond = 120
        view.ignoresSiblingOrder = true
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard size.width > 1, !lastTiles.isEmpty else { return }
        render(tiles: lastTiles, selectedID: lastSelected, hint: lastHint)
    }

    func render(tiles: [Tile], selectedID: Int?, hint: MatchPair?) {
        lastTiles = tiles
        lastSelected = selectedID
        lastHint = hint
        removeAllChildren()
        tileNodes.removeAll()
        acceptingInput = true

        let live = tiles.filter { !$0.removed }
        guard !live.isEmpty else { return }
        let metrics = BoardMetrics.layout(tiles: live, sceneSize: size)

        let ordered = live.sorted {
            if $0.z != $1.z { return $0.z < $1.z }
            if $0.y != $1.y { return $0.y < $1.y }
            return $0.x < $1.x
        }

        for tile in ordered {
            let node = TileNode(tile: tile, canvasSize: metrics.canvasSize)
            node.position = BoardMetrics.point(for: tile, layout: metrics)
            node.zPosition = CGFloat(tile.z) * 100 + CGFloat(tile.y)
            let free = BoardRules.isFree(tile, among: tiles)
            node.alpha = free ? 1 : 0.82
            addChild(node)
            tileNodes[tile.id] = node
        }

        if let selectedID {
            tileNodes[selectedID]?.setSelected(true)
        }
        if let hint {
            tileNodes[hint.first]?.setHinted(true)
            tileNodes[hint.second]?.setHinted(true)
        }
    }

    func refreshFaces(tiles: [Tile]) {
        for tile in tiles where !tile.removed {
            tileNodes[tile.id]?.refreshFace(tile.face)
        }
    }

    func setSelected(_ id: Int?) {
        for (tileID, node) in tileNodes {
            node.setSelected(tileID == id)
        }
    }

    func showHint(_ pair: MatchPair) {
        tileNodes[pair.first]?.setHinted(true)
        tileNodes[pair.second]?.setHinted(true)
    }

    func playBlocked(_ id: Int) {
        tileNodes[id]?.playBlocked()
    }

    func playMatch(_ pair: MatchPair, completion: @escaping () -> Void) {
        acceptingInput = false
        guard let first = tileNodes[pair.first], let second = tileNodes[pair.second] else {
            acceptingInput = true
            completion()
            return
        }
        let midpoint = CGPoint(x: (first.position.x + second.position.x) / 2, y: (first.position.y + second.position.y) / 2)
        burst(at: midpoint)
        var remaining = 2
        let finish = { [weak self] in
            remaining -= 1
            if remaining == 0 {
                self?.tileNodes[pair.first] = nil
                self?.tileNodes[pair.second] = nil
                self?.acceptingInput = true
                completion()
            }
        }
        first.playMatch(toward: midpoint, completion: finish)
        second.playMatch(toward: midpoint, completion: finish)
    }

    func playWin() {
        for index in 0..<22 {
            let node: SKNode
            if index.isMultiple(of: 2), let petalTexture {
                let petal = SKSpriteNode(texture: petalTexture, size: CGSize(width: 18, height: 18))
                petal.zRotation = CGFloat.random(in: 0...(2 * .pi))
                node = petal
            } else if let sparkleTexture {
                node = SKSpriteNode(texture: sparkleTexture, size: CGSize(width: 16, height: 16))
            } else {
                let spark = SKShapeNode(circleOfRadius: CGFloat.random(in: 2...4))
                spark.fillColor = SKColor(red: 0.95, green: 0.78, blue: 0.38, alpha: 1)
                spark.strokeColor = .clear
                node = spark
            }
            node.position = CGPoint(x: CGFloat.random(in: -40...40), y: CGFloat.random(in: -20...20))
            node.zPosition = 8_000
            addChild(node)
            let dx = CGFloat.random(in: -140...140)
            let dy = CGFloat.random(in: 40...180)
            node.run(.sequence([
                .group([
                    .moveBy(x: dx, y: dy, duration: 0.7),
                    .fadeOut(withDuration: 0.7),
                    .rotate(byAngle: CGFloat.random(in: -1.2...1.2), duration: 0.7),
                ]),
                .removeFromParent(),
            ]))
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard acceptingInput, let touch = touches.first else { return }
        let location = touch.location(in: self)
        let hit = tileNodes.values
            .filter { node in
                let local = CGPoint(x: location.x - node.position.x, y: location.y - node.position.y)
                return node.containsBody(local)
            }
            .max { $0.zPosition < $1.zPosition }

        if let hit {
            boardDelegate?.boardScene(self, didTap: hit.tileID)
        }
    }

    private func burst(at point: CGPoint) {
        for index in 0..<12 {
            let node: SKNode
            if index.isMultiple(of: 2), let petalTexture {
                let petal = SKSpriteNode(texture: petalTexture, size: CGSize(width: 14, height: 14))
                petal.zRotation = CGFloat.random(in: 0...(2 * .pi))
                node = petal
            } else if let sparkleTexture {
                node = SKSpriteNode(texture: sparkleTexture, size: CGSize(width: 12, height: 12))
            } else {
                let spark = SKShapeNode(circleOfRadius: CGFloat.random(in: 1.5...3.2))
                spark.fillColor = SKColor(red: 0.98, green: 0.86, blue: 0.48, alpha: 1)
                spark.strokeColor = .clear
                node = spark
            }
            node.position = point
            node.zPosition = 7_000
            addChild(node)
            let angle = CGFloat.random(in: 0...(2 * .pi))
            let distance = CGFloat.random(in: 18...46)
            node.run(.sequence([
                .group([
                    .moveBy(x: cos(angle) * distance, y: sin(angle) * distance, duration: 0.28),
                    .fadeOut(withDuration: 0.28),
                ]),
                .removeFromParent(),
            ]))
        }
    }
}
