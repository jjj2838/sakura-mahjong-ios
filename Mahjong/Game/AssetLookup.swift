import SpriteKit
import UIKit

enum AssetLookup {
    static func texture(named name: String) -> SKTexture? {
        guard UIImage(named: name) != nil else { return nil }
        let texture = SKTexture(imageNamed: name)
        texture.filteringMode = .linear
        return texture
    }

    static func image(named name: String) -> UIImage? {
        UIImage(named: name)
    }
}
