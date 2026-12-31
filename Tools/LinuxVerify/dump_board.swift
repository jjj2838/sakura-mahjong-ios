import Foundation

func emit(_ level: LevelDefinition) throws {
    let deal = try LevelCatalog.deal(for: level)
    let layout = LayoutCatalog.layout(id: level.layoutID)
    var tiles: [[String: Any]] = []
    for tile in deal.tiles {
        tiles.append([
            "id": tile.id,
            "x": tile.x,
            "y": tile.y,
            "z": tile.z,
            "face": tile.face,
            "asset": FaceCatalog.byID[tile.face]?.assetName ?? "",
            "free": BoardRules.isFree(tile, among: deal.tiles),
        ])
    }
    let payload: [String: Any] = [
        "level": level.number,
        "layout": layout.name,
        "difficulty": level.difficulty.label,
        "tiles": tiles,
    ]
    let data = try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
    FileHandle.standardOutput.write(data)
}

@main
enum DumpBoard {
    static func main() {
        let levelNumber = Int(CommandLine.arguments.dropFirst().first ?? "8") ?? 8
        do {
            try emit(LevelCatalog.level(levelNumber))
        } catch {
            fputs("dump failed: \(error)\n", stderr)
            exit(1)
        }
    }
}
