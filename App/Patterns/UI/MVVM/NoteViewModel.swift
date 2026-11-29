import Foundation
import PumpkinDomain

// Notice: no `import UIKit`. That's the point. You can unit-test every rule
// here without a simulator.

@MainActor
final class NoteViewModel {
  // Inputs
  var recipient = "" { didSet { notify() } }
  var message = "" { didSet { notify() } }
  var pumpkin: Pumpkin = .jackOLantern { didSet { notify() } }

  // Outputs (display-ready)
  var canSave: Bool { NoteRules.canSave(recipient: recipient, message: message) && !isSaving }
  private(set) var statusText = ""
  private(set) var isSaving = false

  /// The "binding". In UIKit you hand-roll it (a closure here, or Combine).
  /// In SwiftUI, @Observable does this for you.
  var onChange: (() -> Void)?

  private let notes: any NoteStoring
  /// Navigation after a save belongs to the router, not the view controller (MVVM-R).
  private let router: (any NoteRouting)?
  private let onSaved: () -> Void

  init(
    notes: any NoteStoring, router: (any NoteRouting)? = nil, onSaved: @escaping () -> Void = {}
  ) {
    self.notes = notes
    self.router = router
    self.onSaved = onSaved
    statusText = pumpkinLine
  }

  var pumpkinLine: String { "\(pumpkin.emoji) \(pumpkin.displayName): \(pumpkin.blurb)" }

  func save() async {
    guard canSave else { return }
    isSaving = true
    notify()
    let note = ThankYouNote(recipient: recipient, message: message, pumpkin: pumpkin)
    do {
      try await notes.save(note)
      onSaved()
      statusText = "Saved \(note.pumpkin.emoji) thanks to \(note.recipient)."
      router?.showSaved(note)
      recipient = ""
      message = ""
    } catch {
      statusText = "Couldn't save: \(error.localizedDescription)"
    }
    isSaving = false
    notify()
  }

  private func notify() {
    if !isSaving, statusText.hasPrefix("Saved") == false { statusText = pumpkinLine }
    onChange?()
  }
}
