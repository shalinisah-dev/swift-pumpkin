import Testing

@testable import SwiftPumpkin

@Suite("Code outline")
struct SwiftOutlineTests {
  let source = """
    import UIKit

    /// Holds the draft.
    @MainActor
    @Observable
    final class NoteViewModel {
      var recipient = ""
      private let notes: any NoteStoring

      init(
        notes: any NoteStoring
      ) {
        self.notes = notes
      }

      var canSave: Bool { !recipient.isEmpty }

      func save() async {
        do {
          try await notes.save(draft)
        } catch {
          show(error)
        }
      }
    }

    protocol NoteStoring {
      func save(_ note: Note) async throws
    }
    """

  @Test("Bodies collapse; properties, signatures and attributes stay")
  func collapses() throws {
    let outline = try #require(SwiftOutline.outline(of: "NoteViewModel", in: source))
    #expect(outline.contains("@MainActor"))
    #expect(outline.contains("var recipient = \"\""))
    #expect(outline.contains("func save() async { … }"))
    #expect(outline.contains("notes: any NoteStoring\n  ) { … }"))
    #expect(outline.contains("var canSave: Bool { !recipient.isEmpty }"))
    #expect(!outline.contains("try await"))
    #expect(outline.hasSuffix("}"))
  }

  @Test("Protocol requirements without bodies are kept")
  func protocolRequirements() throws {
    let outline = try #require(SwiftOutline.outline(of: "NoteStoring", in: source))
    #expect(outline.contains("func save(_ note: Note) async throws"))
  }

  @Test("Labels map to type names")
  func typeNames() {
    #expect(SourceIndex.typeName(from: "ThanksVault.onDisk()") == "ThanksVault")
    #expect(SourceIndex.typeName(from: "any NoteStoring") == "NoteStoring")
    #expect(SourceIndex.typeName(from: "memory cache") == nil)
  }
}
