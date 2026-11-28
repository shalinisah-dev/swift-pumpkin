import SwiftUI
import PumpkinDomain

// Repository (Fowler, PoEAA): one collection-like API for domain objects.
// Callers ask for notes; they never learn whether the answer came from the
// memory cache, the disk store, or what got sent to the server.
//
// Read path:  cache hit → return │ miss → disk → fill cache → return
// Write path: disk first (source of truth) → update cache → sync to remote

actor ThanksRepository {
    enum Source: String, Sendable { case cache = "memory cache", disk = "disk store" }

    private let local: any NoteStoring
    private let remote: any ThanksSending
    private var cache: [ThankYouNote]?

    init(local: any NoteStoring, remote: any ThanksSending) {
        self.local = local
        self.remote = remote
    }

    func notes() async throws -> (notes: [ThankYouNote], source: Source) {
        if let cache { return (cache, .cache) }
        let fresh = try await local.all()
        cache = fresh
        return (fresh, .disk)
    }

    /// Offline-first: the local write is what makes the note "saved".
    /// The remote sync can fail without losing the user's thanks.
    func save(_ note: ThankYouNote) async throws -> String {
        try await local.save(note)
        cache = (cache ?? []) + [note]
        do {
            let receipt = try await remote.send(note)
            return "Saved to disk, cache updated, synced as \(receipt.confirmation)."
        } catch {
            return "Saved to disk, cache updated. Sync failed; retry later."
        }
    }

    func invalidate() { cache = nil }
}

struct RepositoryDemo: View {
    @Environment(AppContainer.self) private var container
    @State private var repo: ThanksRepository?
    @State private var lines: [String] = []

    var body: some View {
        Form {
            Section("The caller only sees notes() and save(_:)") {
                Button("Load notes") { run { repo in
                    let (notes, source) = try await repo.notes()
                    return "Loaded \(notes.count) notes from the \(source.rawValue)."
                } }
                .accessibilityIdentifier("repoLoad")
                Button("Save a note to Grandma") { run { repo in
                    try await repo.save(ThankYouNote(recipient: "Grandma", message: "Thank you for the pie", pumpkin: .jarrahdale))
                } }
                Button("Invalidate cache") { run { repo in
                    await repo.invalidate()
                    return "Cache cleared. Next load reads the disk."
                } }
            }
            Section("What happened") {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    Text(line).font(.callout).accessibilityIdentifier("repoLine")
                }
            }
        }
        .task {
            if repo == nil { repo = ThanksRepository(local: container.notes, remote: container.sender) }
        }
    }

    private func run(_ work: @escaping @Sendable (ThanksRepository) async throws -> String) {
        guard let repo else { return }
        Task {
            let line = (try? await work(repo)) ?? "Something failed."
            lines.insert(line, at: 0)
            container.didSave()
        }
    }
}
