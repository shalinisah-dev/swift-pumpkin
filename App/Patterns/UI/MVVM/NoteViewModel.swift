import Foundation
import Observation
import PumpkinDomain

// Notice: no `import UIKit`. That's the point. You can unit-test every rule
// here without a simulator.

@MainActor
@Observable
final class NoteViewModel {
  // Inputs. Editing clears an old "Saved" message.
  var recipient = "" { didSet { savedMessage = nil } }
  var message = "" { didSet { savedMessage = nil } }
  var pumpkin: Pumpkin = .jackOLantern { didSet { savedMessage = nil } }

  // Outputs (display-ready). The view observes these; no binding code needed.
  private(set) var isSaving = false
  private var savedMessage: String?

  var canSave: Bool { !isSaving && NoteRules.canSave(recipient: recipient, message: message) }
  var statusText: String { savedMessage ?? pumpkinLine }
  var pumpkinLine: String { "\(pumpkin.emoji) \(pumpkin.displayName): \(pumpkin.blurb)" }

  @ObservationIgnored private let notes: any NoteStoring
  /// Navigation after a save belongs to the router, not the view controller (MVVM-R).
  @ObservationIgnored private let router: (any NoteRouting)?
  @ObservationIgnored private let onSaved: () -> Void

  init(
    notes: any NoteStoring, router: (any NoteRouting)? = nil, onSaved: @escaping () -> Void = {}
  ) {
    self.notes = notes
    self.router = router
    self.onSaved = onSaved
  }

  func save() async {
    guard canSave else { return }  // also stops a double tap saving twice
    isSaving = true
    defer { isSaving = false }
    let note = ThankYouNote(recipient: recipient, message: message, pumpkin: pumpkin)
    do {
      try await notes.save(note)
      onSaved()
      recipient = ""
      message = ""
      savedMessage = "Saved \(note.pumpkin.emoji) thanks to \(note.recipient)."
      router?.showSaved(note)
    } catch {
      savedMessage = "Couldn't save: \(error.localizedDescription)"
    }
  }
}
