import UIKit
import PumpkinDomain

/// MVC as UIKit actually practices it: the controller does EVERYTHING.
///
/// Look at the responsibilities piling up in one class: reading controls,
/// validation, formatting, saving and status text. It works, and it's fine for
/// a screen this small. Scale it to a real feature and it becomes the
/// "Massive View Controller". Compare with MVVM next door.
final class MVCNoteViewController: UIViewController {
    private let notes: any NoteStoring      // Model (injected; we're not barbarians)
    private let onSaved: () -> Void
    private let form = NoteFormView()       // View

    init(notes: any NoteStoring, onSaved: @escaping () -> Void) {
        self.notes = notes
        self.onSaved = onSaved
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func loadView() { view = form }

    override func viewDidLoad() {
        super.viewDidLoad()
        form.saveButton.addTarget(self, action: #selector(saveTapped), for: .touchUpInside)
        [form.recipientField, form.messageField].forEach {
            $0.addTarget(self, action: #selector(inputChanged), for: .editingChanged)
        }
        form.pumpkinControl.addTarget(self, action: #selector(inputChanged), for: .valueChanged)
        inputChanged()
    }

    // Validation + formatting live in the controller. This is the smell.
    @objc private func inputChanged() {
        let recipient = form.recipientField.text ?? ""
        let message = form.messageField.text ?? ""
        form.saveButton.isEnabled = NoteRules.canSave(recipient: recipient, message: message)
        let pumpkin = form.selectedPumpkin
        form.statusLabel.text = "\(pumpkin.emoji) \(pumpkin.displayName): \(pumpkin.blurb)"
    }

    // Persistence orchestration also lives in the controller.
    @objc private func saveTapped() {
        let note = ThankYouNote(
            recipient: form.recipientField.text ?? "",
            message: form.messageField.text ?? "",
            pumpkin: form.selectedPumpkin
        )
        form.saveButton.isEnabled = false
        Task {
            do {
                try await notes.save(note)
                onSaved()
                form.statusLabel.text = "Saved \(note.pumpkin.emoji) thanks to \(note.recipient)."
                form.recipientField.text = ""
                form.messageField.text = ""
            } catch {
                form.statusLabel.text = "Couldn't save: \(error.localizedDescription)"
            }
        }
    }
}
