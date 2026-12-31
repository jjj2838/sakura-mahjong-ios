import Foundation
import simd

/// Shared 3D board parameters. Preview renders in `scripts/scene3d.json` use the same numbers.
enum Board3DMetrics {
    static let tileWidth: Float = 1.0
    static let tileDepth: Float = 843.0 / 600.0
    static let tileHeight: Float = 0.88
    static let jadeHeight: Float = 0.36
    static let ivoryHeight: Float = 0.52
    static let tileGap: Float = 0.010
    static let chamfer: Float = 0.09
    static let faceInset: Float = 0.055

    static let pedestalHeight: Float = 0.40
    static let pedestalBaseHeight: Float = 0.16
    static let pedestalMargin: Float = 0.18
    static let pedestalLip: Float = 0.14
    static let pedestalChamfer: Float = 0.04
    static let sandY: Float = -0.01

    static let cameraTiltDegrees: Float = 38
    static let cameraFOV: Float = 28
    static let cameraFill: Float = 0.982
    static let cameraLookLift: Float = 0.18
    static let cameraPlayTop: Float = 0.112
    static let cameraPlayBottom: Float = 0.172

    static let keyLightIntensity: Float = 1180
    static let fillLightIntensity: Float = 150
    static let ambientIntensity: Float = 78

    static var pitchX: Float { tileWidth + tileGap }
    static var pitchZ: Float { tileDepth + tileGap }
    static var cameraTiltRadians: Float { cameraTiltDegrees * .pi / 180 }

    static func rawPosition(x: Int, y: Int, z: Int) -> SIMD3<Float> {
        SIMD3(
            Float(x) / 2 * pitchX,
            pedestalHeight + Float(z) * tileHeight,
            Float(y) / 2 * pitchZ
        )
    }

    static func bounds(of tiles: [Tile]) -> (min: SIMD3<Float>, max: SIMD3<Float>, center: SIMD3<Float>) {
        var minP = SIMD3<Float>(repeating: .greatestFiniteMagnitude)
        var maxP = SIMD3<Float>(repeating: -.greatestFiniteMagnitude)
        for tile in tiles where !tile.removed {
            let origin = rawPosition(x: tile.x, y: tile.y, z: tile.z)
            minP = simd_min(minP, origin + SIMD3(-tileWidth / 2, 0, -tileDepth / 2))
            maxP = simd_max(maxP, origin + SIMD3(tileWidth / 2, tileHeight, tileDepth / 2))
        }
        if minP.x > maxP.x {
            minP = .zero
            maxP = SIMD3(tileWidth, tileHeight, tileDepth)
        }
        return (minP, maxP, (minP + maxP) * 0.5)
    }

    static func worldPosition(for tile: Tile, center: SIMD3<Float>) -> SIMD3<Float> {
        let raw = rawPosition(x: tile.x, y: tile.y, z: tile.z)
        return SIMD3(raw.x - center.x, raw.y, raw.z - center.z)
    }
}
