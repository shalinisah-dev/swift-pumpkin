import PumpkinDomain
import SwiftUI

// MARK: - Builder: assemble a value step by step, validate once at the end.
// Swift's memberwise inits and default arguments cover most cases. A builder
// earns its place when construction is multi-step or comes from user input.

struct ThankYouNoteBuilder {
  private var recipient = ""
  private var message = ""
  private var pumpkin: Pumpkin = .jackOLantern

  func to(_ name: String) -> Self {
    var copy = self
    copy.recipient = name
    return copy
  }
  func saying(_ text: String) -> Self {
    var copy = self
    copy.message = text
    return copy
  }
  func with(_ pumpkin: Pumpkin) -> Self {
    var copy = self
    copy.pumpkin = pumpkin
    return copy
  }

  /// Returns nil instead of an invalid note. Validation lives in one place.
  func build() -> ThankYouNote? {
    let name = recipient.trimmingCharacters(in: .whitespaces)
    guard NoteRules.canSave(recipient: name, message: message) else { return nil }
    return ThankYouNote(recipient: name, message: message, pumpkin: pumpkin)
  }
}

struct BuilderDemo: View {
  @State private var built = ""

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Button("Build with ThankYouNoteBuilder") {
        let good = ThankYouNoteBuilder().to("  Neighbor ").saying("Thanks for the rake").with(
          .casperWhite
        ).build()
        let bad = ThankYouNoteBuilder().to("Neighbor").saying("ok").build()
        built =
          "valid → \(good.map { "\($0.pumpkin.emoji) to \($0.recipient)" } ?? "nil")\n\"ok\" message → \(bad == nil ? "nil (rejected)" : "built")"
      }
      .accessibilityIdentifier("runBuilder")
      if !built.isEmpty { Text(built).font(.caption.monospaced()) }
      Spacer()
    }
    .padding()
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}
