import PumpkinDomain
import PumpkinRPC
import Testing

@testable import SwiftPumpkin

@Suite("System patterns", .tags(.systemPattern))
struct SystemPatternTests {
  // MARK: Repository

  @Test("Repository: first read hits disk, second hits the cache")
  func repositoryCaches() async throws {
    let repository = ThanksRepository(
      local: freshStore(), remote: PumpkinPatchClient.local(latency: .zero))
    #expect(try await repository.notes().source == .disk)
    #expect(try await repository.notes().source == .cache)
    await repository.invalidate()
    #expect(try await repository.notes().source == .disk)
  }

  @Test("Repository: save writes locally, updates the cache, and syncs")
  func repositorySave() async throws {
    let store = freshStore()
    let repository = ThanksRepository(
      local: store, remote: PumpkinPatchClient.local(latency: .zero))
    let message = try await repository.save(validNote)
    #expect(message.contains("PATCH-0001"))
    #expect(try await store.all().count == 1)
    let (notes, source) = try await repository.notes()
    #expect(source == .cache)
    #expect(notes.map(\.id) == [validNote.id])
  }

  // MARK: Builder

  @Test(
    "Builder: trims, validates once, returns nil when invalid",
    arguments: [
      ("  Neighbor ", "Thanks for the rake", "Neighbor"),
      ("Neighbor", "ok", nil),
      ("", "Thanks for the rake", nil),
    ] as [(String, String, String?)])
  func builder(recipient: String, message: String, expectedRecipient: String?) {
    let note = ThankYouNoteBuilder().to(recipient).saying(message).with(.casperWhite).build()
    #expect(note?.recipient == expectedRecipient)
  }

  // MARK: Factory

  @Test(
    "Factory: makes the concrete screen for each kind", arguments: NoteScreenFactory.Kind.allCases)
  @MainActor
  func factory(kind: NoteScreenFactory.Kind) {
    let screen = NoteScreenFactory(notes: freshStore(), onSaved: {}).make(kind)
    switch kind {
    case .mvc: #expect(screen is MVCNoteViewController)
    case .mvvm: #expect(screen is MVVMNoteViewController)
    case .mvp: #expect(screen is MVPNoteViewController)
    }
  }

  // MARK: Services vs singletons

  @Test("Injected service: every test gets a fresh count")
  @MainActor
  func injectedServiceIsIsolated() {
    #expect(InjectedGratitudeTracker(counter: ThanksCounter()).recordThanks() == 1)
    #expect(InjectedGratitudeTracker(counter: ThanksCounter()).recordThanks() == 1)
  }
}
