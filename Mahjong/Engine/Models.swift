import Foundation

struct Slot: Hashable, Codable, Sendable {
    var x: Int
    var y: Int
    var z: Int
}

struct Tile: Identifiable, Equatable, Sendable {
    let id: Int
    var x: Int
    var y: Int
    var z: Int
    var face: String
    var removed: Bool
}

enum Difficulty: String, Codable, Sendable, CaseIterable {
    case normal
    case hard
    case superHard

    var label: String {
        switch self {
        case .normal: return "Normal"
        case .hard: return "Hard"
        case .superHard: return "Super Hard"
        }
    }

    static func grade(tiles: Int, layers: Int, faces: Int) -> Difficulty {
        if tiles >= 108 || layers >= 5 || faces >= 30 { return .superHard }
        if tiles >= 64 || layers >= 4 || faces >= 18 { return .hard }
        return .normal
    }
}

enum LayoutBand: Int, Sendable, Comparable {
    case small = 0
    case medium = 1
    case large = 2
    case grand = 3

    static func < (lhs: LayoutBand, rhs: LayoutBand) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

enum LevelPace: String, Sendable {
    case steady
    case spike
    case breather
}

struct BoardLayout: Identifiable, Sendable {
    let id: String
    let name: String
    let band: LayoutBand
    let slots: [Slot]

    var tileCount: Int { slots.count }
    var layerCount: Int { (slots.map(\.z).max() ?? 0) + 1 }
}

struct LevelDefinition: Identifiable, Equatable, Sendable {
    var id: Int { number }
    let number: Int
    let layoutID: String
    let faceCount: Int
    let seed: UInt64
    let difficulty: Difficulty
    let pace: LevelPace
    let chapter: Int
    let isDaily: Bool
}

struct Deal: Sendable {
    var tiles: [Tile]
    /// Pairs in the order a player can clear them.
    var solution: [MatchPair]
}

struct MatchPair: Equatable, Sendable {
    var first: Int
    var second: Int
}

enum EngineError: Error, Equatable {
    case oddTileCount
    case unsolvableDeal
    case unpairedFaces
}
