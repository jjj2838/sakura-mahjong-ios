import SceneKit
import UIKit
import simd

@MainActor
protocol Board3DSceneDelegate: AnyObject {
    func boardScene(_ scene: Board3DScene, didTap tileID: Int)
}

/// Perspective SceneKit board: stacked tiles on a stone pedestal over raked sand.
@MainActor
final class Board3DScene: SCNScene {
    weak var boardDelegate: Board3DSceneDelegate?

    let cameraNode = SCNNode()
    private let boardRoot = SCNNode()
    private let pedestalNode = SCNNode()
    private let pedestalBaseNode = SCNNode()
    private let sandNode = SCNNode()
    private var tileNodes: [Int: Tile3DNode] = [:]
    private var acceptingInput = true
    private var lastTiles: [Tile] = []
    private var lastSelected: Int?
    private var lastHint: MatchPair?
    private var viewSize = CGSize(width: 390, height: 640)

    override init() {
        super.init()
        background.contents = AssetLookup.image(named: "bg_zen_garden") ?? UIColor(red: 0.93, green: 0.78, blue: 0.62, alpha: 1)
        rootNode.addChildNode(boardRoot)
        configureCamera()
        configureLights()
        configureSand()
        configurePedestal()
        configurePetals()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    func resize(to size: CGSize) {
        guard size.width > 1, size.height > 1 else { return }
        viewSize = size
        if !lastTiles.isEmpty {
            fitCamera(tiles: lastTiles.filter { !$0.removed })
        }
    }

    func render(tiles: [Tile], selectedID: Int?, hint: MatchPair?) {
        lastTiles = tiles
        lastSelected = selectedID
        lastHint = hint
        acceptingInput = true

        let live = tiles.filter { !$0.removed }
        let liveIDs = Set(live.map(\.id))
        for (id, node) in tileNodes where !liveIDs.contains(id) {
            node.removeFromParentNode()
            tileNodes[id] = nil
        }

        let bounds = Board3DMetrics.bounds(of: live)
        layoutPedestal(tiles: live, center: bounds.center)

        for tile in live {
            let world = Board3DMetrics.worldPosition(for: tile, center: bounds.center)
            if let node = tileNodes[tile.id] {
                node.updateRestPosition(world)
                node.refreshFace(tile.face)
            } else {
                let node = Tile3DNode(tile: tile, position: world)
                boardRoot.addChildNode(node)
                tileNodes[tile.id] = node
            }
            tileNodes[tile.id]?.setFree(BoardRules.isFree(tile, among: tiles))
        }

        setSelected(selectedID)
        if let hint {
            showHint(hint)
        }
        fitCamera(tiles: live)
    }

    func setSelected(_ id: Int?) {
        lastSelected = id
        for (tileID, node) in tileNodes {
            node.setSelected(tileID == id)
        }
    }

    func showHint(_ pair: MatchPair) {
        lastHint = pair
        tileNodes[pair.first]?.setHinted(true)
        tileNodes[pair.second]?.setHinted(true)
    }

    func playBlocked(_ id: Int) {
        tileNodes[id]?.playBlocked()
    }

    func playMatch(_ pair: MatchPair, completion: @escaping @MainActor () -> Void) {
        acceptingInput = false
        guard let first = tileNodes[pair.first], let second = tileNodes[pair.second] else {
            acceptingInput = true
            completion()
            return
        }
        burst(at: midpoint(first.worldPosition, second.worldPosition))
        var remaining = 2
        let finish: @MainActor () -> Void = { [weak self] in
            remaining -= 1
            if remaining == 0 {
                self?.tileNodes[pair.first] = nil
                self?.tileNodes[pair.second] = nil
                self?.acceptingInput = true
                completion()
            }
        }
        first.playMatch(completion: finish)
        second.playMatch(completion: finish)
    }

    func playWin() {
        burst(at: SCNVector3(0, Board3DMetrics.pedestalHeight + 0.6, 0), count: 28)
    }

    func tileID(at point: CGPoint, in view: SCNView) -> Int? {
        guard acceptingInput else { return nil }
        let hits = view.hitTest(point, options: [
            .searchMode: SCNHitTestSearchMode.closest.rawValue,
            .ignoreHiddenNodes: true,
        ])
        for hit in hits {
            if let id = Self.tileID(from: hit.node) {
                return id
            }
        }
        return nil
    }

    static func tileID(from node: SCNNode) -> Int? {
        var current: SCNNode? = node
        while let candidate = current {
            if let name = candidate.name, name.hasPrefix("tile-"), let id = Int(name.dropFirst(5)) {
                return id
            }
            current = candidate.parent
        }
        return nil
    }

    static func sparkleSystem(birthRate: CGFloat, life: CGFloat) -> SCNParticleSystem {
        let system = SCNParticleSystem()
        system.particleImage = AssetLookup.image(named: "sparkle_particle")
        system.birthRate = birthRate
        system.particleLifeSpan = life
        system.particleLifeSpanVariation = life * 0.3
        system.emitterShape = SCNSphere(radius: 0.32)
        system.birthLocation = .volume
        system.emittingDirection = SCNVector3(0, 1, 0)
        system.spreadingAngle = 80
        system.particleVelocity = 0.18
        system.particleVelocityVariation = 0.08
        system.particleSize = 0.07
        system.particleSizeVariation = 0.03
        system.particleColor = UIColor(red: 1, green: 0.86, blue: 0.42, alpha: 1)
        system.blendMode = .additive
        system.isLightingEnabled = false
        system.orientationMode = .billboardScreenAligned
        return system
    }

    private func configureCamera() {
        let camera = SCNCamera()
        camera.usesOrthographicProjection = false
        camera.fieldOfView = CGFloat(Board3DMetrics.cameraFOV)
        camera.projectionDirection = .horizontal
        camera.zNear = 0.08
        camera.zFar = 240
        camera.wantsHDR = true
        camera.bloomIntensity = 0.48
        camera.bloomThreshold = 0.72
        camera.bloomBlurRadius = 14
        camera.wantsExposureAdaptation = false
        camera.exposureOffset = -0.12
        camera.screenSpaceAmbientOcclusionIntensity = 1.15
        camera.screenSpaceAmbientOcclusionRadius = 0.34
        camera.screenSpaceAmbientOcclusionBias = 0.012
        cameraNode.camera = camera
        cameraNode.name = "camera"
        rootNode.addChildNode(cameraNode)
    }

    private func configureLights() {
        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = CGFloat(Board3DMetrics.ambientIntensity)
        ambient.light?.color = UIColor(red: 0.92, green: 0.84, blue: 0.72, alpha: 1)
        rootNode.addChildNode(ambient)

        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .directional
        key.light?.intensity = CGFloat(Board3DMetrics.keyLightIntensity)
        key.light?.color = UIColor(red: 1.0, green: 0.93, blue: 0.80, alpha: 1)
        key.light?.castsShadow = true
        key.light?.shadowMode = .deferred
        key.light?.shadowSampleCount = 32
        key.light?.shadowRadius = 10
        key.light?.shadowMapSize = CGSize(width: 2048, height: 2048)
        key.light?.shadowColor = UIColor(white: 0, alpha: 0.48)
        key.light?.automaticallyAdjustsShadowProjection = true
        key.position = SCNVector3(6.4, 8.2, 2.6)
        key.look(at: SCNVector3(0, 0.2, 0))
        rootNode.addChildNode(key)

        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light?.type = .directional
        fill.light?.intensity = CGFloat(Board3DMetrics.fillLightIntensity)
        fill.light?.color = UIColor(red: 0.70, green: 0.80, blue: 0.94, alpha: 1)
        fill.light?.castsShadow = false
        fill.position = SCNVector3(-4.8, 5.0, 2.2)
        fill.look(at: SCNVector3(0, 0.2, 0))
        rootNode.addChildNode(fill)
    }

    private func configureSand() {
        let plane = SCNPlane(width: 48, height: 48)
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = Board3DTextures.sand
        material.diffuse.wrapS = .repeat
        material.diffuse.wrapT = .repeat
        material.diffuse.contentsTransform = SCNMatrix4MakeScale(7, 7, 1)
        material.roughness.contents = 0.90
        material.metalness.contents = 0
        plane.materials = [material]
        sandNode.geometry = plane
        sandNode.eulerAngles.x = -.pi / 2
        sandNode.position = SCNVector3(0, Board3DMetrics.sandY, 0)
        sandNode.castsShadow = false
        // Soft overlay so tile shadows land on the painted garden sand.
        sandNode.opacity = 0.28
        rootNode.addChildNode(sandNode)
    }

    private func stoneMaterial() -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = Board3DTextures.stone
        material.roughness.contents = 0.78
        material.metalness.contents = 0.02
        return material
    }

    private func configurePedestal() {
        let material = stoneMaterial()
        let top = SCNBox(width: 8, height: CGFloat(Board3DMetrics.pedestalHeight - Board3DMetrics.pedestalBaseHeight), length: 8, chamferRadius: CGFloat(Board3DMetrics.pedestalChamfer))
        top.chamferSegmentCount = 6
        top.materials = [material]
        pedestalNode.geometry = top
        pedestalNode.castsShadow = true
        rootNode.addChildNode(pedestalNode)

        let base = SCNBox(width: 8.3, height: CGFloat(Board3DMetrics.pedestalBaseHeight), length: 8.3, chamferRadius: CGFloat(Board3DMetrics.pedestalChamfer * 0.8))
        base.chamferSegmentCount = 5
        base.materials = [material]
        pedestalBaseNode.geometry = base
        pedestalBaseNode.castsShadow = true
        rootNode.addChildNode(pedestalBaseNode)
    }

    private func configurePetals() {
        let petals = SCNParticleSystem()
        petals.particleImage = AssetLookup.image(named: "petal_particle")
        petals.birthRate = 9
        petals.particleLifeSpan = 10
        petals.particleLifeSpanVariation = 2
        petals.emitterShape = SCNBox(width: 10, height: 0.2, length: 8, chamferRadius: 0)
        petals.birthLocation = .volume
        petals.emittingDirection = SCNVector3(0.15, -1, 0.05)
        petals.spreadingAngle = 28
        petals.particleVelocity = 0.32
        petals.particleVelocityVariation = 0.12
        petals.particleAngularVelocity = 40
        petals.particleAngularVelocityVariation = 30
        petals.particleSize = 0.14
        petals.particleSizeVariation = 0.05
        petals.acceleration = SCNVector3(0.04, -0.05, 0.02)
        petals.blendMode = .alpha
        petals.isLightingEnabled = false
        petals.orientationMode = .free
        let emitter = SCNNode()
        emitter.position = SCNVector3(0, 4.6, -1.2)
        emitter.addParticleSystem(petals)
        rootNode.addChildNode(emitter)
    }

    private func layoutPedestal(tiles: [Tile], center: SIMD3<Float>) {
        let material = pedestalNode.geometry?.firstMaterial ?? stoneMaterial()
        let baseHull = Self.footprintOutline(
            tiles: tiles,
            center: center,
            margin: Board3DMetrics.pedestalMargin + Board3DMetrics.pedestalLip
        )
        let topHull = Self.footprintOutline(
            tiles: tiles,
            center: center,
            margin: Board3DMetrics.pedestalMargin
        )
        pedestalBaseNode.geometry = Self.slabGeometry(hull: baseHull, height: Board3DMetrics.pedestalBaseHeight, material: material)
        pedestalBaseNode.position = SCNVector3(0, 0, 0)
        pedestalNode.geometry = Self.slabGeometry(
            hull: topHull,
            height: Board3DMetrics.pedestalHeight - Board3DMetrics.pedestalBaseHeight,
            material: material
        )
        pedestalNode.position = SCNVector3(0, Board3DMetrics.pedestalBaseHeight, 0)
    }

    /// Outer contour of the tile footprint, expanded by `margin`, so the stone tray follows stair-steps.
    static func footprintOutline(tiles: [Tile], center: SIMD3<Float>, margin: Float) -> [SIMD2<Float>] {
        let cell: Float = 0.05
        var rects: [(Float, Float, Float, Float)] = []
        for tile in tiles where !tile.removed {
            let origin = worldXZ(tile, center: center)
            let hw = Board3DMetrics.tileWidth / 2 + margin
            let hd = Board3DMetrics.tileDepth / 2 + margin
            rects.append((origin.x - hw, origin.x + hw, origin.y - hd, origin.y + hd))
        }
        guard !rects.isEmpty else { return [] }
        let minX = rects.map(\.0).min()! - cell
        let maxX = rects.map(\.1).max()! + cell
        let minZ = rects.map(\.2).min()! - cell
        let maxZ = rects.map(\.3).max()! + cell
        let cols = max(2, Int(ceil((maxX - minX) / cell)) + 1)
        let rows = max(2, Int(ceil((maxZ - minZ) / cell)) + 1)
        var filled = Array(repeating: Array(repeating: false, count: cols), count: rows)
        for row in 0..<rows {
            let z = minZ + (Float(row) + 0.5) * cell
            for col in 0..<cols {
                let x = minX + (Float(col) + 0.5) * cell
                filled[row][col] = rects.contains { x >= $0.0 && x <= $0.1 && z >= $0.2 && z <= $0.3 }
            }
        }

        var outgoing: [Int64: [Int64]] = [:]
        func key(_ x: Int, _ z: Int) -> Int64 { (Int64(x) << 32) | Int64(UInt32(bitPattern: Int32(z))) }
        func addEdge(_ x0: Int, _ z0: Int, _ x1: Int, _ z1: Int) {
            outgoing[key(x0, z0), default: []].append(key(x1, z1))
        }
        for row in 0..<rows {
            for col in 0..<cols where filled[row][col] {
                if row == 0 || !filled[row - 1][col] { addEdge(col, row, col + 1, row) }
                if col == cols - 1 || !filled[row][col + 1] { addEdge(col + 1, row, col + 1, row + 1) }
                if row == rows - 1 || !filled[row + 1][col] { addEdge(col + 1, row + 1, col, row + 1) }
                if col == 0 || !filled[row][col - 1] { addEdge(col, row + 1, col, row) }
            }
        }
        guard let start = outgoing.keys.min() else { return [] }
        var loop: [Int64] = [start]
        var current = start
        var guardCount = 0
        while guardCount < cols * rows * 4 {
            guardCount += 1
            guard var nexts = outgoing[current], let next = nexts.first else { break }
            nexts.removeFirst()
            outgoing[current] = nexts
            if next == start { break }
            loop.append(next)
            current = next
        }

        var points: [SIMD2<Float>] = loop.map { packed in
            let x = Int(packed >> 32)
            let z = Int(Int32(bitPattern: UInt32(truncatingIfNeeded: packed)))
            return SIMD2(minX + Float(x) * cell, minZ + Float(z) * cell)
        }
        return simplify(points)
    }

    private static func worldXZ(_ tile: Tile, center: SIMD3<Float>) -> SIMD2<Float> {
        let raw = Board3DMetrics.rawPosition(x: tile.x, y: tile.y, z: tile.z)
        return SIMD2(raw.x - center.x, raw.z - center.z)
    }

    private static func simplify(_ points: [SIMD2<Float>]) -> [SIMD2<Float>] {
        guard points.count > 3 else { return points }
        var kept: [SIMD2<Float>] = []
        for index in points.indices {
            let prev = points[(index + points.count - 1) % points.count]
            let current = points[index]
            let next = points[(index + 1) % points.count]
            let ax = current.x - prev.x
            let ay = current.y - prev.y
            let bx = next.x - current.x
            let by = next.y - current.y
            if abs(ax * by - ay * bx) > 0.0004 {
                kept.append(current)
            }
        }
        return kept.count >= 3 ? kept : points
    }

    private static func slabGeometry(hull: [SIMD2<Float>], height: Float, material: SCNMaterial) -> SCNGeometry {
        var vertices: [SCNVector3] = []
        var normals: [SCNVector3] = []
        var indices: [Int32] = []

        func addTriangle(_ a: SCNVector3, _ b: SCNVector3, _ c: SCNVector3) {
            let ux = b.x - a.x, uy = b.y - a.y, uz = b.z - a.z
            let vx = c.x - a.x, vy = c.y - a.y, vz = c.z - a.z
            var nx = uy * vz - uz * vy
            var ny = uz * vx - ux * vz
            var nz = ux * vy - uy * vx
            let length = max(0.0001, sqrt(nx * nx + ny * ny + nz * nz))
            nx /= length; ny /= length; nz /= length
            let normal = SCNVector3(nx, ny, nz)
            let base = Int32(vertices.count)
            vertices.append(contentsOf: [a, b, c])
            normals.append(contentsOf: [normal, normal, normal])
            indices.append(contentsOf: [base, base + 1, base + 2])
        }

        if hull.count >= 3 {
            for i in 1..<(hull.count - 1) {
                let a = hull[0], b = hull[i], c = hull[i + 1]
                addTriangle(
                    SCNVector3(a.x, 0, a.y),
                    SCNVector3(b.x, 0, b.y),
                    SCNVector3(c.x, 0, c.y)
                )
                addTriangle(
                    SCNVector3(a.x, height, a.y),
                    SCNVector3(c.x, height, c.y),
                    SCNVector3(b.x, height, b.y)
                )
            }
        }
        for i in 0..<hull.count {
            let a = hull[i]
            let b = hull[(i + 1) % hull.count]
            let a0 = SCNVector3(a.x, 0, a.y)
            let b0 = SCNVector3(b.x, 0, b.y)
            let a1 = SCNVector3(a.x, height, a.y)
            let b1 = SCNVector3(b.x, height, b.y)
            addTriangle(a0, b0, b1)
            addTriangle(a0, b1, a1)
        }

        let geometry = SCNGeometry(
            sources: [
                SCNGeometrySource(vertices: vertices),
                SCNGeometrySource(normals: normals),
            ],
            elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)]
        )
        geometry.materials = [material]
        return geometry
    }

    private func fitCamera(tiles: [Tile]) {
        guard !tiles.isEmpty else { return }
        let bounds = Board3DMetrics.bounds(of: tiles)
        var look = SCNVector3(0, Board3DMetrics.cameraLookLift + (bounds.max.y - bounds.min.y) * 0.22, 0)
        let tilt = Board3DMetrics.cameraTiltRadians
        let aspect = Float(max(viewSize.width, 1) / max(viewSize.height, 1))
        let fov = Board3DMetrics.cameraFOV * .pi / 180
        let fill = Board3DMetrics.cameraFill
        let playTop = 1 - Board3DMetrics.cameraPlayTop * 2
        let playBottom = -1 + Board3DMetrics.cameraPlayBottom * 2
        let corners = Self.corners(bounds: bounds)

        func place(_ distance: Float, lookAt: SCNVector3) {
            cameraNode.position = SCNVector3(
                0,
                lookAt.y + distance * cos(tilt),
                lookAt.z + distance * sin(tilt)
            )
            cameraNode.look(at: lookAt)
        }

        func overflow(_ distance: Float, lookAt: SCNVector3) -> Bool {
            place(distance, lookAt: lookAt)
            var minX: Float = 1
            var maxX: Float = -1
            var minY: Float = 1
            var maxY: Float = -1
            for corner in corners {
                guard let ndc = project(corner, aspect: aspect, fov: fov) else { return true }
                minX = min(minX, ndc.x)
                maxX = max(maxX, ndc.x)
                minY = min(minY, ndc.y)
                maxY = max(maxY, ndc.y)
            }
            // Prefer filling the screen width; only pull back if the stack leaves the play band.
            let widthOverflow = minX < -fill || maxX > fill
            let heightOverflow = maxY > playTop || minY < playBottom
            return widthOverflow || heightOverflow
        }

        var lo: Float = 5
        var hi: Float = 52
        var best: Float = hi
        for _ in 0..<22 {
            let mid = (lo + hi) / 2
            if overflow(mid, lookAt: look) {
                lo = mid
            } else {
                best = mid
                hi = mid
            }
        }

        // Recenter the stack in the play band between the HUD and the action bar.
        place(best, lookAt: look)
        var minY: Float = 1
        var maxY: Float = -1
        for corner in corners {
            if let ndc = project(corner, aspect: aspect, fov: fov) {
                minY = min(minY, ndc.y)
                maxY = max(maxY, ndc.y)
            }
        }
        let targetMid = (playTop + playBottom) / 2
        let currentMid = (minY + maxY) / 2
        look.y += (targetMid - currentMid) * 0.55
        // Sit the stack a little lower, closer to the action bar, like the concept.
        look.y += 0.18
        _ = overflow(best, lookAt: look)
        place(best, lookAt: look)
    }

    private func project(_ world: SIMD3<Float>, aspect: Float, fov: Float) -> SIMD2<Float>? {
        let view = cameraNode.simdWorldTransform.inverse
        let local = view * SIMD4(world.x, world.y, world.z, 1)
        if local.z >= -0.05 { return nil }
        let f = 1 / tan(fov / 2)
        let x = (local.x * f) / -local.z
        let y = (local.y * f * aspect) / -local.z
        return SIMD2(x, y)
    }

    private static func corners(bounds: (min: SIMD3<Float>, max: SIMD3<Float>, center: SIMD3<Float>)) -> [SIMD3<Float>] {
        let pad: Float = 0.06
        let minX = bounds.min.x - bounds.center.x - pad
        let maxX = bounds.max.x - bounds.center.x + pad
        let minZ = bounds.min.z - bounds.center.z - pad
        let maxZ = bounds.max.z - bounds.center.z + pad
        let minY: Float = 0
        let maxY = bounds.max.y + 0.06
        return [
            SIMD3(minX, minY, minZ), SIMD3(maxX, minY, minZ),
            SIMD3(minX, minY, maxZ), SIMD3(maxX, minY, maxZ),
            SIMD3(minX, maxY, minZ), SIMD3(maxX, maxY, minZ),
            SIMD3(minX, maxY, maxZ), SIMD3(maxX, maxY, maxZ),
        ]
    }

    private func burst(at position: SCNVector3, count: Int = 16) {
        let sparkles = Self.sparkleSystem(birthRate: CGFloat(count * 8), life: 0.42)
        sparkles.loops = false
        sparkles.emissionDuration = 0.08
        let sparkleNode = SCNNode()
        sparkleNode.position = position
        sparkleNode.addParticleSystem(sparkles)
        rootNode.addChildNode(sparkleNode)

        let petals = SCNParticleSystem()
        petals.particleImage = AssetLookup.image(named: "petal_particle")
        petals.birthRate = CGFloat(count * 4)
        petals.emissionDuration = 0.08
        petals.loops = false
        petals.particleLifeSpan = 0.55
        petals.emitterShape = SCNSphere(radius: 0.12)
        petals.spreadingAngle = 180
        petals.particleVelocity = 0.7
        petals.particleSize = 0.09
        petals.blendMode = .alpha
        petals.isLightingEnabled = false
        let petalNode = SCNNode()
        petalNode.position = position
        petalNode.addParticleSystem(petals)
        rootNode.addChildNode(petalNode)

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_100_000_000)
            sparkleNode.removeFromParentNode()
            petalNode.removeFromParentNode()
        }
    }

    private func midpoint(_ a: SCNVector3, _ b: SCNVector3) -> SCNVector3 {
        SCNVector3((a.x + b.x) / 2, (a.y + b.y) / 2 + 0.2, (a.z + b.z) / 2)
    }
}
