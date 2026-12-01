import PumpkinDomain
import Testing

@testable import SwiftPumpkin

@Suite("UI patterns", .tags(.uiPattern))
@MainActor
struct UIPatternTests {
  // MARK: MVVM

  @Test(
    "MVVM: canSave follows NoteRules",
    arguments: [
      ("Mom", "Thanks!", true),
      ("", "Thanks!", false),
      ("Mom", "ok", false),
      ("  ", "Thank you", false),
    ])
  func mvvmCanSave(recipient: String, message: String, expected: Bool) {
    let viewModel = NoteViewModel(notes: freshStore())
    viewModel.recipient = recipient
    viewModel.message = message
    #expect(viewModel.canSave == expected)
  }

  @Test("MVVM: saving stores the note and clears the inputs")
  func mvvmSave() async throws {
    let store = freshStore()
    let viewModel = NoteViewModel(notes: store)
    viewModel.recipient = "Mom"
    viewModel.message = "Thank you for dinner"
    await viewModel.save()
    let saved = try await store.all()
    #expect(saved.map(\.recipient) == ["Mom"])
    #expect(viewModel.recipient.isEmpty)
    #expect(viewModel.statusText.hasPrefix("Saved"))
  }

}
