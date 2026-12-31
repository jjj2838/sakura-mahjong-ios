import Foundation

struct LevelRecord: Codable, Equatable, Sendable {
    var stars: Int
    var bestScore: Int
}

struct DailyRecord: Codable, Equatable, Sendable {
    var dayKey: String
    var completed: Bool
    var stars: Int
}

struct PlayerProgress: Codable, Equatable, Sendable {
    var coins: Int
    var highestUnlocked: Int
    var currentLevel: Int
    var records: [String: LevelRecord]
    var daily: DailyRecord
    var soundEnabled: Bool
    var hapticsEnabled: Bool
    var hasSeenTutorial: Bool

    mutating func clampToCampaign() {
        highestUnlocked = min(max(1, highestUnlocked), LevelCatalog.campaignCount)
        currentLevel = min(max(1, currentLevel), LevelCatalog.campaignCount)
        coins = max(0, coins)
    }

    static func fresh(now: Date = Date()) -> PlayerProgress {
        PlayerProgress(
            coins: Economy.startingCoins,
            highestUnlocked: 1,
            currentLevel: 1,
            records: [:],
            daily: DailyRecord(dayKey: DailyChallenge.dayKey(for: now), completed: false, stars: 0),
            soundEnabled: true,
            hapticsEnabled: true,
            hasSeenTutorial: false
        )
    }

    mutating func refreshDaily(now: Date = Date()) {
        let key = DailyChallenge.dayKey(for: now)
        if daily.dayKey != key {
            daily = DailyRecord(dayKey: key, completed: false, stars: 0)
        }
    }

    func stars(for level: Int) -> Int {
        records[String(level)]?.stars ?? 0
    }

    mutating func recordWin(level: LevelDefinition, stars: Int, score: Int, now: Date = Date()) -> Int {
        refreshDaily(now: now)
        let reward: Int
        if level.isDaily {
            let already = daily.completed
            daily.completed = true
            daily.stars = max(daily.stars, stars)
            reward = already ? 0 : Economy.dailyReward
        } else {
            let key = String(level.number)
            let previous = records[key]
            records[key] = LevelRecord(
                stars: max(previous?.stars ?? 0, stars),
                bestScore: max(previous?.bestScore ?? 0, score)
            )
            if level.number >= highestUnlocked {
                highestUnlocked = min(LevelCatalog.campaignCount, level.number + 1)
            }
            currentLevel = min(LevelCatalog.campaignCount, max(currentLevel, level.number + 1))
            reward = Economy.winReward(stars: stars, difficulty: level.difficulty, levelNumber: level.number)
        }
        coins += reward
        return reward
    }

    mutating func spend(_ amount: Int) -> Bool {
        guard coins >= amount else { return false }
        coins -= amount
        return true
    }
}
