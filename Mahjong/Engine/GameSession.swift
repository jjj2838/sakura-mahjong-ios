import Foundation

enum SessionEvent: Equatable, Sendable {
    case ignored
    case blocked(Int)
    case selected(Int)
    case deselected
    case mismatched(Int)
    case matched(MatchPair, gained: Int)
    case stuck
    case won
    case hinted(MatchPair)
    case shuffled
    case undone(MatchPair)
}

final class GameSession: @unchecked Sendable {
    private(set) var tiles: [Tile]
    private(set) var selectedID: Int?
    private(set) var history: [MatchPair] = []
    private(set) var solution: [MatchPair]
    private(set) var score = 0
    private(set) var combo = 0
    private(set) var hintsUsed = 0
    private(set) var shufflesUsed = 0
    private(set) var undosUsed = 0
    private(set) var moves = 0

    let level: LevelDefinition

    init(level: LevelDefinition, deal: Deal) {
        self.level = level
        self.tiles = deal.tiles
        self.solution = deal.solution
    }

    var isWon: Bool { BoardRules.isWon(tiles) }
    var isStuck: Bool { BoardRules.isStuck(tiles) }
    var remaining: Int { BoardRules.remainingCount(in: tiles) }
    var stars: Int { Economy.stars(hints: hintsUsed, shuffles: shufflesUsed, undos: undosUsed) }

    func tile(withID id: Int) -> Tile? {
        tiles.indices.contains(id) ? tiles[id] : nil
    }

    @discardableResult
    func tap(_ id: Int) -> SessionEvent {
        guard let tapped = tile(withID: id), !tapped.removed else { return .ignored }
        guard BoardRules.isFree(tapped, among: tiles) else { return .blocked(id) }

        if selectedID == id {
            selectedID = nil
            return .deselected
        }

        guard let currentID = selectedID, let current = tile(withID: currentID), !current.removed,
              BoardRules.isFree(current, among: tiles) else {
            selectedID = id
            return .selected(id)
        }

        if !BoardRules.matches(current.face, tapped.face) {
            selectedID = id
            combo = 0
            return .mismatched(id)
        }

        tiles[current.id].removed = true
        tiles[tapped.id].removed = true
        let pair = MatchPair(first: current.id, second: tapped.id)
        history.append(pair)
        selectedID = nil
        moves += 1
        combo += 1
        let gained = 100 + min(combo, 8) * 15
        score += gained

        if isWon { return .won }
        if isStuck { return .stuck }
        return .matched(pair, gained: gained)
    }

    @discardableResult
    func undo() -> SessionEvent {
        guard let pair = history.popLast() else { return .ignored }
        tiles[pair.first].removed = false
        tiles[pair.second].removed = false
        selectedID = nil
        combo = 0
        undosUsed += 1
        score = max(0, score - 40)
        return .undone(pair)
    }

    @discardableResult
    func hint() -> SessionEvent {
        guard let pair = BoardRules.matchingPair(in: tiles) else { return .ignored }
        hintsUsed += 1
        selectedID = nil
        combo = 0
        return .hinted(pair)
    }

    @discardableResult
    func shuffle(seed: UInt64) throws -> SessionEvent {
        tiles = try SolvableDealer.reshuffle(tiles: tiles, seed: seed)
        selectedID = nil
        combo = 0
        shufflesUsed += 1
        history.removeAll()
        if isWon { return .won }
        if isStuck { return .stuck }
        return .shuffled
    }

    /// Plays the stored generation solution. Used by tests to prove the deal clears.
    func playSolution() -> Bool {
        for pair in solution {
            guard case .selected = tap(pair.first) else { return false }
            let event = tap(pair.second)
            switch event {
            case .matched, .stuck, .won:
                continue
            default:
                return false
            }
        }
        return isWon
    }
}
