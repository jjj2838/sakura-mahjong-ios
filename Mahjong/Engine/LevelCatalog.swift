import Foundation

enum LevelCatalog {
    static let campaignCount = 1_000
    static let levelsPerChapter = 50
    static var chapterCount: Int { campaignCount / levelsPerChapter }

    static let chapterTitles: [String] = [
        "Moon Pond", "Stone Path", "Quiet Bridge", "Tea Terrace", "Lantern Court",
        "Cedar Gate", "Twin Pagodas", "Butterfly Walk", "Lotus Basin", "Night Market",
        "Cloud Fortress", "Moon Gate", "Harbor Lights", "Temple Steps", "Dragon Spine",
        "Observatory", "Citadel", "Flower Court", "Long Turtle", "Grand Hall",
    ]

    static let campaign: [LevelDefinition] = (1...campaignCount).map(plan)

    static func level(_ number: Int) -> LevelDefinition {
        let clamped = max(1, min(campaignCount, number))
        return campaign[clamped - 1]
    }

    static func chapter(for level: Int) -> Int {
        let clamped = max(1, min(campaignCount, level))
        return (clamped - 1) / levelsPerChapter + 1
    }

    static func chapterTitle(_ chapter: Int) -> String {
        let index = max(0, min(chapterTitles.count - 1, chapter - 1))
        return chapterTitles[index]
    }

    static func levels(in chapter: Int) -> [LevelDefinition] {
        let clamped = max(1, min(chapterCount, chapter))
        let start = (clamped - 1) * levelsPerChapter + 1
        let end = min(campaignCount, start + levelsPerChapter - 1)
        return Array(campaign[(start - 1)..<end])
    }

    static func deal(for level: LevelDefinition) throws -> Deal {
        let layout = LayoutCatalog.layout(id: level.layoutID)
        return try SolvableDealer.deal(
            slots: layout.slots,
            faceIDs: FaceCatalog.ids(count: level.faceCount),
            seed: level.seed
        )
    }

    /// Deterministic campaign plan. The same level number always yields the same board recipe.
    static func plan(_ number: Int) -> LevelDefinition {
        let pace = pace(for: number)
        let difficulty = difficulty(for: number, pace: pace)
        let layout = openingLayout(for: number) ?? chooseLayout(number: number, difficulty: difficulty, pace: pace)
        let faces = number == 12 ? 26 : faceCount(for: number, difficulty: difficulty, pace: pace, layout: layout)
        return LevelDefinition(
            number: number,
            layoutID: layout.id,
            faceCount: faces,
            seed: SeedHash.hash("lantern-grove-level-\(number)"),
            difficulty: difficulty,
            pace: pace,
            chapter: chapter(for: number),
            isDaily: false
        )
    }

    static func pace(for number: Int) -> LevelPace {
        if number <= 4 { return .steady }
        if number.isMultiple(of: 10) { return .spike }
        if number.isMultiple(of: 10) == false && number % 10 == 5 { return .breather }
        return .steady
    }

    static func difficulty(for number: Int, pace: LevelPace) -> Difficulty {
        var tier: Difficulty
        switch number {
        case ...160: tier = .normal
        case ...480: tier = .hard
        default: tier = .superHard
        }

        switch pace {
        case .spike:
            tier = tier == .normal ? .hard : .superHard
        case .breather:
            tier = tier == .superHard ? .hard : .normal
        case .steady:
            break
        }
        return tier
    }

    private static func openingLayout(for number: Int) -> BoardLayout? {
        switch number {
        case 1: return LayoutCatalog.smallPyramid
        case 2: return LayoutCatalog.moonPond
        case 3: return LayoutCatalog.stoneSteps
        case 12: return LayoutCatalog.zenPyramid
        default: return nil
        }
    }

    private static func chooseLayout(number: Int, difficulty: Difficulty, pace: LevelPace) -> BoardLayout {
        let band = band(for: difficulty, pace: pace, number: number)
        let pool = LayoutCatalog.layouts(in: band)
        let usable = pool.isEmpty ? LayoutCatalog.all : pool
        let index = Int(SeedHash.hash("lantern-grove-layout-\(number)") % UInt64(usable.count))
        return usable[index]
    }

    private static func band(for difficulty: Difficulty, pace: LevelPace, number: Int) -> LayoutBand {
        if number <= 6 { return .small }
        switch (difficulty, pace) {
        case (.normal, .breather): return .small
        case (.normal, _): return number < 80 ? .small : .medium
        case (.hard, .breather): return .medium
        case (.hard, .spike): return .large
        case (.hard, _): return .medium
        case (.superHard, .breather): return .large
        case (.superHard, .spike): return .grand
        case (.superHard, _): return number < 760 ? .large : .grand
        }
    }

    private static func faceCount(for number: Int, difficulty: Difficulty, pace: LevelPace, layout: BoardLayout) -> Int {
        let base: Int
        switch difficulty {
        case .normal:
            base = 6 + number / 35
        case .hard:
            base = 16 + max(0, number - 160) / 40
        case .superHard:
            base = 24 + max(0, number - 480) / 45
        }
        var faces = base
        switch pace {
        case .spike: faces += 3
        case .breather: faces -= 3
        case .steady: break
        }
        let pairLimit = max(4, layout.tileCount / 2)
        return max(4, min(FaceCatalog.all.count, pairLimit, faces))
    }
}
