import Foundation

enum Economy {
    static let startingCoins = 60
    static let hintCost = 6
    static let shuffleCost = 10
    static let dailyReward = 24

    static func winReward(stars: Int, difficulty: Difficulty, levelNumber: Int = 1) -> Int {
        let base: Int
        switch difficulty {
        case .normal: base = 8
        case .hard: base = 12
        case .superHard: base = 16
        }
        let chapterBonus = max(0, (LevelCatalog.chapter(for: max(1, levelNumber)) - 1) / 2)
        return base + max(1, stars) * 3 + chapterBonus
    }

    static func stars(hints: Int, shuffles: Int, undos: Int) -> Int {
        let assists = hints + shuffles
        if assists == 0 && undos <= 2 { return 3 }
        if assists <= 2 && undos <= 6 { return 2 }
        return 1
    }
}
