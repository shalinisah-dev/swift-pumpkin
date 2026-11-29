import PumpkinDomain
import UIKit

/// MVVM-R: the ViewModel decides *that* we navigate; the router decides *how*.
@MainActor
protocol NoteRouting: AnyObject {
  func showSaved(_ note: ThankYouNote)
}

@MainActor
final class MVVMNoteRouter: NoteRouting {
  /// Weak: the view controller owns the ViewModel, which owns the router. No cycle.
  weak var viewController: UIViewController?

  func showSaved(_ note: ThankYouNote) {
    let alert = UIAlertController(
      title: "Saved \(note.pumpkin.emoji)",
      message: "Your thanks to \(note.recipient) is in Saved thanks.",
      preferredStyle: .alert)
    alert.addAction(UIAlertAction(title: "OK", style: .default))
    alert.view.accessibilityIdentifier = "router.savedAlert"
    viewController?.present(alert, animated: true)
  }
}

/// Assembly: the one place the MVVM-R pieces meet.
enum MVVMModule {
  @MainActor
  static func build(notes: any NoteStoring, onSaved: @escaping () -> Void) -> UIViewController {
    let router = MVVMNoteRouter()
    let viewModel = NoteViewModel(notes: notes, router: router, onSaved: onSaved)
    let controller = MVVMNoteViewController(viewModel: viewModel)
    router.viewController = controller
    return controller
  }
}
