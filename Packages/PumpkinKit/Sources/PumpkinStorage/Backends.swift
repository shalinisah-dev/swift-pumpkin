import Foundation
import PumpkinDomain

// Everything in this file is `internal`. The app cannot import it, which is
// the point of the facade: swap JSON for SQLite or SwiftData here, and no
// screen changes.

protocol StorageBackend: Sendable {
    func loadAll() async throws -> [ThankYouNote]
    func upsert(_ note: ThankYouNote) async throws
    func removeAll() async throws
}

/// An actor serializes access, so two saves can never interleave and corrupt the file.
actor JSONFileBackend: StorageBackend {
    private let fileURL: URL
    private var cache: [UUID: ThankYouNote]?

    init(fileURL: URL) {
        self.fileURL = fileURL
    }

    func loadAll() throws -> [ThankYouNote] {
        Array(try notes().values)
    }

    func upsert(_ note: ThankYouNote) throws {
        var current = try notes()
        current[note.id] = note
        try write(current)
    }

    func removeAll() throws {
        try write([:])
    }

    private func notes() throws -> [UUID: ThankYouNote] {
        if let cache { return cache }
        guard FileManager.default.fileExists(atPath: fileURL.path()) else {
            cache = [:]
            return [:]
        }
        let data = try Data(contentsOf: fileURL)
        let decoded = try JSONDecoder.pumpkin.decode([ThankYouNote].self, from: data)
        let byID = Dictionary(uniqueKeysWithValues: decoded.map { ($0.id, $0) })
        cache = byID
        return byID
    }

    private func write(_ notes: [UUID: ThankYouNote]) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let data = try JSONEncoder.pumpkin.encode(Array(notes.values))
        try data.write(to: fileURL, options: .atomic)
        cache = notes
    }
}

actor InMemoryBackend: StorageBackend {
    private var notes: [UUID: ThankYouNote]

    init(seed: [ThankYouNote]) {
        notes = Dictionary(uniqueKeysWithValues: seed.map { ($0.id, $0) })
    }

    func loadAll() -> [ThankYouNote] { Array(notes.values) }
    func upsert(_ note: ThankYouNote) { notes[note.id] = note }
    func removeAll() { notes.removeAll() }
}

extension JSONEncoder {
    static var pumpkin: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

extension JSONDecoder {
    static var pumpkin: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
