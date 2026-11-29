import PumpkinDomain
import PumpkinStorage
import Testing

extension Tag {
  @Tag static var uiPattern: Self
  @Tag static var systemPattern: Self
  @Tag static var callbacks: Self
  @Tag static var content: Self
}

/// A note that passes `NoteRules`.
let validNote = ThankYouNote(
  recipient: "Mom", message: "Thank you for dinner", pumpkin: .cinderella)

/// A fresh, isolated store per test, so tests stay parallel-safe.
func freshStore() -> ThanksVault { .inMemory() }
