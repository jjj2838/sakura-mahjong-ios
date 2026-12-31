import SceneKit
import UIKit

/// Chunky two-tone mahjong tile: jade foot, ivory body, printed top face.
@MainActor
final class Tile3DNode: SCNNode {
    let tileID: Int
    private(set) var faceID: String
    private let ivoryNode: SCNNode
    private let jadeNode: SCNNode
    private let faceNode: SCNNode
    private let glowNode: SCNNode
    private var sparkle: SCNParticleSystem?
    private(set) var isSelected = false
    private var hinted = false
    private var restPosition: SCNVector3

    init(tile: Tile, position: SIMD3<Float>) {
        tileID = tile.id
        faceID = tile.face
        restPosition = SCNVector3(position.x, position.y, position.z)

        let jade = SCNBox(
            width: CGFloat(Board3DMetrics.tileWidth),
            height: CGFloat(Board3DMetrics.jadeHeight),
            length: CGFloat(Board3DMetrics.tileDepth),
            chamferRadius: CGFloat(Board3DMetrics.chamfer)
        )
        jade.chamferSegmentCount = 10
        jade.materials = [Self.jadeMaterial()]
        jadeNode = SCNNode(geometry: jade)
        jadeNode.position = SCNVector3(0, Board3DMetrics.jadeHeight / 2, 0)

        let ivory = SCNBox(
            width: CGFloat(Board3DMetrics.tileWidth * 0.978),
            height: CGFloat(Board3DMetrics.ivoryHeight),
            length: CGFloat(Board3DMetrics.tileDepth * 0.982),
            chamferRadius: CGFloat(Board3DMetrics.chamfer * 0.92)
        )
        ivory.chamferSegmentCount = 10
        ivory.materials = [Self.ivoryMaterial()]
        ivoryNode = SCNNode(geometry: ivory)
        ivoryNode.position = SCNVector3(0, Board3DMetrics.jadeHeight + Board3DMetrics.ivoryHeight / 2, 0)

        let face = SCNPlane(
            width: CGFloat(Board3DMetrics.tileWidth - Board3DMetrics.faceInset * 2),
            height: CGFloat(Board3DMetrics.tileDepth - Board3DMetrics.faceInset * 2)
        )
        face.cornerRadius = 0.05
        face.materials = [Self.faceMaterial(faceID: tile.face)]
        faceNode = SCNNode(geometry: face)
        faceNode.eulerAngles.x = -.pi / 2
        faceNode.eulerAngles.z = .pi
        faceNode.position = SCNVector3(0, Board3DMetrics.tileHeight + 0.006, 0)

        let glow = SCNPlane(
            width: CGFloat(Board3DMetrics.tileWidth + 0.58),
            height: CGFloat(Board3DMetrics.tileDepth + 0.58)
        )
        glow.materials = [Self.glowMaterial()]
        glowNode = SCNNode(geometry: glow)
        glowNode.eulerAngles.x = -.pi / 2
        glowNode.position = SCNVector3(0, Board3DMetrics.tileHeight + 0.001, 0)
        glowNode.opacity = 0
        glowNode.castsShadow = false

        super.init()
        name = "tile-\(tile.id)"
        self.position = restPosition
        addChildNode(jadeNode)
        addChildNode(ivoryNode)
        addChildNode(faceNode)
        addChildNode(glowNode)
        castsShadow = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    func setFree(_ free: Bool) {
        let dim: CGFloat = free ? 1 : 0.82
        ivoryNode.geometry?.firstMaterial?.multiply.contents = UIColor(white: dim, alpha: 1)
        jadeNode.geometry?.firstMaterial?.multiply.contents = UIColor(white: dim, alpha: 1)
        faceNode.geometry?.firstMaterial?.multiply.contents = UIColor(white: free ? 1 : 0.88, alpha: 1)
    }

    func setSelected(_ selected: Bool) {
        isSelected = selected
        applyHighlight()
        let lift: Float = selected ? 0.08 : 0
        let target = SCNVector3(restPosition.x, restPosition.y + lift, restPosition.z)
        SCNTransaction.begin()
        SCNTransaction.animationDuration = 0.14
        position = target
        SCNTransaction.commit()
        if selected {
            attachSparkles()
        } else if !hinted {
            sparkle.map { removeParticleSystem($0) }
            sparkle = nil
        }
    }

    func setHinted(_ on: Bool) {
        hinted = on
        applyHighlight()
        if on {
            attachSparkles()
        } else if !isSelected {
            sparkle.map { removeParticleSystem($0) }
            sparkle = nil
        }
    }

    func refreshFace(_ faceID: String) {
        guard self.faceID != faceID else { return }
        self.faceID = faceID
        faceNode.geometry?.firstMaterial?.diffuse.contents = TileArt.topImage(faceID: faceID)
        setHinted(false)
        setSelected(false)
    }

    func playBlocked() {
        let shake = SCNAction.sequence([
            SCNAction.moveBy(x: -0.045, y: 0, z: 0, duration: 0.04),
            SCNAction.moveBy(x: 0.09, y: 0, z: 0, duration: 0.06),
            SCNAction.moveBy(x: -0.045, y: 0, z: 0, duration: 0.04),
        ])
        runAction(shake)
    }

    func playMatch(completion: @escaping @MainActor () -> Void) {
        glowNode.opacity = 1
        ivoryNode.geometry?.firstMaterial?.emission.contents = UIColor(red: 1, green: 0.84, blue: 0.42, alpha: 1)
        attachSparkles()
        let rise = SCNAction.group([
            SCNAction.moveBy(x: 0, y: 0.28, z: 0, duration: 0.18),
            SCNAction.scale(to: 1.08, duration: 0.18),
        ])
        rise.timingMode = .easeOut
        let fade = SCNAction.fadeOut(duration: 0.16)
        runAction(.sequence([rise, fade])) {
            Task { @MainActor in
                self.removeFromParentNode()
                completion()
            }
        }
    }

    func updateRestPosition(_ position: SIMD3<Float>) {
        restPosition = SCNVector3(position.x, position.y, position.z)
        if !isSelected {
            self.position = restPosition
        }
    }

    private func applyHighlight() {
        let on = isSelected || hinted
        glowNode.opacity = on ? 1 : 0
        ivoryNode.geometry?.firstMaterial?.emission.contents = on
            ? UIColor(red: 0.38, green: 0.26, blue: 0.08, alpha: 1)
            : UIColor.black
        faceNode.geometry?.firstMaterial?.emission.contents = on
            ? UIColor(red: 0.22, green: 0.16, blue: 0.04, alpha: 1)
            : UIColor.black
        jadeNode.geometry?.firstMaterial?.emission.contents = on
            ? UIColor(red: 0.18, green: 0.14, blue: 0.04, alpha: 1)
            : UIColor.black
    }

    private func attachSparkles() {
        guard sparkle == nil else { return }
        let system = Board3DScene.sparkleSystem(birthRate: 22, life: 0.55)
        addParticleSystem(system)
        sparkle = system
    }

    private static func ivoryMaterial() -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = UIColor(red: 0.918, green: 0.882, blue: 0.828, alpha: 1)
        material.roughness.contents = 0.28
        material.metalness.contents = 0.02
        material.specular.contents = UIColor(white: 0.55, alpha: 1)
        material.locksAmbientWithDiffuse = true
        return material
    }

    private static func jadeMaterial() -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = UIColor(red: 0.062, green: 0.092, blue: 0.052, alpha: 1)
        material.roughness.contents = 0.46
        material.metalness.contents = 0.02
        material.locksAmbientWithDiffuse = true
        return material
    }

    private static func faceMaterial(faceID: String) -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = TileArt.topImage(faceID: faceID)
        material.roughness.contents = 0.36
        material.metalness.contents = 0.0
        material.isDoubleSided = false
        return material
    }

    private static func glowMaterial() -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .constant
        material.diffuse.contents = Board3DTextures.glow
        material.emission.contents = Board3DTextures.glow
        material.transparent.contents = Board3DTextures.glow
        material.blendMode = .add
        material.writesToDepthBuffer = false
        material.isDoubleSided = true
        return material
    }
}
