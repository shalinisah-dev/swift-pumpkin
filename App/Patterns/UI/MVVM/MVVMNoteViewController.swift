import PumpkinDomain
import UIKit

/// MVVM in UIKit: the view controller only forwards input and renders output.
/// Compare its size with MVCNoteViewController: same feature, no rules in here.
final class MVVMNoteViewController: UIViewController {
  private let viewModel: NoteViewModel
  private let form = NoteFormView()

  init(viewModel: NoteViewModel) {
    self.viewModel = viewModel
    super.init(nibName: nil, bundle: nil)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

  override func loadView() { view = form }

  override func viewDidLoad() {
    super.viewDidLoad()
    // Bind: view model → view. render() re-runs whenever a property it reads changes.

    // Bind: view → view model
    form.recipientField.addAction(
      UIAction { [weak self] _ in
        self?.viewModel.recipient = self?.form.recipientField.text ?? ""
      }, for: .editingChanged)
    form.messageField.addAction(
      UIAction { [weak self] _ in
        self?.viewModel.message = self?.form.messageField.text ?? ""
      }, for: .editingChanged)
    form.pumpkinControl.addAction(
      UIAction { [weak self] _ in
        guard let self else { return }
        viewModel.pumpkin = form.selectedPumpkin
      }, for: .valueChanged)
    form.saveButton.addAction(
      UIAction { [weak self] _ in
        Task { await self?.viewModel.save() }
      }, for: .touchUpInside)

    render()
  }

  /// Observation (iOS 17+): reads inside the closure are tracked, and onChange fires once
  /// when any of them changes, so render() re-registers itself each time.
  private func render() {
    withObservationTracking {
      form.saveButton.isEnabled = viewModel.canSave
      form.statusLabel.text = viewModel.statusText
      if form.recipientField.text != viewModel.recipient {
        form.recipientField.text = viewModel.recipient
      }
      if form.messageField.text != viewModel.message { form.messageField.text = viewModel.message }
    } onChange: { [weak self] in
      Task { @MainActor in self?.render() }
    }
  }
}
