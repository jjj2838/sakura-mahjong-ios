import Foundation

struct TileFace: Identifiable, Hashable, Sendable {
    let id: String
    let assetName: String
    let label: String
}

enum FaceCatalog {
    static let all: [TileFace] = {
        var faces: [TileFace] = []
        for rank in 1...9 {
            faces.append(TileFace(id: "dot-\(rank)", assetName: "tile_face_dots_\(rank)", label: "\(rank) of dots"))
        }
        for rank in 1...9 {
            faces.append(TileFace(id: "bam-\(rank)", assetName: "tile_face_bamboo_\(rank)", label: "\(rank) of bamboo"))
        }
        for rank in 1...9 {
            faces.append(TileFace(id: "chr-\(rank)", assetName: "tile_face_char_\(rank)", label: "\(rank) of characters"))
        }
        faces.append(contentsOf: [
            TileFace(id: "wind-e", assetName: "tile_face_wind_east", label: "East wind"),
            TileFace(id: "wind-s", assetName: "tile_face_wind_south", label: "South wind"),
            TileFace(id: "wind-w", assetName: "tile_face_wind_west", label: "West wind"),
            TileFace(id: "wind-n", assetName: "tile_face_wind_north", label: "North wind"),
            TileFace(id: "dragon-r", assetName: "tile_face_dragon_red", label: "Red dragon"),
            TileFace(id: "dragon-g", assetName: "tile_face_dragon_green", label: "Green dragon"),
            TileFace(id: "dragon-w", assetName: "tile_face_dragon_white", label: "White dragon"),
            TileFace(id: "flower-plum", assetName: "tile_face_flower_plum", label: "Plum flower"),
            TileFace(id: "flower-orchid", assetName: "tile_face_flower_orchid", label: "Orchid flower"),
            TileFace(id: "flower-chrysanthemum", assetName: "tile_face_flower_chrysanthemum", label: "Chrysanthemum flower"),
            TileFace(id: "flower-bamboo", assetName: "tile_face_flower_bamboo", label: "Bamboo flower"),
            TileFace(id: "season-spring", assetName: "tile_face_season_spring", label: "Spring"),
            TileFace(id: "season-summer", assetName: "tile_face_season_summer", label: "Summer"),
            TileFace(id: "season-autumn", assetName: "tile_face_season_autumn", label: "Autumn"),
            TileFace(id: "season-winter", assetName: "tile_face_season_winter", label: "Winter"),
        ])
        return faces
    }()

    static let byID: [String: TileFace] = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    /// Mixes dots, bamboo, and characters from the first faces, then adds honors as the pool grows.
    static func ids(count: Int) -> [String] {
        let clamped = max(4, min(all.count, count))
        var suited: [String] = []
        for rank in 1...9 {
            suited.append(contentsOf: ["dot-\(rank)", "bam-\(rank)", "chr-\(rank)"])
        }
        let honors = ["dragon-r", "wind-e", "dragon-g", "wind-s", "dragon-w", "wind-w", "wind-n"]
        let bonus = [
            "flower-plum", "flower-orchid", "flower-chrysanthemum", "flower-bamboo",
            "season-spring", "season-summer", "season-autumn", "season-winter",
        ]

        var ordered = Array(suited.prefix(12))
        var suitIndex = 12
        var honorIndex = 0
        while ordered.count < suited.count + honors.count {
            if honorIndex < honors.count {
                ordered.append(honors[honorIndex])
                honorIndex += 1
            }
            if suitIndex < suited.count {
                ordered.append(suited[suitIndex])
                suitIndex += 1
            }
        }
        ordered.append(contentsOf: bonus)
        return Array(ordered.prefix(clamped))
    }
}
