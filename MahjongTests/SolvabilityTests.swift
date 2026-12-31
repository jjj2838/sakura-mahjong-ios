import XCTest
@testable import Mahjong

final class SolvabilityTests: XCTestCase {
    func testCampaignHasOneThousandLevelsAndManyLayouts() {
        XCTAssertEqual(LevelCatalog.campaignCount, 1_000)
        XCTAssertEqual(LevelCatalog.campaign.count, 1_000)
        XCTAssertGreaterThanOrEqual(LayoutCatalog.all.count, 40)
        XCTAssertEqual(Set(LayoutCatalog.all.map(\.id)).count, LayoutCatalog.all.count)
    }

    func testLayoutsAreEvenAndUnique() {
        for layout in LayoutCatalog.all {
            XCTAssertTrue(layout.tileCount.isMultiple(of: 2), layout.id)
            XCTAssertEqual(Set(layout.slots).count, layout.slots.count, layout.id)
            XCTAssertGreaterThan(layout.tileCount, 0, layout.id)
        }
    }

    func testEveryCampaignLevelIsSolvable() throws {
        for level in LevelCatalog.campaign {
            let deal = try LevelCatalog.deal(for: level)
            XCTAssertTrue(SolvableDealer.verify(deal), "Level \(level.number) failed verification")
            let session = GameSession(level: level, deal: deal)
            XCTAssertTrue(session.playSolution(), "Level \(level.number) solution did not clear")
            XCTAssertTrue(session.isWon)
        }
    }

    func testCampaignPlanIsDeterministic() {
        for number in [1, 5, 10, 250, 500, 750, 1_000] {
            XCTAssertEqual(LevelCatalog.plan(number), LevelCatalog.level(number))
            XCTAssertEqual(LevelCatalog.plan(number).seed, LevelCatalog.plan(number).seed)
            XCTAssertEqual(LevelCatalog.plan(number).layoutID, LevelCatalog.level(number).layoutID)
        }
    }

    func testDifficultyCurveHasSpikesAndBreathers() {
        XCTAssertEqual(LevelCatalog.level(1).difficulty, .normal)
        XCTAssertEqual(LevelCatalog.level(1).pace, .steady)
        XCTAssertEqual(LevelCatalog.level(5).pace, .breather)
        XCTAssertEqual(LevelCatalog.level(10).pace, .spike)
        XCTAssertEqual(LevelCatalog.level(1_000).difficulty, .superHard)

        let early = LevelCatalog.campaign.prefix(120)
        let late = LevelCatalog.campaign.suffix(120)
        XCTAssertGreaterThan(early.filter { $0.difficulty == .normal }.count, early.filter { $0.difficulty == .superHard }.count)
        XCTAssertGreaterThan(late.filter { $0.difficulty == .superHard }.count, late.filter { $0.difficulty == .normal }.count)

        let spike = LevelCatalog.level(400)
        let breather = LevelCatalog.level(405)
        XCTAssertEqual(spike.pace, .spike)
        XCTAssertEqual(breather.pace, .breather)
        XCTAssertGreaterThanOrEqual(spike.faceCount, breather.faceCount)
    }

    func testEveryLayoutAppearsInTheCampaign() {
        let used = Set(LevelCatalog.campaign.map(\.layoutID))
        XCTAssertEqual(used.count, LayoutCatalog.all.count)
    }

    func testChapterPagingCoversTheCampaign() {
        XCTAssertEqual(LevelCatalog.chapterCount, 20)
        XCTAssertEqual(LevelCatalog.levels(in: 1).count, 50)
        XCTAssertEqual(LevelCatalog.levels(in: 20).first?.number, 951)
        XCTAssertEqual(LevelCatalog.chapter(for: 1_000), 20)
        XCTAssertEqual(LevelCatalog.levels(in: 1).count + LevelCatalog.levels(in: 20).count, 100)
    }

    func testDailyChallengesAreSolvable() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let start = Date(timeIntervalSince1970: 1_767_225_600) // 2026-01-01
        for offset in 0..<14 {
            let date = calendar.date(byAdding: .day, value: offset, to: start)!
            let level = DailyChallenge.level(for: date, calendar: calendar)
            let deal = try LevelCatalog.deal(for: level)
            XCTAssertTrue(SolvableDealer.verify(deal), "Daily \(DailyChallenge.dayKey(for: date, calendar: calendar))")
            let session = GameSession(level: level, deal: deal)
            XCTAssertTrue(session.playSolution())
        }
    }

    func testShuffleLeavesASolvableBoard() throws {
        let level = LevelCatalog.level(12)
        let deal = try LevelCatalog.deal(for: level)
        let session = GameSession(level: level, deal: deal)
        let pair = try XCTUnwrap(deal.solution.first)
        _ = session.tap(pair.first)
        _ = session.tap(pair.second)
        _ = try session.shuffle(seed: 42)
        XCTAssertNotNil(BoardRules.matchingPair(in: session.tiles))
        XCTAssertEqual(session.remaining, LayoutCatalog.layout(id: level.layoutID).tileCount - 2)
    }

    func testCoinRewardsScaleWithChapter() {
        let early = Economy.winReward(stars: 3, difficulty: .normal, levelNumber: 1)
        let late = Economy.winReward(stars: 3, difficulty: .superHard, levelNumber: 1_000)
        XCTAssertGreaterThan(late, early)
    }

    func testProgressClampsToCampaignBounds() {
        var progress = PlayerProgress.fresh()
        progress.highestUnlocked = 4_000
        progress.currentLevel = 0
        progress.coins = -8
        progress.clampToCampaign()
        XCTAssertEqual(progress.highestUnlocked, 1_000)
        XCTAssertEqual(progress.currentLevel, 1)
        XCTAssertEqual(progress.coins, 0)
    }

    func testDailyCountdownEndsAtNextMidnight() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let noon = Date(timeIntervalSince1970: 1_767_268_800) // 2026-01-01 12:00 UTC
        let remaining = DailyChallenge.countdown(now: noon, calendar: calendar)
        XCTAssertEqual(remaining, 12 * 3600, accuracy: 0.5)
    }
}
