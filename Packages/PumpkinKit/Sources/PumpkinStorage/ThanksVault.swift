import Foundation
import PumpkinDomain

/// The storage FACADE: the only public type in this module.
///
/// Callers get one small API (`save`, `all`, `deleteAll`) and choose a backend
/// with a factory. They never see files, JSON encoders or actors.
public final class ThanksVault: NoteStoring {
  private let backend: any StorageBackend

  /// A short label for demos ("disk" or "memory"). Not needed for real use.
  public let kind: String

  init(backend: any StorageBackend, kind: String) {
    self.backend = backend
    self.kind = kind
  }

  /// Notes persist as JSON in `directory` and survive relaunches.
  public static func onDisk(
    directory: URL = URL.applicationSupportDirectory.appending(
      path: "SwiftPumpkin", directoryHint: .isDirectory),
    fileName: String = "notes.json"
  ) -> ThanksVault {
    ThanksVault(
      backend: JSONFileBackend(fileURL: directory.appending(path: fileName)), kind: "disk")
  }

  /// Notes live only as long as this object. Ideal for tests and previews.
  public static func inMemory(seed: [ThankYouNote] = []) -> ThanksVault {
    ThanksVault(backend: InMemoryBackend(seed: seed), kind: "memory")
  }

  /// Inserts or replaces the note on the backend.
  public func save(_ note: ThankYouNote) async throws {
    try await backend.upsert(note)
  }

  /// All notes, newest first.
  public func all() async throws -> [ThankYouNote] {
    try await backend.loadAll().sorted { $0.createdAt > $1.createdAt }
  }

  /// Removes every note from the backend.
  public func deleteAll() async throws {
    try await backend.removeAll()
  }
}
