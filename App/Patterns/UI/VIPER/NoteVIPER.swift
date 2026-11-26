import UIKit
import PumpkinDomain

// VIPER for ONE screen. Kept in one file so you can read it top to bottom.
// In a real codebase each role is its own file (that's the boilerplate cost).
//
//   View ⇄ Presenter → Interactor → (Entity: ThankYouNote, via NoteStoring)
//              ↓
//           Router
//
// Every arrow goes through a protocol, so each piece is testable on its own.

// MARK: Contracts

@MainActor protocol NoteViewInput: AnyObject {
    func show(canSave: Bool, status: String)
    func clearForm()
}

@MainActor protocol NoteViewOutput: AnyObject {
    func viewDidLoad()
    func inputChanged(recipient: String, message: String, pumpkin: Pumpkin)
    func saveTapped()
}

protocol NoteInteractorInput: Sendable {
    func save(_ note: ThankYouNote) async throws
}

@MainActor protocol NoteRouterInput: AnyObject {
    func showSavedConfirmation(for note: ThankYouNote)
}

// MARK: View: displays, forwards events, decides nothing

final class NoteVIPERViewController: UIViewController, NoteViewInput {
    var output: NoteViewOutput!   // strong: the view owns its presenter
    private let form = NoteFormView()

    override func loadView() { view = form }

    override func viewDidLoad() {
        super.viewDidLoad()
        let changed = UIAction { [weak self] _ in self?.forwardInput() }
        form.recipientField.addAction(changed, for: .editingChanged)
        form.messageField.addAction(changed, for: .editingChanged)
        form.pumpkinControl.addAction(changed, for: .valueChanged)
        form.saveButton.addAction(UIAction { [weak self] _ in self?.output.saveTapped() }, for: .touchUpInside)
        output.viewDidLoad()
    }

    private func forwardInput() {
        output.inputChanged(
            recipient: form.recipientField.text ?? "",
            message: form.messageField.text ?? "",
            pumpkin: form.selectedPumpkin
        )
    }

    func show(canSave: Bool, status: String) {
        form.saveButton.isEnabled = canSave
        form.statusLabel.text = status
    }

    func clearForm() {
        form.recipientField.text = ""
        form.messageField.text = ""
    }
}

// MARK: Presenter: formats for display, owns screen state

@MainActor
final class NotePresenter: NoteViewOutput {
    weak var view: NoteViewInput?
    private let interactor: NoteInteractorInput
    private let router: NoteRouterInput
    private var draft = ThankYouNote(recipient: "", message: "", pumpkin: .jackOLantern)

    init(interactor: NoteInteractorInput, router: NoteRouterInput) {
        self.interactor = interactor
        self.router = router
    }

    func viewDidLoad() { refresh() }

    func inputChanged(recipient: String, message: String, pumpkin: Pumpkin) {
        draft.recipient = recipient
        draft.message = message
        draft.pumpkin = pumpkin
        refresh()
    }

    func saveTapped() {
        let note = ThankYouNote(recipient: draft.recipient, message: draft.message, pumpkin: draft.pumpkin)
        Task {
            do {
                try await interactor.save(note)
                view?.clearForm()
                draft.recipient = ""
                draft.message = ""
                refresh()
                router.showSavedConfirmation(for: note)
            } catch {
                view?.show(canSave: true, status: "Couldn't save: \(error.localizedDescription)")
            }
        }
    }

    private func refresh() {
        let canSave = NoteRules.canSave(recipient: draft.recipient, message: draft.message)
        view?.show(canSave: canSave, status: "\(draft.pumpkin.emoji) \(draft.pumpkin.displayName): \(draft.pumpkin.blurb)")
    }
}

// MARK: Interactor: business logic, no UI

struct NoteInteractor: NoteInteractorInput {
    let notes: any NoteStoring
    let onSaved: @MainActor @Sendable () -> Void

    func save(_ note: ThankYouNote) async throws {
        guard NoteRules.canSave(recipient: note.recipient, message: note.message) else { return }
        try await notes.save(note)
        await onSaved()
    }
}

// MARK: Router: navigation only

@MainActor
final class NoteRouter: NoteRouterInput {
    weak var viewController: UIViewController?

    func showSavedConfirmation(for note: ThankYouNote) {
        let alert = UIAlertController(
            title: "Thanks saved \(note.pumpkin.emoji)",
            message: "The Router showed this alert. The Presenter only asked for it.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        viewController?.present(alert, animated: true)
    }
}

// MARK: Module builder: wires the five pieces together

enum NoteModule {
    @MainActor
    static func build(notes: any NoteStoring, onSaved: @escaping @MainActor @Sendable () -> Void) -> UIViewController {
        let view = NoteVIPERViewController()
        let router = NoteRouter()
        let presenter = NotePresenter(interactor: NoteInteractor(notes: notes, onSaved: onSaved), router: router)
        view.output = presenter
        presenter.view = view
        router.viewController = view
        // Ownership: view → presenter (strong) → router (strong).
        // Back-references (presenter.view, router.viewController) are weak. No cycles.
        return view
    }
}
