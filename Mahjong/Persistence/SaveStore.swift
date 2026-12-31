import Foundation

/// File-backed progress store. All disk work stays on this actor, off the main thread.
actor SaveStore {
    private let fileURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(fileURL: URL = SaveStore.defaultURL()) {
        self.fileURL = fileURL
        encoder.outputFormatting = [.sortedKeys]
    }

    static func defaultURL() -> URL {
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let folder = root.appendingPathComponent("SakuraMahjong", isDirectory: true)
        return folder.appendingPathComponent("progress.json")
    }

    static func legacyURL() -> URL {
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return root.appendingPathComponent("LanternGrove", isDirectory: true).appendingPathComponent("progress.json")
    }

    func load() -> PlayerProgress {
        do {
            let source = FileManager.default.fileExists(atPath: fileURL.path) ? fileURL : SaveStore.legacyURL()
            let data = try Data(contentsOf: source)
            var progress = try decoder.decode(PlayerProgress.self, from: data)
            progress.refreshDaily()
            progress.clampToCampaign()
            return progress
        } catch {
            return .fresh()
        }
    }

    func save(_ progress: PlayerProgress) {
        do {
            let folder = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let data = try encoder.encode(progress)
            try data.write(to: fileURL, options: [.atomic])
        } catch {
            // Persistence failures should not interrupt play; the next successful save recovers.
        }
    }

    func reset() {
        try? FileManager.default.removeItem(at: fileURL)
    }
}
