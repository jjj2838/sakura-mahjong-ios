import SpriteKit
import UIKit

/// Layered tile art on the 792×1035 canvas. Catalog PNGs win when present.
enum TileArt {
    static let canvasSize = CGSize(width: 792, height: 1035)
    /// Opaque body inside the canvas, inset 96px: (96, 96, 696, 939).
    static let bodyInset = CGRect(x: 96, y: 96, width: 600, height: 843)
    static let bodySize = CGSize(width: 60, height: 84)

    static var canvasAspect: CGFloat { canvasSize.height / canvasSize.width }
    static var bodyWidthFraction: CGFloat { bodyInset.width / canvasSize.width }
    static var bodyHeightFraction: CGFloat { bodyInset.height / canvasSize.height }

    static func canvasSize(forBodyWidth width: CGFloat) -> CGSize {
        let canvasWidth = width / bodyWidthFraction
        return CGSize(width: canvasWidth, height: canvasWidth * canvasAspect)
    }

    static func shadowTexture() -> SKTexture {
        if let texture = AssetLookup.texture(named: "tile_shadow") { return texture }
        return SKTexture(image: drawShadow())
    }

    static func baseTexture() -> SKTexture {
        if let texture = AssetLookup.texture(named: "tile_base") { return texture }
        return SKTexture(image: drawBody(selected: false))
    }

    static func highlightTexture() -> SKTexture {
        if let texture = AssetLookup.texture(named: "tile_highlight") { return texture }
        return SKTexture(image: drawHighlight())
    }

    static func faceTexture(faceID: String) -> SKTexture {
        if let asset = FaceCatalog.byID[faceID]?.assetName, let texture = AssetLookup.texture(named: asset) {
            return texture
        }
        return SKTexture(image: drawFace(faceID: faceID))
    }

    private static func drawBody(selected: Bool) -> UIImage {
        let size = canvasSize
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let rect = bodyInset
            let path = UIBezierPath(roundedRect: rect, cornerRadius: 72)
            let colors = selected
                ? [UIColor(red: 1, green: 0.96, blue: 0.82, alpha: 1).cgColor, UIColor(red: 0.93, green: 0.82, blue: 0.55, alpha: 1).cgColor]
                : [UIColor(red: 0.99, green: 0.97, blue: 0.93, alpha: 1).cgColor, UIColor(red: 0.90, green: 0.84, blue: 0.74, alpha: 1).cgColor]
            context.cgContext.saveGState()
            path.addClip()
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 1])!
            context.cgContext.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: size.height), options: [])
            context.cgContext.restoreGState()

            UIColor(red: 0.55, green: 0.42, blue: 0.28, alpha: 0.9).setStroke()
            path.lineWidth = 8
            path.stroke()
        }
    }

    private static func drawShadow() -> UIImage {
        let size = canvasSize
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            UIColor.black.withAlphaComponent(168.0 / 255.0).setFill()
            UIBezierPath(roundedRect: bodyInset.offsetBy(dx: 10, dy: 28), cornerRadius: 72).fill()
        }
    }

    private static func drawHighlight() -> UIImage {
        let size = canvasSize
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            let path = UIBezierPath(roundedRect: bodyInset.insetBy(dx: 10, dy: 10), cornerRadius: 64)
            UIColor(red: 1, green: 0.86, blue: 0.42, alpha: 0.95).setStroke()
            path.lineWidth = 18
            path.stroke()
        }
    }

    private static func drawFace(faceID: String) -> UIImage {
        let size = canvasSize
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            let label = faceLabel(faceID)
            let color = faceColor(faceID)
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            let font = UIFont(name: "NotoSerifCJKsc-Bold", size: 168) ?? UIFont.systemFont(ofSize: 148, weight: .bold)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: color,
                .paragraphStyle: paragraph,
            ]
            let text = label as NSString
            let textSize = text.size(withAttributes: attrs)
            let origin = CGPoint(
                x: bodyInset.midX - textSize.width / 2,
                y: bodyInset.midY - textSize.height / 2
            )
            text.draw(at: origin, withAttributes: attrs)
        }
    }

    private static func faceLabel(_ faceID: String) -> String {
        let numerals = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"]
        if faceID.hasPrefix("dot-"), let rank = Int(faceID.dropFirst(4)) { return "\(rank)\n●" }
        if faceID.hasPrefix("bam-"), let rank = Int(faceID.dropFirst(4)) { return "\(rank)\n▮" }
        if faceID.hasPrefix("chr-"), let rank = Int(faceID.dropFirst(4)) { return "\(numerals[rank])\n萬" }
        switch faceID {
        case "wind-e": return "東"
        case "wind-s": return "南"
        case "wind-w": return "西"
        case "wind-n": return "北"
        case "dragon-r": return "中"
        case "dragon-g": return "發"
        case "dragon-w": return "白"
        case "flower-plum": return "梅"
        case "flower-orchid": return "蘭"
        case "flower-chrysanthemum": return "菊"
        case "flower-bamboo": return "竹"
        case "season-spring": return "春"
        case "season-summer": return "夏"
        case "season-autumn": return "秋"
        case "season-winter": return "冬"
        default: return "?"
        }
    }

    private static func faceColor(_ faceID: String) -> UIColor {
        if faceID.hasPrefix("bam-") { return UIColor(red: 0.12, green: 0.48, blue: 0.30, alpha: 1) }
        if faceID.hasPrefix("chr-") { return UIColor(red: 0.10, green: 0.31, blue: 0.55, alpha: 1) }
        if faceID == "dragon-r" { return UIColor(red: 0.77, green: 0.20, blue: 0.16, alpha: 1) }
        if faceID == "dragon-g" { return UIColor(red: 0.12, green: 0.48, blue: 0.30, alpha: 1) }
        if faceID.hasPrefix("flower-") { return UIColor(red: 0.78, green: 0.32, blue: 0.42, alpha: 1) }
        if faceID.hasPrefix("season-") { return UIColor(red: 0.72, green: 0.48, blue: 0.16, alpha: 1) }
        return UIColor(red: 0.12, green: 0.16, blue: 0.24, alpha: 1)
    }
}
