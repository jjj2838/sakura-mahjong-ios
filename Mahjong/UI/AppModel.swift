import Combine
import Foundation

enum Route: Equatable {
    case home
    case levels
    case play
}

@MainActor
final class AppModel: ObservableObject {
    @Published var progress = PlayerProgress.fresh()
    @Published var route: Route = .home
    @Published var session: GameSession?
    @Published var hintPair: MatchPair?
    @Published var statusMessage: String?
    @Published var winReward: Int?
    @Published var showStuck = false
    @Published var showSettings = false
    @Published var isReady = false
    @Published var now = Date()

    let audio = ProceduralAudio()
    let haptics = HapticsController()
    private let store = SaveStore()
    private var clock: Task<Void, Never>?

    var currentLevel: LevelDefinition {
        LevelCatalog.level(progress.currentLevel)
    }

    var dailyLevel: LevelDefinition {
        DailyChallenge.level(for: now)
    }

    func bootstrap() async {
        let loaded = await store.load()
        progress = loaded
        audio.isEnabled = loaded.soundEnabled
        haptics.isEnabled = loaded.hapticsEnabled
        audio.prepare()
        haptics.prewarm()
        isReady = true
        startClock()
    }

    func startCampaignLevel(_ number: Int? = nil) {
        let level = LevelCatalog.level(number ?? progress.currentLevel)
        start(level)
    }

    func startDaily() {
        progress.refreshDaily(now: now)
        start(dailyLevel)
    }

    @discardableResult
    func tapTile(_ id: Int) -> SessionEvent {
        guard let session else { return .ignored }
        hintPair = nil
        let event = session.tap(id)
        handle(event)
        return event
    }

    func undo() {
        guard let session else { return }
        let event = session.undo()
        if case .undone = event {
            audio.tap()
            haptics.tap()
            objectWillChange.send()
        }
    }

    func hint() {
        guard let session else { return }
        guard progress.spend(Economy.hintCost) else {
            statusMessage = "Need \(Economy.hintCost) coins for a hint"
            haptics.warning()
            return
        }
        let event = session.hint()
        if case .hinted(let pair) = event {
            hintPair = pair
            audio.tap()
            haptics.tap()
            persist()
            objectWillChange.send()
        } else {
            progress.coins += Economy.hintCost
        }
    }

    func shuffle(freeRescue: Bool = false) {
        guard let session else { return }
        if !freeRescue {
            guard progress.spend(Economy.shuffleCost) else {
                statusMessage = "Need \(Economy.shuffleCost) coins to shuffle"
                haptics.warning()
                return
            }
        }
        do {
            let seed = SeedHash.hash("shuffle-\(session.moves)-\(session.shufflesUsed)-\(now.timeIntervalSince1970)")
            let event = try session.shuffle(seed: seed)
            showStuck = false
            hintPair = nil
            audio.shuffle()
            haptics.match()
            persist()
            objectWillChange.send()
            if event == .stuck { showStuck = true }
            if event == .won { finishWin() }
        } catch {
            if !freeRescue { progress.coins += Economy.shuffleCost }
            statusMessage = "Shuffle failed. Try again."
        }
    }

    func leaveGame() {
        session = nil
        hintPair = nil
        showStuck = false
        winReward = nil
        route = .home
    }

    func advanceAfterWin() {
        let wasDaily = session?.level.isDaily == true
        winReward = nil
        session = nil
        if wasDaily {
            route = .home
        } else {
            startCampaignLevel(progress.currentLevel)
        }
    }

    func updateSettings(sound: Bool? = nil, haptics enabled: Bool? = nil) {
        if let sound {
            progress.soundEnabled = sound
            audio.isEnabled = sound
        }
        if let enabled {
            progress.hapticsEnabled = enabled
            haptics.isEnabled = enabled
        }
        persist()
    }

    func resetProgress() {
        progress = .fresh()
        audio.isEnabled = true
        haptics.isEnabled = true
        session = nil
        route = .home
        Task { await store.reset() }
        persist()
    }

    func markTutorialSeen() {
        progress.hasSeenTutorial = true
        persist()
    }

    private func start(_ level: LevelDefinition) {
        do {
            let deal = try LevelCatalog.deal(for: level)
            session = GameSession(level: level, deal: deal)
            hintPair = nil
            showStuck = false
            winReward = nil
            statusMessage = nil
            route = .play
            haptics.prewarm()
        } catch {
            statusMessage = "Could not deal this board."
        }
    }

    private func handle(_ event: SessionEvent) {
        switch event {
        case .ignored, .deselected:
            break
        case .blocked:
            audio.blocked()
            haptics.blocked()
        case .selected, .mismatched:
            audio.tap()
            haptics.tap()
        case .matched:
            audio.match()
            haptics.match()
        case .stuck:
            audio.blocked()
            haptics.warning()
            showStuck = true
        case .won:
            finishWin()
        case .hinted, .shuffled, .undone:
            break
        }
        objectWillChange.send()
    }

    private func finishWin() {
        guard let session else { return }
        audio.win()
        haptics.win()
        let reward = progress.recordWin(level: session.level, stars: session.stars, score: session.score, now: now)
        winReward = reward
        persist()
    }

    private func persist() {
        let snapshot = progress
        Task {
            await store.save(snapshot)
        }
    }

    private func startClock() {
        clock?.cancel()
        clock = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                await MainActor.run {
                    self?.now = Date()
                    self?.progress.refreshDaily()
                }
            }
        }
    }
}
