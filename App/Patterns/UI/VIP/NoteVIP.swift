import UIKit
import PumpkinDomain

// Clean Swift "VIP" (see the Clean-Swift/CleanStore sample).
// Unlike VIPER's two-way View <-> Presenter, data travels ONE way round a loop:
//
//   View --Request--> Interactor --Response--> Presenter --ViewModel--> View
//
// Each hop has its own plain struct, so every stage is testable with value inputs.

enum SaveNote {
    struct Request { let recipient: String; let message: String; let pumpkin: Pumpkin }
    struct Response { let note: ThankYouNote?; let errorText: String? }
    struct ViewModel { let status: String; let clearInputs: Bool }
}

@MainActor protocol VIPNoteDisplayLogic: AnyObject { func display(_ viewModel: SaveNote.ViewModel) }
@MainActor protocol VIPNoteBusinessLogic { func save(_ request: SaveNote.Request) async }
@MainActor protocol VIPNotePresentationLogic { func present(_ response: SaveNote.Response) }

@MainActor
final class VIPNoteInteractor: VIPNoteBusinessLogic {
    var presenter: VIPNotePresentationLogic?
    private let notes: any NoteStoring
    private let onSaved: () -> Void

    init(notes: any NoteStoring, onSaved: @escaping () -> Void) {
        self.notes = notes
        self.onSaved = onSaved
    }

    func save(_ request: SaveNote.Request) async {
        guard NoteRules.canSave(recipient: request.recipient, message: request.message) else {
            presenter?.present(.init(note: nil, errorText: "Add a name and at least 3 characters."))
            return
        }
        let note = ThankYouNote(recipient: request.recipient, message: request.message, pumpkin: request.pumpkin)
        do {
            try await notes.save(note)
            onSaved()
            presenter?.present(.init(note: note, errorText: nil))
        } catch {
            presenter?.present(.init(note: nil, errorText: error.localizedDescription))
        }
    }
}

@MainActor
final class VIPNotePresenter: VIPNotePresentationLogic {
    weak var view: VIPNoteDisplayLogic?   // weak closes the loop without a retain cycle

    func present(_ response: SaveNote.Response) {
        if let note = response.note {
            view?.display(.init(status: "Saved \(note.pumpkin.emoji) thanks to \(note.recipient).", clearInputs: true))
        } else {
            view?.display(.init(status: "Not saved: \(response.errorText ?? "unknown error")", clearInputs: false))
        }
    }
}

final class VIPNoteViewController: UIViewController, VIPNoteDisplayLogic {
    private var interactor: VIPNoteBusinessLogic?
    private let form = NoteFormView()

    /// Clean Swift does this wiring in a "configurator"; here it's a static factory.
    static func build(notes: any NoteStoring, onSaved: @escaping () -> Void) -> VIPNoteViewController {
        let view = VIPNoteViewController()
        let interactor = VIPNoteInteractor(notes: notes, onSaved: onSaved)
        let presenter = VIPNotePresenter()
        view.interactor = interactor      // View → Interactor (strong)
        interactor.presenter = presenter  // Interactor → Presenter (strong)
        presenter.view = view             // Presenter → View (weak)
        return view
    }

    override func loadView() { view = form }

    override func viewDidLoad() {
        super.viewDidLoad()
        form.statusLabel.text = "Request → Interactor → Response → Presenter → ViewModel → View"
        form.saveButton.addAction(UIAction { [weak self] _ in
            guard let self, let interactor else { return }
            let request = SaveNote.Request(recipient: form.recipientField.text ?? "",
                                           message: form.messageField.text ?? "",
                                           pumpkin: form.selectedPumpkin)
            Task { await interactor.save(request) }
        }, for: .touchUpInside)
    }

    func display(_ viewModel: SaveNote.ViewModel) {
        form.statusLabel.text = viewModel.status
        if viewModel.clearInputs { form.recipientField.text = ""; form.messageField.text = "" }
    }
}
