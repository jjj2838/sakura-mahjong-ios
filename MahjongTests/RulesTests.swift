import XCTest
@testable import Mahjong

final class RulesTests: XCTestCase {
    func testCoveredTileIsNotFree() {
        let tiles = [
            Tile(id: 0, x: 0, y: 0, z: 0, face: "dot-1", removed: false),
            Tile(id: 1, x: 0, y: 0, z: 1, face: "dot-2", removed: false),
            Tile(id: 2, x: 4, y: 0, z: 0, face: "dot-1", removed: false),
        ]
        XCTAssertFalse(BoardRules.isFree(tiles[0], among: tiles))
        XCTAssertTrue(BoardRules.isFree(tiles[1], among: tiles))
        XCTAssertTrue(BoardRules.isFree(tiles[2], among: tiles))
    }

    func testTileBlockedOnBothSidesIsNotFree() {
        let tiles = [
            Tile(id: 0, x: 0, y: 0, z: 0, face: "bam-2", removed: false),
            Tile(id: 1, x: 2, y: 0, z: 0, face: "bam-3", removed: false),
            Tile(id: 2, x: 4, y: 0, z: 0, face: "bam-2", removed: false),
        ]
        XCTAssertTrue(BoardRules.isFree(tiles[0], among: tiles))
        XCTAssertFalse(BoardRules.isFree(tiles[1], among: tiles))
        XCTAssertTrue(BoardRules.isFree(tiles[2], among: tiles))
    }

    func testHalfOffsetCoverBlocksLowerTile() {
        let tiles = [
            Tile(id: 0, x: 0, y: 0, z: 0, face: "chr-1", removed: false),
            Tile(id: 1, x: 1, y: 1, z: 1, face: "chr-2", removed: false),
        ]
        XCTAssertFalse(BoardRules.isFree(tiles[0], among: tiles))
        XCTAssertTrue(BoardRules.isFree(tiles[1], among: tiles))
    }

    func testMatchRequiresBothTilesFree() {
        var tiles = [
            Tile(id: 0, x: 0, y: 0, z: 0, face: "dot-4", removed: false),
            Tile(id: 1, x: 2, y: 0, z: 0, face: "dot-5", removed: false),
            Tile(id: 2, x: 4, y: 0, z: 0, face: "dot-4", removed: false),
        ]
        XCTAssertNil(BoardRules.matchingPair(in: tiles))
        tiles[1].removed = true
        let pair = BoardRules.matchingPair(in: tiles)
        XCTAssertEqual(pair, MatchPair(first: 0, second: 2))
    }

    func testUndoRestoresRemovedPair() throws {
        let level = LevelCatalog.level(1)
        let deal = try LevelCatalog.deal(for: level)
        let session = GameSession(level: level, deal: deal)
        let pair = try XCTUnwrap(deal.solution.first)
        XCTAssertEqual(session.tap(pair.first), .selected(pair.first))
        _ = session.tap(pair.second)
        XCTAssertEqual(session.remaining, levelTileCount(level) - 2)
        XCTAssertEqual(session.undo(), .undone(pair))
        XCTAssertEqual(session.remaining, levelTileCount(level))
        XCTAssertFalse(session.tiles[pair.first].removed)
    }

    func testFlowersAndSeasonsMatchWithinTheirGroup() {
        XCTAssertTrue(BoardRules.matches("flower-plum", "flower-bamboo"))
        XCTAssertTrue(BoardRules.matches("season-spring", "season-autumn"))
        XCTAssertFalse(BoardRules.matches("flower-plum", "season-spring"))
        XCTAssertFalse(BoardRules.matches("dot-1", "dot-2"))
        XCTAssertEqual(FaceCatalog.all.count, 42)
        let opening = FaceCatalog.ids(count: 6)
        XCTAssertTrue(opening.contains(where: { $0.hasPrefix("dot-") }))
        XCTAssertTrue(opening.contains(where: { $0.hasPrefix("bam-") }))
        XCTAssertTrue(opening.contains(where: { $0.hasPrefix("chr-") }))
        XCTAssertFalse(opening.contains(where: { $0.hasPrefix("wind-") || $0.hasPrefix("dragon-") }))
        let mid = FaceCatalog.ids(count: 18)
        XCTAssertTrue(mid.contains(where: { $0.hasPrefix("dragon-") }))
        XCTAssertTrue(mid.contains(where: { $0.hasPrefix("wind-") }))
    }

    func testOpeningLayoutsAreStacked() {
        for number in 1...3 {
            let layout = LayoutCatalog.layout(id: LevelCatalog.level(number).layoutID)
            XCTAssertGreaterThan(layout.layerCount, 1, "Level \(number) should use a stacked layout")
        }
        let pyramid = LayoutCatalog.smallPyramid.slots.filter { $0.z == 0 }
        let top = pyramid.filter { $0.y == pyramid.map(\.y).min() }.count
        let bottom = pyramid.filter { $0.y == pyramid.map(\.y).max() }.count
        XCTAssertEqual(top, 1)
        XCTAssertGreaterThan(bottom, top)
    }

    func testStuckWhenNoFreeMatchRemains() {
        let tiles = [
            Tile(id: 0, x: 0, y: 0, z: 0, face: "dot-1", removed: false),
            Tile(id: 1, x: 4, y: 0, z: 0, face: "dot-2", removed: false),
        ]
        XCTAssertTrue(BoardRules.isStuck(tiles))
        XCTAssertFalse(BoardRules.isWon(tiles))
    }

    private func levelTileCount(_ level: LevelDefinition) -> Int {
        LayoutCatalog.layout(id: level.layoutID).tileCount
    }
}
