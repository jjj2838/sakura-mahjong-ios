import CoreGraphics
import Foundation

/// Shared board framing so SpriteKit and preview renders use the same tile scale,
/// row pitch, and up-left layer offset.
enum BoardMetrics {
    static let bodyAspect: CGFloat = TileArt.bodyInset.height / TileArt.bodyInset.width
    /// Rows sit flush so each tile's jade foot stays visible without a sand gap.
    static let rowGap: CGFloat = 0.012
    /// Upper layers sit up and to the left, revealing jade sides and the tiles below.
    static let layerShiftX: CGFloat = 0.20
    static let layerShiftY: CGFloat = 0.17
    static let sidePadding: CGFloat = 4
    static let verticalPadding: CGFloat = 6
    /// Extra span so tile shadows stay inside the play area.
    static let shadowPad: CGFloat = 0.08

    struct Layout {
        var bodySize: CGSize
        var canvasSize: CGSize
        var unitX: CGFloat
        var unitY: CGFloat
        var origin: CGPoint
        var layerShift: CGSize
    }

    static func layout(tiles: [Tile], sceneSize: CGSize) -> Layout {
        let availableWidth = max(1, sceneSize.width - sidePadding * 2)
        let availableHeight = max(1, sceneSize.height - verticalPadding * 2)
        let halfHeight = bodyAspect / 2

        var minX = CGFloat.greatestFiniteMagnitude
        var maxX = -CGFloat.greatestFiniteMagnitude
        var minY = CGFloat.greatestFiniteMagnitude
        var maxY = -CGFloat.greatestFiniteMagnitude
        for tile in tiles {
            let center = unitCenter(x: tile.x, y: tile.y, z: tile.z)
            minX = min(minX, center.x - 0.5)
            maxX = max(maxX, center.x + 0.5)
            minY = min(minY, center.y - halfHeight)
            maxY = max(maxY, center.y + halfHeight)
        }

        let spanX = max(0.001, maxX - minX + shadowPad)
        let spanY = max(0.001, maxY - minY + shadowPad)
        let bodyWidth = max(28, min(availableWidth / spanX, availableHeight / spanY))
        let bodyHeight = bodyWidth * bodyAspect
        let bodySize = CGSize(width: bodyWidth, height: bodyHeight)
        let canvasSize = TileArt.canvasSize(forBodyWidth: bodyWidth)
        let unitX = bodyWidth / 2
        let unitY = bodyHeight * (1 + rowGap) / 2
        let layerShift = CGSize(width: bodyWidth * layerShiftX, height: bodyHeight * layerShiftY)

        // Center the stacked silhouette on the scene origin.
        let origin = CGPoint(
            x: -((minX + maxX) / 2) * bodyWidth,
            y: -((minY + maxY) / 2) * bodyWidth
        )
        return Layout(
            bodySize: bodySize,
            canvasSize: canvasSize,
            unitX: unitX,
            unitY: unitY,
            origin: origin,
            layerShift: layerShift
        )
    }

    static func point(for tile: Tile, layout: Layout) -> CGPoint {
        let center = unitCenter(x: tile.x, y: tile.y, z: tile.z)
        return CGPoint(
            x: layout.origin.x + center.x * layout.bodySize.width,
            y: layout.origin.y + center.y * layout.bodySize.width
        )
    }

    /// Tile center in body-width units. Y grows upward, matching SpriteKit.
    static func unitCenter(x: Int, y: Int, z: Int) -> CGPoint {
        CGPoint(
            x: CGFloat(x) / 2 - CGFloat(z) * layerShiftX,
            y: -CGFloat(y) / 2 * bodyAspect * (1 + rowGap) + CGFloat(z) * layerShiftY * bodyAspect
        )
    }
}
