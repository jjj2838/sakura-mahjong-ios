import UIKit

/// Tile face art on the 792×1035 canvas. Catalog PNGs win when present.
enum TileArt {
    static let canvasSize = CGSize(width: 792, height: 1035)
    /// Opaque body inside the canvas, inset 96px: (96, 96, 696, 939).
    static let bodyInset = CGRect(x: 96, y: 96, width: 600, height: 843)

    private static var topCache: [String: UIImage] = [:]

    static func faceImage(faceID: String) -> UIImage {
        if let asset = FaceCatalog.byID[faceID]?.assetName, let image = AssetLookup.image(named: asset) {
            return image
        }
        return drawFace(faceID: faceID)
    }

    /// Ivory top with the face art composited, cropped to the tile body.
    static func topImage(faceID: String) -> UIImage {
        if let cached = topCache[faceID] { return cached }
        let face = faceImage(faceID: faceID)
        let size = bodyInset.size
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { _ in
            UIColor(red: 0.918, green: 0.882, blue: 0.828, alpha: 1).setFill()
            UIRectFill(CGRect(origin: .zero, size: size))
            face.draw(in: CGRect(x: -bodyInset.minX, y: -bodyInset.minY, width: canvasSize.width, height: canvasSize.height))
        }
        topCache[faceID] = image
        return image
    }

    private static func drawFace(faceID: String) -> UIImage {
        let size = canvasSize
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            let label = faceLabel(faceID)
            let color = faceColor(faceID)
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            let font = UIFont.systemFont(ofSize: 148, weight: .bold)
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
