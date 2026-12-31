import Foundation

enum DailyChallenge {
    static func dayKey(for date: Date = Date(), calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let year = parts.year ?? 1970
        let month = parts.month ?? 1
        let day = parts.day ?? 1
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    static func nextMidnight(after date: Date = Date(), calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: date)
        return calendar.date(byAdding: .day, value: 1, to: start) ?? date.addingTimeInterval(86_400)
    }

    static func countdown(now: Date = Date(), calendar: Calendar = .current) -> TimeInterval {
        max(0, nextMidnight(after: now, calendar: calendar).timeIntervalSince(now))
    }

    static func formattedCountdown(now: Date = Date(), calendar: Calendar = .current) -> String {
        let remaining = Int(countdown(now: now, calendar: calendar))
        let hours = remaining / 3600
        let minutes = (remaining % 3600) / 60
        let seconds = remaining % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }

    static func level(for date: Date = Date(), calendar: Calendar = .current) -> LevelDefinition {
        let key = dayKey(for: date, calendar: calendar)
        let seed = SeedHash.hash("lantern-grove-daily-\(key)")
        let layouts = LayoutCatalog.dailyLayouts
        let layout = layouts[Int(seed % UInt64(layouts.count))]
        let faceCount = min(FaceCatalog.all.count, 22 + Int(seed % 8))
        return LevelDefinition(
            number: 0,
            layoutID: layout.id,
            faceCount: faceCount,
            seed: seed,
            difficulty: Difficulty.grade(tiles: layout.tileCount, layers: layout.layerCount, faces: faceCount),
            pace: .steady,
            chapter: 0,
            isDaily: true
        )
    }
}
