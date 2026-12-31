import Foundation

/// Builds a solvable board by reverse pair placement:
/// repeatedly remove two currently free slots and assign them a matching face.
/// Playing that removal order forward clears the board.
enum SolvableDealer {
    static func deal(slots: [Slot], faceIDs: [String], seed: UInt64) throws -> Deal {
        guard slots.count.isMultiple(of: 2) else { throw EngineError.oddTileCount }
        guard !slots.isEmpty else { throw EngineError.unsolvableDeal }

        let pairCount = slots.count / 2
        let usable = faceIDs.isEmpty ? FaceCatalog.ids(count: 8) : faceIDs

        for attempt in 0..<160 {
            var rng = SeededRNG(seed: seed &+ UInt64(attempt) &* 9_973)
            let pairs = pairPool(pairCount: pairCount, faceIDs: usable, rng: &rng)
            if let deal = tryAssign(slots: slots, pairFaces: pairs, rng: &rng), verify(deal) {
                return deal
            }
        }

        let fallbackFaces = Array(usable.prefix(min(4, usable.count)))
        for attempt in 0..<80 {
            var rng = SeededRNG(seed: seed &+ 50_000 &+ UInt64(attempt) &* 7_919)
            let pairs = pairPool(pairCount: pairCount, faceIDs: fallbackFaces, rng: &rng)
            if let deal = tryAssign(slots: slots, pairFaces: pairs, rng: &rng), verify(deal) {
                return deal
            }
        }

        throw EngineError.unsolvableDeal
    }

    static func reshuffle(tiles: [Tile], seed: UInt64) throws -> [Tile] {
        let live = tiles.filter { !$0.removed }
        guard live.count.isMultiple(of: 2) else { throw EngineError.oddTileCount }
        if live.isEmpty { return tiles }

        var counts: [String: Int] = [:]
        for tile in live {
            counts[tile.face, default: 0] += 1
        }
        var pairFaces: [String] = []
        for (face, count) in counts {
            guard count.isMultiple(of: 2) else { throw EngineError.unpairedFaces }
            pairFaces.append(contentsOf: Array(repeating: face, count: count / 2))
        }

        let slots = live.map { Slot(x: $0.x, y: $0.y, z: $0.z) }
        for attempt in 0..<120 {
            var rng = SeededRNG(seed: seed &+ UInt64(attempt) &* 4_243)
            var faces = pairFaces
            faces.shuffle(using: &rng)
            guard let dealt = tryAssign(slots: slots, pairFaces: faces, rng: &rng) else { continue }

            var next = tiles
            for (index, tile) in live.enumerated() {
                next[tile.id].face = dealt.tiles[index].face
            }
            if BoardRules.matchingPair(in: next) != nil || BoardRules.isWon(next) {
                return next
            }
        }
        throw EngineError.unsolvableDeal
    }

    static func verify(_ deal: Deal) -> Bool {
        var board = deal.tiles
        for pair in deal.solution {
            guard board.indices.contains(pair.first), board.indices.contains(pair.second) else { return false }
            let first = board[pair.first]
            let second = board[pair.second]
            guard !first.removed, !second.removed, BoardRules.matches(first.face, second.face) else { return false }
            guard BoardRules.isFree(first, among: board), BoardRules.isFree(second, among: board) else { return false }
            board[pair.first].removed = true
            board[pair.second].removed = true
        }
        return BoardRules.isWon(board)
    }

    private static func pairPool(pairCount: Int, faceIDs: [String], rng: inout SeededRNG) -> [String] {
        var faces = faceIDs
        faces.shuffle(using: &rng)
        var pool: [String] = []
        var index = 0
        while pool.count < pairCount {
            pool.append(faces[index % faces.count])
            index += 1
        }
        pool.shuffle(using: &rng)
        return pool
    }

    private static func tryAssign(slots: [Slot], pairFaces: [String], rng: inout SeededRNG) -> Deal? {
        var live = slots.map { LiveSlot(x: $0.x, y: $0.y, z: $0.z, removed: false) }
        var assigned = Array(repeating: "", count: slots.count)
        var reverse: [MatchPair] = []
        var faces = pairFaces

        while live.contains(where: { !$0.removed }) {
            let freeIndices = live.indices.filter { BoardRules.isFree(live[$0], among: live) }
            guard freeIndices.count >= 2, let face = faces.popLast() else { return nil }

            var choices = freeIndices
            choices.shuffle(using: &rng)
            let first = choices[0]
            let second = choices[1]
            assigned[first] = face
            assigned[second] = face
            live[first].removed = true
            live[second].removed = true
            reverse.append(MatchPair(first: first, second: second))
        }

        let tiles = slots.enumerated().map { index, slot in
            Tile(id: index, x: slot.x, y: slot.y, z: slot.z, face: assigned[index], removed: false)
        }
        // Generation removes currently free pairs from the full board first,
        // which is exactly the order a player can clear them.
        return Deal(tiles: tiles, solution: reverse)
    }
}
