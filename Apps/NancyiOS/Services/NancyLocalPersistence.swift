import Foundation
import NancyCore

struct NancyPersistedState: Codable, Equatable, Sendable {
    var profile: UserProfile = UserProfile()
    var memories: [MemoryEntry] = []
    var receipts: [ActionReceipt] = []
    var chatTurns: [ChatTurn] = []
    var cachedBrief: DailyBrief?
    var lastActiveAt: Date?
    var lastEveningWrappedDayKey: String?
}

final class NancyLocalPersistence: @unchecked Sendable {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(fileManager: FileManager = .default) {
        let baseDir = fileManager.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first ?? fileManager.temporaryDirectory
        let dir = baseDir.appendingPathComponent("Nancy", isDirectory: true)
        try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        self.fileURL = dir.appendingPathComponent("nancy-state-v1.json")

        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder = enc

        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        self.decoder = dec
    }

    func load() -> NancyPersistedState {
        guard let data = try? Data(contentsOf: fileURL),
              let state = try? decoder.decode(NancyPersistedState.self, from: data)
        else {
            return NancyPersistedState()
        }
        return state
    }

    func save(_ state: NancyPersistedState) {
        guard let data = try? encoder.encode(state) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    func wipeAll() {
        try? FileManager.default.removeItem(at: fileURL)
    }
}
