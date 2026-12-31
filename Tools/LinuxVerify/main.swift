import Foundation

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let blocked = [
    Tile(id: 0, x: 0, y: 0, z: 0, face: "bam-2", removed: false),
    Tile(id: 1, x: 2, y: 0, z: 0, face: "bam-3", removed: false),
    Tile(id: 2, x: 4, y: 0, z: 0, face: "bam-2", removed: false),
]
if BoardRules.isFree(blocked[1], among: blocked) { fail("middle tile should be blocked") }
if !BoardRules.isFree(blocked[0], among: blocked) { fail("edge tile should be free") }

if FaceCatalog.all.count != 42 { fail("expected 42 tile faces") }
if !BoardRules.matches("flower-plum", "flower-orchid") { fail("flowers should match") }
if !BoardRules.matches("season-spring", "season-winter") { fail("seasons should match") }
if BoardRules.matches("flower-plum", "season-spring") { fail("flower should not match season") }
if BoardRules.matches("dot-1", "dot-2") { fail("different dots should not match") }

if LayoutCatalog.all.count < 40 { fail("expected at least 40 layouts") }
for layout in LayoutCatalog.all {
    if !layout.tileCount.isMultiple(of: 2) { fail("\(layout.id) odd count") }
    if Set(layout.slots).count != layout.slots.count { fail("\(layout.id) duplicate slots") }
}

if LevelCatalog.campaignCount != 1_000 { fail("campaign should have 1000 levels") }
if LevelCatalog.level(1) != LevelCatalog.plan(1) { fail("level plan is not deterministic") }

var usedLayouts = Set<String>()
let started = Date()
for level in LevelCatalog.campaign {
    usedLayouts.insert(level.layoutID)
    do {
        let deal = try LevelCatalog.deal(for: level)
        if !SolvableDealer.verify(deal) { fail("level \(level.number) verify") }
        let session = GameSession(level: level, deal: deal)
        if !session.playSolution() { fail("level \(level.number) play") }
    } catch {
        fail("level \(level.number) threw \(error)")
    }
    if level.number.isMultiple(of: 100) {
        print("cleared through level \(level.number)")
    }
}

let catalogIDs = Set(LayoutCatalog.all.map(\.id))
if !catalogIDs.isSubset(of: usedLayouts) {
    fail("campaign missed layouts: \(catalogIDs.subtracting(usedLayouts).sorted())")
}

var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(secondsFromGMT: 0)!
let start = Date(timeIntervalSince1970: 1_767_225_600)
for offset in 0..<14 {
    let date = calendar.date(byAdding: .day, value: offset, to: start)!
    let level = DailyChallenge.level(for: date, calendar: calendar)
    do {
        let deal = try LevelCatalog.deal(for: level)
        if !SolvableDealer.verify(deal) { fail("daily verify") }
        let session = GameSession(level: level, deal: deal)
        if !session.playSolution() { fail("daily play") }
    } catch {
        fail("daily threw \(error)")
    }
}

let early = LevelCatalog.level(1)
let late = LevelCatalog.level(LevelCatalog.campaignCount)
if early.difficulty != .normal { fail("level 1 should be Normal") }
if late.difficulty != .superHard { fail("final level should be Super Hard") }
if LevelCatalog.level(10).pace != .spike { fail("level 10 should be a spike") }
if LevelCatalog.level(5).pace != .breather { fail("level 5 should be a breather") }

let elapsed = Date().timeIntervalSince(started)
print("OK: \(LevelCatalog.campaignCount) campaign levels and 14 daily boards are solvable")
print("Layouts: \(LayoutCatalog.all.count), used: \(usedLayouts.count), seconds: \(String(format: "%.1f", elapsed))")
