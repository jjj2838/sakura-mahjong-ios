import SpriteKit

/// A tile drawn as stacked sprites on the shared 792×1035 canvas:
/// shadow, ivory base, face art, then a selection highlight.
final class TileNode: SKNode {
    let tileID: Int
    private let shadow: SKSpriteNode
    private let base: SKSpriteNode
    private let face: SKSpriteNode
    private let highlight: SKSpriteNode
    private let canvasSize: CGSize
    private(set) var isSelected = false

    init(tile: Tile, canvasSize: CGSize) {
        tileID = tile.id
        self.canvasSize = canvasSize
        shadow = SKSpriteNode(texture: TileArt.shadowTexture(), size: canvasSize)
        base = SKSpriteNode(texture: TileArt.baseTexture(), size: canvasSize)
        face = SKSpriteNode(texture: TileArt.faceTexture(faceID: tile.face), size: canvasSize)
        highlight = SKSpriteNode(texture: TileArt.highlightTexture(), size: canvasSize)
        super.init()

        shadow.zPosition = 0
        base.zPosition = 1
        face.zPosition = 2
        highlight.zPosition = 3
        highlight.alpha = 0
        highlight.blendMode = .add
        // Drop a soft shadow down-right so stacked tiles read as sitting on the layer below.
        shadow.position = CGPoint(x: canvasSize.width * 0.042, y: -canvasSize.height * 0.068)
        shadow.alpha = tile.z == 0 ? 0.42 : 0.78

        addChild(shadow)
        addChild(base)
        addChild(face)
        addChild(highlight)
        name = "tile-\(tile.id)"
        isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    /// Body rectangle in this node's local space. Canvas padding is ignored for taps.
    var bodyRect: CGRect {
        let width = canvasSize.width * TileArt.bodyWidthFraction
        let height = canvasSize.height * TileArt.bodyHeightFraction
        return CGRect(x: -width / 2, y: -height / 2, width: width, height: height)
    }

    func containsBody(_ point: CGPoint) -> Bool {
        bodyRect.insetBy(dx: -2, dy: -2).contains(point)
    }

    func setSelected(_ selected: Bool) {
        isSelected = selected
        highlight.alpha = selected ? 1 : (highlight.alpha > 0 && !selected ? highlight.alpha : 0)
        if selected {
            highlight.alpha = 1
        } else if action(forKey: "hint") == nil {
            highlight.alpha = 0
        }
        let lift: CGFloat = selected ? 10 : 0
        let move = SKAction.moveTo(y: lift, duration: 0.12)
        move.timingMode = .easeOut
        base.run(move)
        face.run(move)
        highlight.run(move)
        run(SKAction.scale(to: selected ? 1.05 : 1.0, duration: 0.12))
    }

    func setHinted(_ hinted: Bool) {
        removeAction(forKey: "hint")
        guard hinted else {
            if !isSelected { highlight.alpha = 0 }
            return
        }
        highlight.alpha = 1
        let pulse = SKAction.sequence([
            SKAction.fadeAlpha(to: 0.45, duration: 0.28),
            SKAction.fadeAlpha(to: 1, duration: 0.28),
        ])
        highlight.run(SKAction.repeatForever(pulse), withKey: "hint")
    }

    func refreshFace(_ faceID: String) {
        face.texture = TileArt.faceTexture(faceID: faceID)
        setHinted(false)
        setSelected(false)
    }

    func playBlocked() {
        let shake = SKAction.sequence([
            SKAction.moveBy(x: -4, y: 0, duration: 0.04),
            SKAction.moveBy(x: 8, y: 0, duration: 0.06),
            SKAction.moveBy(x: -4, y: 0, duration: 0.04),
        ])
        run(shake)
    }

    func playMatch(toward point: CGPoint, completion: @escaping () -> Void) {
        zPosition = 5_000
        let move = SKAction.move(to: point, duration: 0.18)
        move.timingMode = .easeIn
        let group = SKAction.group([
            move,
            SKAction.scale(to: 1.12, duration: 0.18),
            SKAction.fadeOut(withDuration: 0.2),
        ])
        run(group) { [weak self] in
            self?.removeFromParent()
            completion()
        }
    }
}
