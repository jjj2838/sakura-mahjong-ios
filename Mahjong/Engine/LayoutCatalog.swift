import Foundation

enum LayoutCatalog {
    static let all: [BoardLayout] = [
        moonPond, pebblePath, stoneSteps, quietBridge, littleCross, twinLanterns,
        gardenGate, steppingStones, smallPyramid, clover, archway, teaTray,
        teaTerrace, lanternCourt, cedarGate, twinPagodas, butterfly, lotus,
        diamond, hourglass, courtyard, silkFan, tideWave, shield, paperKite, wishingWell,
        nightMarket, cloudFortress, moonGate, grandHall, turtleGarden, fortressKeep,
        dragonSpine, harbor, canyon, crown, temple, observatory, orchard, citadel,
        spiralTerrace, twinBridges, flowerCourt, longTurtle,
    ]

    static func layout(id: String) -> BoardLayout {
        if id == zenPyramid.id { return zenPyramid }
        return all.first { $0.id == id } ?? moonPond
    }

    static func layouts(in band: LayoutBand) -> [BoardLayout] {
        all.filter { $0.band == band }
    }

    static let dailyLayouts: [BoardLayout] = [
        lanternCourt, butterfly, lotus, nightMarket, cloudFortress, moonGate, turtleGarden, citadel,
    ]

    // MARK: - Builders

    static func rect(x: Int, y: Int, columns: Int, rows: Int, z: Int) -> [Slot] {
        var slots: [Slot] = []
        slots.reserveCapacity(columns * rows)
        for row in 0..<rows {
            for column in 0..<columns {
                slots.append(Slot(x: x + column * 2, y: y + row * 2, z: z))
            }
        }
        return slots
    }

    static func row(x: Int, y: Int, count: Int, z: Int) -> [Slot] {
        (0..<count).map { Slot(x: x + $0 * 2, y: y, z: z) }
    }

    /// Tiles spaced one body apart and centered on `centerX`, so pyramid rows taper cleanly.
    static func centeredRow(count: Int, y: Int, z: Int, centerX: Int) -> [Slot] {
        let start = centerX - (count - 1)
        return (0..<count).map { Slot(x: start + $0 * 2, y: y, z: z) }
    }

    private static func layout(id: String, name: String, band: LayoutBand, _ parts: [[Slot]]) -> BoardLayout {
        let slots = parts.flatMap { $0 }
        precondition(!slots.isEmpty, "\(id) is empty")
        precondition(slots.count.isMultiple(of: 2), "\(id) must have an even tile count, got \(slots.count)")
        precondition(Set(slots).count == slots.count, "\(id) has overlapping slots")
        return BoardLayout(id: id, name: name, band: band, slots: slots)
    }

    // MARK: - Small

    static let moonPond = layout(id: "moon-pond", name: "Moon Pond", band: .small, [
        row(x: 2, y: 0, count: 4, z: 0),
        rect(x: 0, y: 2, columns: 6, rows: 4, z: 0),
        row(x: 2, y: 10, count: 4, z: 0),
        rect(x: 1, y: 3, columns: 4, rows: 3, z: 1),
        rect(x: 4, y: 4, columns: 2, rows: 2, z: 2),
    ])

    static let pebblePath = layout(id: "pebble-path", name: "Pebble Path", band: .small, [
        row(x: 2, y: 0, count: 3, z: 0),
        row(x: 0, y: 2, count: 5, z: 0),
        row(x: 0, y: 4, count: 5, z: 0),
        row(x: 0, y: 6, count: 5, z: 0),
        row(x: 2, y: 8, count: 3, z: 0),
        rect(x: 1, y: 3, columns: 3, rows: 2, z: 1),
        [Slot(x: 3, y: 7, z: 1)],
    ])

    static let stoneSteps = layout(id: "stone-steps", name: "Stone Steps", band: .small, [
        rect(x: 0, y: 6, columns: 6, rows: 2, z: 0),
        rect(x: 2, y: 4, columns: 4, rows: 2, z: 1),
        rect(x: 4, y: 2, columns: 3, rows: 2, z: 2),
        rect(x: 4, y: 0, columns: 2, rows: 2, z: 3),
    ])

    static let quietBridge = layout(id: "quiet-bridge", name: "Quiet Bridge", band: .small, [
        rect(x: 0, y: 2, columns: 3, rows: 4, z: 0),
        rect(x: 10, y: 2, columns: 3, rows: 4, z: 0),
        rect(x: 6, y: 0, columns: 2, rows: 6, z: 0),
        rect(x: 6, y: 4, columns: 2, rows: 2, z: 1),
    ])

    static let littleCross = layout(id: "little-cross", name: "Little Cross", band: .small, [
        rect(x: 4, y: 0, columns: 2, rows: 6, z: 0),
        rect(x: 0, y: 4, columns: 2, rows: 2, z: 0),
        rect(x: 8, y: 4, columns: 2, rows: 2, z: 0),
        rect(x: 4, y: 4, columns: 2, rows: 2, z: 1),
    ])

    static let twinLanterns = layout(id: "twin-lanterns", name: "Twin Lanterns", band: .small, [
        rect(x: 0, y: 0, columns: 3, rows: 4, z: 0),
        rect(x: 8, y: 0, columns: 3, rows: 4, z: 0),
        rect(x: 2, y: 2, columns: 2, rows: 2, z: 1),
        rect(x: 10, y: 2, columns: 2, rows: 2, z: 1),
    ])

    static let gardenGate = layout(id: "garden-gate", name: "Garden Gate", band: .small, [
        rect(x: 0, y: 0, columns: 2, rows: 6, z: 0),
        rect(x: 8, y: 0, columns: 2, rows: 6, z: 0),
        rect(x: 4, y: 0, columns: 2, rows: 2, z: 0),
        rect(x: 4, y: 8, columns: 2, rows: 2, z: 0),
        rect(x: 4, y: 4, columns: 2, rows: 2, z: 1),
    ])

    static let steppingStones = layout(id: "stepping-stones", name: "Stepping Stones", band: .small, [
        rect(x: 0, y: 0, columns: 4, rows: 2, z: 0),
        rect(x: 4, y: 4, columns: 4, rows: 2, z: 0),
        rect(x: 0, y: 8, columns: 4, rows: 2, z: 0),
        rect(x: 2, y: 2, columns: 2, rows: 2, z: 1),
        rect(x: 6, y: 6, columns: 2, rows: 2, z: 1),
    ])

    /// Showcase pyramid used by level 12, matching the approved garden screenshot.
    /// Kept out of `all` so the seeded campaign pool stays stable.
    static let zenPyramid = layout(id: "zen-pyramid", name: "Zen Pyramid", band: .medium, [
        centeredRow(count: 1, y: 0, z: 0, centerX: 8),
        centeredRow(count: 3, y: 2, z: 0, centerX: 8),
        centeredRow(count: 4, y: 4, z: 0, centerX: 8),
        centeredRow(count: 5, y: 6, z: 0, centerX: 8),
        centeredRow(count: 6, y: 8, z: 0, centerX: 8),
        centeredRow(count: 7, y: 10, z: 0, centerX: 8),
        centeredRow(count: 8, y: 12, z: 0, centerX: 8),
        centeredRow(count: 2, y: 4, z: 1, centerX: 8),
        centeredRow(count: 3, y: 6, z: 1, centerX: 8),
        centeredRow(count: 4, y: 8, z: 1, centerX: 8),
        centeredRow(count: 5, y: 10, z: 1, centerX: 8),
        centeredRow(count: 2, y: 6, z: 2, centerX: 8),
        centeredRow(count: 2, y: 8, z: 2, centerX: 8),
    ])

    static let smallPyramid = layout(id: "small-pyramid", name: "Small Pyramid", band: .small, [
        centeredRow(count: 1, y: 0, z: 0, centerX: 6),
        centeredRow(count: 2, y: 2, z: 0, centerX: 6),
        centeredRow(count: 3, y: 4, z: 0, centerX: 6),
        centeredRow(count: 4, y: 6, z: 0, centerX: 6),
        centeredRow(count: 5, y: 8, z: 0, centerX: 6),
        centeredRow(count: 6, y: 10, z: 0, centerX: 6),
        centeredRow(count: 7, y: 12, z: 0, centerX: 6),
        centeredRow(count: 3, y: 6, z: 1, centerX: 6),
        centeredRow(count: 4, y: 8, z: 1, centerX: 6),
        centeredRow(count: 3, y: 10, z: 1, centerX: 6),
        centeredRow(count: 2, y: 8, z: 2, centerX: 6),
    ])

    static let clover = layout(id: "clover", name: "Clover", band: .small, [
        rect(x: 4, y: 0, columns: 2, rows: 2, z: 0),
        rect(x: 4, y: 8, columns: 2, rows: 2, z: 0),
        rect(x: 0, y: 4, columns: 2, rows: 2, z: 0),
        rect(x: 8, y: 4, columns: 2, rows: 2, z: 0),
        rect(x: 4, y: 4, columns: 2, rows: 2, z: 0),
        rect(x: 4, y: 4, columns: 2, rows: 2, z: 1),
    ])

    static let archway = layout(id: "archway", name: "Archway", band: .small, [
        rect(x: 0, y: 2, columns: 2, rows: 4, z: 0),
        rect(x: 8, y: 2, columns: 2, rows: 4, z: 0),
        rect(x: 2, y: 0, columns: 4, rows: 1, z: 0),
        rect(x: 4, y: 2, columns: 2, rows: 1, z: 0),
        rect(x: 4, y: 0, columns: 2, rows: 1, z: 1),
    ])

    static let teaTray = layout(id: "tea-tray", name: "Tea Tray", band: .small, [
        rect(x: 0, y: 0, columns: 6, rows: 5, z: 0),
        rect(x: 2, y: 2, columns: 4, rows: 3, z: 1),
    ])

    // MARK: - Medium

    static let teaTerrace = layout(id: "tea-terrace", name: "Tea Terrace", band: .medium, [
        rect(x: 0, y: 0, columns: 8, rows: 4, z: 0),
        rect(x: 2, y: 2, columns: 6, rows: 2, z: 1),
        rect(x: 6, y: 2, columns: 2, rows: 2, z: 2),
    ])

    static let lanternCourt = layout(id: "lantern-court", name: "Lantern Court", band: .medium, [
        rect(x: 0, y: 0, columns: 8, rows: 5, z: 0),
        rect(x: 4, y: 2, columns: 4, rows: 3, z: 1),
        rect(x: 6, y: 4, columns: 2, rows: 2, z: 2),
    ])

    static let cedarGate = layout(id: "cedar-gate", name: "Cedar Gate", band: .medium, [
        rect(x: 0, y: 0, columns: 8, rows: 6, z: 0),
        rect(x: 2, y: 2, columns: 6, rows: 4, z: 1),
    ])

    static let twinPagodas = layout(id: "twin-pagodas", name: "Twin Pagodas", band: .medium, [
        rect(x: 0, y: 0, columns: 4, rows: 6, z: 0),
        rect(x: 12, y: 0, columns: 4, rows: 6, z: 0),
        rect(x: 2, y: 2, columns: 2, rows: 4, z: 1),
        rect(x: 14, y: 2, columns: 2, rows: 4, z: 1),
        rect(x: 8, y: 4, columns: 2, rows: 4, z: 0),
        rect(x: 8, y: 6, columns: 2, rows: 2, z: 1),
    ])

    static let butterfly = layout(id: "butterfly", name: "Butterfly", band: .medium, [
        rect(x: 0, y: 2, columns: 4, rows: 4, z: 0),
        rect(x: 12, y: 2, columns: 4, rows: 4, z: 0),
        rect(x: 8, y: 0, columns: 2, rows: 6, z: 0),
        rect(x: 2, y: 4, columns: 2, rows: 2, z: 1),
        rect(x: 14, y: 4, columns: 2, rows: 2, z: 1),
        rect(x: 8, y: 4, columns: 2, rows: 2, z: 1),
    ])

    static let lotus = layout(id: "lotus", name: "Lotus", band: .medium, [
        rect(x: 6, y: 6, columns: 2, rows: 2, z: 0),
        rect(x: 6, y: 0, columns: 2, rows: 2, z: 0),
        rect(x: 6, y: 12, columns: 2, rows: 2, z: 0),
        rect(x: 0, y: 6, columns: 2, rows: 2, z: 0),
        rect(x: 12, y: 6, columns: 2, rows: 2, z: 0),
        rect(x: 2, y: 2, columns: 2, rows: 2, z: 0),
        rect(x: 10, y: 2, columns: 2, rows: 2, z: 0),
        rect(x: 2, y: 10, columns: 2, rows: 2, z: 0),
        rect(x: 10, y: 10, columns: 2, rows: 2, z: 0),
        rect(x: 6, y: 6, columns: 2, rows: 2, z: 1),
        rect(x: 6, y: 6, columns: 2, rows: 2, z: 2),
    ])

    static let diamond = layout(id: "diamond", name: "Diamond", band: .medium, [
        row(x: 6, y: 0, count: 2, z: 0),
        row(x: 4, y: 2, count: 4, z: 0),
        row(x: 2, y: 4, count: 6, z: 0),
        row(x: 0, y: 6, count: 8, z: 0),
        row(x: 2, y: 8, count: 6, z: 0),
        row(x: 4, y: 10, count: 4, z: 0),
        row(x: 6, y: 12, count: 2, z: 0),
        rect(x: 4, y: 4, columns: 4, rows: 2, z: 1),
    ])

    static let hourglass = layout(id: "hourglass", name: "Hourglass", band: .medium, [
        rect(x: 0, y: 0, columns: 8, rows: 2, z: 0),
        rect(x: 2, y: 4, columns: 6, rows: 2, z: 0),
        rect(x: 4, y: 8, columns: 4, rows: 2, z: 0),
        rect(x: 2, y: 12, columns: 6, rows: 2, z: 0),
        rect(x: 0, y: 16, columns: 8, rows: 2, z: 0),
        rect(x: 4, y: 8, columns: 4, rows: 2, z: 1),
    ])

    static let courtyard = layout(id: "courtyard", name: "Courtyard", band: .medium, [
        rect(x: 0, y: 0, columns: 8, rows: 1, z: 0),
        rect(x: 0, y: 10, columns: 8, rows: 1, z: 0),
        rect(x: 0, y: 2, columns: 1, rows: 4, z: 0),
        rect(x: 14, y: 2, columns: 1, rows: 4, z: 0),
        rect(x: 4, y: 4, columns: 4, rows: 2, z: 1),
    ])

    static let silkFan = layout(id: "silk-fan", name: "Silk Fan", band: .medium, [
        row(x: 6, y: 0, count: 2, z: 0),
        row(x: 4, y: 2, count: 4, z: 0),
        row(x: 2, y: 4, count: 6, z: 0),
        row(x: 0, y: 6, count: 8, z: 0),
        row(x: 2, y: 8, count: 6, z: 0),
        rect(x: 4, y: 4, columns: 4, rows: 2, z: 1),
    ])

    static let tideWave = layout(id: "tide-wave", name: "Tide Wave", band: .medium, [
        rect(x: 0, y: 0, columns: 4, rows: 2, z: 0),
        rect(x: 8, y: 2, columns: 4, rows: 2, z: 0),
        rect(x: 0, y: 4, columns: 4, rows: 2, z: 0),
        rect(x: 8, y: 6, columns: 4, rows: 2, z: 0),
        rect(x: 2, y: 2, columns: 2, rows: 1, z: 1),
        rect(x: 10, y: 4, columns: 2, rows: 1, z: 1),
    ])

    static let shield = layout(id: "shield", name: "Shield", band: .medium, [
        rect(x: 2, y: 0, columns: 6, rows: 2, z: 0),
        rect(x: 0, y: 4, columns: 8, rows: 3, z: 0),
        row(x: 2, y: 10, count: 6, z: 0),
        row(x: 4, y: 12, count: 4, z: 0),
        row(x: 6, y: 14, count: 2, z: 0),
        rect(x: 4, y: 4, columns: 4, rows: 2, z: 1),
    ])

    static let paperKite = layout(id: "paper-kite", name: "Paper Kite", band: .medium, [
        row(x: 6, y: 0, count: 2, z: 0),
        row(x: 4, y: 2, count: 4, z: 0),
        row(x: 2, y: 4, count: 6, z: 0),
        row(x: 4, y: 6, count: 4, z: 0),
        row(x: 6, y: 8, count: 2, z: 0),
        row(x: 6, y: 10, count: 2, z: 0),
        row(x: 6, y: 12, count: 2, z: 0),
        rect(x: 6, y: 4, columns: 2, rows: 2, z: 1),
    ])

    static let wishingWell = layout(id: "wishing-well", name: "Wishing Well", band: .medium, [
        rect(x: 0, y: 0, columns: 8, rows: 6, z: 0),
        rect(x: 2, y: 2, columns: 6, rows: 4, z: 1),
        rect(x: 4, y: 4, columns: 4, rows: 2, z: 2),
        rect(x: 6, y: 4, columns: 2, rows: 2, z: 3),
    ])

    // MARK: - Large and grand

    static let nightMarket = layout(id: "night-market", name: "Night Market", band: .large, [
        rect(x: 0, y: 0, columns: 8, rows: 8, z: 0),
        rect(x: 2, y: 2, columns: 6, rows: 6, z: 1),
        rect(x: 4, y: 4, columns: 4, rows: 4, z: 2),
    ])

    static let cloudFortress = layout(id: "cloud-fortress", name: "Cloud Fortress", band: .large, [
        rect(x: 0, y: 2, columns: 10, rows: 6, z: 0),
        rect(x: 2, y: 0, columns: 8, rows: 1, z: 0),
        rect(x: 2, y: 14, columns: 8, rows: 1, z: 0),
        rect(x: 4, y: 4, columns: 6, rows: 4, z: 1),
        rect(x: 6, y: 6, columns: 4, rows: 2, z: 2),
        rect(x: 8, y: 6, columns: 2, rows: 2, z: 3),
    ])

    static let moonGate = layout(id: "moon-gate", name: "Moon Gate", band: .large, [
        rect(x: 0, y: 0, columns: 8, rows: 10, z: 0),
        rect(x: 2, y: 2, columns: 6, rows: 8, z: 1),
        rect(x: 4, y: 4, columns: 4, rows: 6, z: 2),
        rect(x: 6, y: 6, columns: 2, rows: 4, z: 3),
    ])

    static let grandHall = layout(id: "grand-hall", name: "Grand Hall", band: .grand, [
        rect(x: 0, y: 0, columns: 8, rows: 10, z: 0),
        rect(x: 2, y: 2, columns: 6, rows: 8, z: 1),
        rect(x: 4, y: 4, columns: 4, rows: 6, z: 2),
        rect(x: 6, y: 6, columns: 2, rows: 4, z: 3),
        rect(x: 6, y: 8, columns: 2, rows: 2, z: 4),
    ])

    static let turtleGarden = layout(id: "turtle-garden", name: "Turtle Garden", band: .grand, [
        rect(x: 2, y: 0, columns: 10, rows: 1, z: 0),
        rect(x: 0, y: 2, columns: 12, rows: 6, z: 0),
        rect(x: 2, y: 14, columns: 10, rows: 1, z: 0),
        [Slot(x: -2, y: 6, z: 0), Slot(x: -2, y: 8, z: 0), Slot(x: 24, y: 6, z: 0), Slot(x: 24, y: 8, z: 0)],
        rect(x: 4, y: 4, columns: 6, rows: 6, z: 1),
        rect(x: 6, y: 6, columns: 4, rows: 4, z: 2),
        rect(x: 8, y: 6, columns: 2, rows: 4, z: 3),
        rect(x: 8, y: 8, columns: 2, rows: 2, z: 4),
    ])

    static let fortressKeep = layout(id: "fortress-keep", name: "Fortress Keep", band: .large, [
        rect(x: 0, y: 0, columns: 8, rows: 8, z: 0),
        rect(x: 2, y: 2, columns: 6, rows: 6, z: 1),
        rect(x: 4, y: 4, columns: 4, rows: 4, z: 2),
        rect(x: 6, y: 6, columns: 2, rows: 2, z: 3),
    ])

    static let dragonSpine = layout(id: "dragon-spine", name: "Dragon Spine", band: .large, [
        rect(x: 0, y: 4, columns: 12, rows: 2, z: 0),
        rect(x: 2, y: 0, columns: 2, rows: 2, z: 0),
        rect(x: 8, y: 0, columns: 2, rows: 2, z: 0),
        rect(x: 14, y: 0, columns: 2, rows: 2, z: 0),
        rect(x: 2, y: 8, columns: 2, rows: 2, z: 0),
        rect(x: 8, y: 8, columns: 2, rows: 2, z: 0),
        rect(x: 14, y: 8, columns: 2, rows: 2, z: 0),
        rect(x: 4, y: 4, columns: 8, rows: 2, z: 1),
        rect(x: 8, y: 4, columns: 4, rows: 2, z: 2),
    ])

    static let harbor = layout(id: "harbor", name: "Harbor", band: .large, [
        rect(x: 0, y: 0, columns: 4, rows: 6, z: 0),
        rect(x: 12, y: 0, columns: 4, rows: 6, z: 0),
        rect(x: 8, y: 2, columns: 2, rows: 4, z: 0),
        rect(x: 2, y: 2, columns: 2, rows: 4, z: 1),
        rect(x: 14, y: 2, columns: 2, rows: 4, z: 1),
        rect(x: 8, y: 4, columns: 2, rows: 2, z: 1),
    ])

    static let canyon = layout(id: "canyon", name: "Canyon", band: .large, [
        rect(x: 0, y: 0, columns: 3, rows: 7, z: 0),
        rect(x: 12, y: 0, columns: 3, rows: 7, z: 0),
        rect(x: 6, y: 2, columns: 3, rows: 6, z: 0),
        rect(x: 2, y: 4, columns: 2, rows: 4, z: 1),
        rect(x: 14, y: 4, columns: 2, rows: 4, z: 1),
    ])

    static let crown = layout(id: "crown", name: "Crown", band: .large, [
        rect(x: 0, y: 6, columns: 10, rows: 3, z: 0),
        rect(x: 0, y: 2, columns: 2, rows: 2, z: 0),
        rect(x: 4, y: 0, columns: 2, rows: 3, z: 0),
        rect(x: 8, y: 2, columns: 2, rows: 2, z: 0),
        rect(x: 16, y: 2, columns: 2, rows: 2, z: 0),
        rect(x: 4, y: 8, columns: 6, rows: 2, z: 1),
        rect(x: 8, y: 8, columns: 2, rows: 2, z: 2),
    ])

    static let temple = layout(id: "temple", name: "Temple", band: .large, [
        rect(x: 0, y: 4, columns: 10, rows: 4, z: 0),
        rect(x: 2, y: 0, columns: 8, rows: 2, z: 0),
        rect(x: 2, y: 2, columns: 8, rows: 3, z: 1),
        rect(x: 4, y: 4, columns: 6, rows: 2, z: 2),
        rect(x: 6, y: 4, columns: 4, rows: 2, z: 3),
    ])

    static let observatory = layout(id: "observatory", name: "Observatory", band: .large, [
        rect(x: 2, y: 2, columns: 8, rows: 6, z: 0),
        rect(x: 0, y: 6, columns: 1, rows: 2, z: 0),
        rect(x: 18, y: 6, columns: 1, rows: 2, z: 0),
        rect(x: 8, y: 0, columns: 2, rows: 1, z: 0),
        rect(x: 4, y: 4, columns: 6, rows: 4, z: 1),
        rect(x: 6, y: 6, columns: 4, rows: 2, z: 2),
        rect(x: 8, y: 6, columns: 2, rows: 2, z: 3),
    ])

    static let orchard = layout(id: "orchard", name: "Orchard", band: .large, [
        rect(x: 0, y: 0, columns: 3, rows: 3, z: 0),
        rect(x: 8, y: 0, columns: 3, rows: 3, z: 0),
        rect(x: 16, y: 0, columns: 3, rows: 3, z: 0),
        rect(x: 0, y: 8, columns: 3, rows: 3, z: 0),
        rect(x: 8, y: 8, columns: 3, rows: 3, z: 0),
        rect(x: 16, y: 8, columns: 3, rows: 3, z: 0),
        rect(x: 2, y: 2, columns: 2, rows: 2, z: 1),
        rect(x: 10, y: 2, columns: 2, rows: 2, z: 1),
        rect(x: 18, y: 2, columns: 2, rows: 2, z: 1),
        rect(x: 10, y: 10, columns: 2, rows: 2, z: 1),
    ])

    static let citadel = layout(id: "citadel", name: "Citadel", band: .grand, [
        centeredRow(count: 4, y: 0, z: 0, centerX: 7),
        centeredRow(count: 6, y: 2, z: 0, centerX: 7),
        rect(x: 0, y: 4, columns: 8, rows: 9, z: 0),
        rect(x: 2, y: 6, columns: 6, rows: 7, z: 1),
        rect(x: 4, y: 8, columns: 4, rows: 5, z: 2),
        rect(x: 6, y: 10, columns: 2, rows: 3, z: 3),
        rect(x: 6, y: 12, columns: 2, rows: 2, z: 4),
    ])

    static let spiralTerrace = layout(id: "spiral-terrace", name: "Spiral Terrace", band: .large, [
        rect(x: 0, y: 0, columns: 8, rows: 8, z: 0),
        rect(x: 2, y: 2, columns: 6, rows: 6, z: 1),
        rect(x: 4, y: 4, columns: 4, rows: 4, z: 2),
        rect(x: 6, y: 6, columns: 2, rows: 2, z: 3),
    ])

    static let twinBridges = layout(id: "twin-bridges", name: "Twin Bridges", band: .large, [
        rect(x: 0, y: 0, columns: 3, rows: 3, z: 0),
        rect(x: 14, y: 0, columns: 3, rows: 3, z: 0),
        rect(x: 0, y: 10, columns: 3, rows: 3, z: 0),
        rect(x: 14, y: 10, columns: 3, rows: 3, z: 0),
        rect(x: 6, y: 2, columns: 4, rows: 2, z: 0),
        rect(x: 6, y: 10, columns: 4, rows: 2, z: 0),
        rect(x: 8, y: 6, columns: 2, rows: 2, z: 0),
        rect(x: 8, y: 2, columns: 2, rows: 2, z: 1),
        rect(x: 8, y: 10, columns: 2, rows: 2, z: 1),
    ])

    static let flowerCourt = layout(id: "flower-court", name: "Flower Court", band: .large, [
        rect(x: 6, y: 6, columns: 4, rows: 4, z: 0),
        rect(x: 6, y: 0, columns: 4, rows: 2, z: 0),
        rect(x: 6, y: 14, columns: 4, rows: 2, z: 0),
        rect(x: 0, y: 6, columns: 2, rows: 4, z: 0),
        rect(x: 14, y: 6, columns: 2, rows: 4, z: 0),
        rect(x: 8, y: 8, columns: 2, rows: 2, z: 1),
        rect(x: 8, y: 8, columns: 2, rows: 2, z: 2),
    ])

    static let longTurtle = layout(id: "long-turtle", name: "Long Turtle", band: .grand, [
        rect(x: 4, y: 0, columns: 8, rows: 1, z: 0),
        rect(x: 0, y: 2, columns: 12, rows: 6, z: 0),
        rect(x: 4, y: 14, columns: 8, rows: 1, z: 0),
        [Slot(x: -2, y: 6, z: 0), Slot(x: -2, y: 8, z: 0), Slot(x: 24, y: 6, z: 0), Slot(x: 24, y: 8, z: 0)],
        rect(x: 4, y: 4, columns: 8, rows: 4, z: 1),
        rect(x: 6, y: 6, columns: 6, rows: 2, z: 2),
        rect(x: 8, y: 6, columns: 4, rows: 2, z: 3),
        rect(x: 10, y: 6, columns: 2, rows: 2, z: 4),
    ])
}
