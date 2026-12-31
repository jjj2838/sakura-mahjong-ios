import Foundation

protocol BoardPlace {
    var x: Int { get }
    var y: Int { get }
    var z: Int { get }
    var removed: Bool { get }
}

extension Tile: BoardPlace {}

struct LiveSlot: BoardPlace, Equatable {
    var x: Int
    var y: Int
    var z: Int
    var removed: Bool
}

/// Classic mahjong-solitaire freedom:
/// nothing overlaps the tile from a higher layer, and at least one side is open.
enum BoardRules {
    static let span = 2

    static func overlaps(_ a: BoardPlace, _ b: BoardPlace) -> Bool {
        abs(a.x - b.x) < span && abs(a.y - b.y) < span
    }

    static func isFree<T: BoardPlace>(_ tile: T, among tiles: [T]) -> Bool {
        guard !tile.removed else { return false }
        var leftBlocked = false
        var rightBlocked = false

        for other in tiles {
            if other.removed { continue }
            if other.x == tile.x && other.y == tile.y && other.z == tile.z { continue }

            if other.z > tile.z && overlaps(tile, other) {
                return false
            }
            guard other.z == tile.z, abs(other.y - tile.y) < span else { continue }
            // Adjacent tiles sit one tile-width away (dx == span) and still block that side.
            if other.x < tile.x && tile.x - other.x <= span {
                leftBlocked = true
            } else if other.x > tile.x && other.x - tile.x <= span {
                rightBlocked = true
            }
        }
        return !leftBlocked || !rightBlocked
    }

    static func freeTiles(in tiles: [Tile]) -> [Tile] {
        tiles.filter { isFree($0, among: tiles) }
    }

    /// Flowers match any flower, seasons match any season, every other face matches itself.
    static func matches(_ a: String, _ b: String) -> Bool {
        if a == b { return true }
        if a.hasPrefix("flower-") && b.hasPrefix("flower-") { return true }
        if a.hasPrefix("season-") && b.hasPrefix("season-") { return true }
        return false
    }

    static func matchKey(_ face: String) -> String {
        if face.hasPrefix("flower-") { return "flower" }
        if face.hasPrefix("season-") { return "season" }
        return face
    }

    static func matchingPair(in tiles: [Tile]) -> MatchPair? {
        let free = freeTiles(in: tiles)
        for i in free.indices {
            for j in free.indices where j > i {
                if matches(free[i].face, free[j].face) {
                    return MatchPair(first: free[i].id, second: free[j].id)
                }
            }
        }
        return nil
    }

    static func remainingCount(in tiles: [Tile]) -> Int {
        tiles.reduce(0) { $0 + ($1.removed ? 0 : 1) }
    }

    static func isWon(_ tiles: [Tile]) -> Bool {
        remainingCount(in: tiles) == 0
    }

    static func isStuck(_ tiles: [Tile]) -> Bool {
        !isWon(tiles) && matchingPair(in: tiles) == nil
    }
}
