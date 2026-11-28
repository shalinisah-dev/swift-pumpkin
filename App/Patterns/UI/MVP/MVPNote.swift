import UIKit
import PumpkinDomain

// MVP with a Passive View (Martin Fowler, 2006).
// The view is as dumb as possible: it forwards events and obeys commands.
// The presenter holds ALL the logic and talks to the view only through a protocol,
// so you test it with a fake view. No UIKit, no simulator.
//
// MVP vs MVVM: the MVP presenter *pushes* commands into the view (view.setSaveEnabled).
// The MVVM view model *exposes state* and the view pulls/binds to it.

@MainActor protocol MVPNoteView: AnyObject {
    func setSaveEnabled(_ enabled: Bool)
    func show(status: String)
    func clearInputs()
}

@MainActor
final class MVPNotePresenter {
    weak var view: MVPNoteView?          // weak: the view owns the presenter, not the other way round
    private let notes: any NoteStoring
    private let onSaved: () -> Void
    private var recipient = ""
    private var message = ""
    private var pumpkin: Pumpkin = .jackOLantern

    init(notes: any NoteStoring, onSaved: @escaping () -> Void = {}) {
        self.notes = notes
        self.onSaved = onSaved
    }

    func viewDidLoad() { refresh() }

    func userEdited(recipient: String, message: String, pumpkin: Pumpkin) {
        self.recipient = recipient
        self.message = message
        self.pumpkin = pumpkin
        refresh()
    }

    func saveTapped() async {
        guard NoteRules.canSave(recipient: recipient, message: message) else { return }
        view?.setSaveEnabled(false)
        let note = ThankYouNote(recipient: recipient, message: message, pumpkin: pumpkin)
        do {
            try await notes.save(note)
            onSaved()
            view?.clearInputs()
            recipient = ""; message = ""
            view?.show(status: "Saved \(note.pumpkin.emoji) thanks to \(note.recipient).")
        } catch {
            view?.show(status: "Couldn't save: \(error.localizedDescription)")
        }
        view?.setSaveEnabled(NoteRules.canSave(recipient: recipient, message: message))
    }

    private func refresh() {
        view?.setSaveEnabled(NoteRules.canSave(recipient: recipient, message: message))
        view?.show(status: "\(pumpkin.emoji) \(pumpkin.displayName): \(pumpkin.blurb)")
    }
}

/// The passive view. Read it: there isn't a single `if` about notes in here.
final class MVPNoteViewController: UIViewController, MVPNoteView {
    private let presenter: MVPNotePresenter
    private let form = NoteFormView()

    init(presenter: MVPNotePresenter) {
        self.presenter = presenter
        super.init(nibName: nil, bundle: nil)
        presenter.view = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func loadView() { view = form }

    override func viewDidLoad() {
        super.viewDidLoad()
        let edited = UIAction { [weak self] _ in self?.forwardEdits() }
        form.recipientField.addAction(edited, for: .editingChanged)
        form.messageField.addAction(edited, for: .editingChanged)
        form.pumpkinControl.addAction(edited, for: .valueChanged)
        form.saveButton.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            Task { await self.presenter.saveTapped() }
        }, for: .touchUpInside)
        presenter.viewDidLoad()
    }

    private func forwardEdits() {
        presenter.userEdited(recipient: form.recipientField.text ?? "",
                             message: form.messageField.text ?? "",
                             pumpkin: form.selectedPumpkin)
    }

    // MARK: MVPNoteView (commands from the presenter)
    func setSaveEnabled(_ enabled: Bool) { form.saveButton.isEnabled = enabled }
    func show(status: String) { form.statusLabel.text = status }
    func clearInputs() { form.recipientField.text = ""; form.messageField.text = "" }
}
