import UIKit

enum Board3DTextures {
    static let sand: UIImage = makeSand()
    static let stone: UIImage = makeStone()
    static let glow: UIImage = makeGlow()

    private static func makeSand() -> UIImage {
        let size = CGSize(width: 512, height: 512)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let cg = context.cgContext
            UIColor(red: 0.80, green: 0.72, blue: 0.58, alpha: 1).setFill()
            cg.fill(CGRect(origin: .zero, size: size))
            for ring in 0..<36 {
                let radius = CGFloat(10 + ring * 7)
                let shade = 0.68 + 0.10 * sin(CGFloat(ring) * 0.85)
                cg.setStrokeColor(UIColor(red: shade, green: shade * 0.90, blue: shade * 0.72, alpha: 0.62).cgColor)
                cg.setLineWidth(2.4)
                cg.strokeEllipse(in: CGRect(
                    x: size.width / 2 - radius,
                    y: size.height / 2 - radius * 0.94,
                    width: radius * 2,
                    height: radius * 1.88
                ))
            }
            for _ in 0..<1200 {
                let x = CGFloat.random(in: 0..<size.width)
                let y = CGFloat.random(in: 0..<size.height)
                let a = CGFloat.random(in: 0.04...0.14)
                cg.setFillColor(UIColor(white: CGFloat.random(in: 0.42...0.88), alpha: a).cgColor)
                cg.fill(CGRect(x: x, y: y, width: 1.3, height: 1.3))
            }
        }
    }

    private static func makeStone() -> UIImage {
        let size = CGSize(width: 512, height: 512)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let cg = context.cgContext
            UIColor(red: 0.40, green: 0.37, blue: 0.34, alpha: 1).setFill()
            cg.fill(CGRect(origin: .zero, size: size))
            for _ in 0..<1800 {
                let x = CGFloat.random(in: 0..<size.width)
                let y = CGFloat.random(in: 0..<size.height)
                let w = CGFloat.random(in: 1.5...8)
                let h = CGFloat.random(in: 1.2...5)
                let tone = CGFloat.random(in: 0.22...0.42)
                cg.setFillColor(UIColor(red: tone, green: tone * 0.96, blue: tone * 0.90, alpha: 0.34).cgColor)
                cg.fillEllipse(in: CGRect(x: x, y: y, width: w, height: h))
            }
            cg.setStrokeColor(UIColor(white: 0.18, alpha: 0.34).cgColor)
            cg.setLineWidth(2)
            for i in 0..<6 {
                let inset = CGFloat(14 + i * 16)
                cg.stroke(CGRect(x: inset, y: inset, width: size.width - inset * 2, height: size.height - inset * 2))
            }
        }
    }

    private static func makeGlow() -> UIImage {
        let size = CGSize(width: 256, height: 320)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let cg = context.cgContext
            let rect = CGRect(x: 18, y: 18, width: size.width - 36, height: size.height - 36)
            cg.setShadow(offset: .zero, blur: 36, color: UIColor(red: 1, green: 0.76, blue: 0.18, alpha: 1).cgColor)
            cg.setFillColor(UIColor(red: 1, green: 0.80, blue: 0.28, alpha: 0.42).cgColor)
            cg.addPath(UIBezierPath(roundedRect: rect, cornerRadius: 36).cgPath)
            cg.fillPath()
            cg.setStrokeColor(UIColor(red: 1, green: 0.90, blue: 0.48, alpha: 1).cgColor)
            cg.setLineWidth(10)
            cg.addPath(UIBezierPath(roundedRect: rect.insetBy(dx: 10, dy: 10), cornerRadius: 30).cgPath)
            cg.strokePath()
            for point in [CGPoint(x: 36, y: 48), CGPoint(x: 214, y: 62), CGPoint(x: 48, y: 250), CGPoint(x: 206, y: 268), CGPoint(x: 128, y: 30)] {
                cg.setFillColor(UIColor(red: 1, green: 0.94, blue: 0.70, alpha: 0.95).cgColor)
                cg.fillEllipse(in: CGRect(x: point.x, y: point.y, width: 7, height: 7))
            }
        }
    }
}
