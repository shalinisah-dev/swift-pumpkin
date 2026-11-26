import SwiftUI
import UIKit
import PumpkinDomain

/// A three-step thank-you wizard: Who & what → Pick a pumpkin → Review & save.
///
/// The step screens never push each other. Each one exposes a callback
/// (`onNext`, `onPick`, `onSave`) and the coordinator decides what comes next.
/// To reorder the flow, you change `start()` / the callbacks here, not the screens.
@MainActor
final class ThanksFlowCoordinator {
    let navigationController = UINavigationController()
    private let notes: any NoteStoring
    private let onFinish: () -> Void
    private var draft = ThankYouNote(recipient: "", message: "", pumpkin: .jackOLantern)

    init(notes: any NoteStoring, onFinish: @escaping () -> Void) {
        self.notes = notes
        self.onFinish = onFinish
    }

    func start() {
        let step = WriteStepViewController()
        step.onNext = { [weak self] recipient, message in
            self?.draft.recipient = recipient
            self?.draft.message = message
            self?.showPumpkinStep()
        }
        navigationController.setViewControllers([step], animated: false)
    }

    private func showPumpkinStep() {
        let step = PumpkinStepViewController()
        step.onPick = { [weak self] pumpkin in
            self?.draft.pumpkin = pumpkin
            self?.showReviewStep()
        }
        navigationController.pushViewController(step, animated: true)
    }

    private func showReviewStep() {
        let step = ReviewStepViewController(note: draft)
        step.onSave = { [weak self] in
            guard let self else { return }
            let note = ThankYouNote(recipient: draft.recipient, message: draft.message, pumpkin: draft.pumpkin)
            Task {
                try? await self.notes.save(note)
                self.onFinish()
            }
        }
        navigationController.pushViewController(step, animated: true)
    }
}

// MARK: - Step screens (they know nothing about each other)

final class WriteStepViewController: UIViewController {
    var onNext: ((String, String) -> Void)?
    private let form = NoteFormView()

    override func loadView() { view = form }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "1 · Write"
        form.pumpkinControl.isHidden = true
        form.saveButton.configuration?.title = "Next: pick a pumpkin"
        form.saveButton.isEnabled = false
        let changed = UIAction { [weak self] _ in
            guard let self else { return }
            form.saveButton.isEnabled = NoteRules.canSave(
                recipient: form.recipientField.text ?? "", message: form.messageField.text ?? "")
        }
        form.recipientField.addAction(changed, for: .editingChanged)
        form.messageField.addAction(changed, for: .editingChanged)
        form.saveButton.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            onNext?(form.recipientField.text ?? "", form.messageField.text ?? "")
        }, for: .touchUpInside)
        form.statusLabel.text = "This screen doesn't know what comes next. It just calls onNext."
    }
}

final class PumpkinStepViewController: UITableViewController {
    var onPick: ((Pumpkin) -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "2 · Pumpkin"
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        Pumpkin.allCases.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        let pumpkin = Pumpkin.allCases[indexPath.row]
        var content = cell.defaultContentConfiguration()
        content.text = "\(pumpkin.emoji)  \(pumpkin.displayName)"
        content.secondaryText = pumpkin.blurb
        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        onPick?(Pumpkin.allCases[indexPath.row])
    }
}

final class ReviewStepViewController: UIViewController {
    var onSave: (() -> Void)?
    private let note: ThankYouNote

    init(note: ThankYouNote) {
        self.note = note
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "3 · Review"
        view.backgroundColor = .systemBackground
        let label = UILabel()
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .title3)
        label.text = "\(note.pumpkin.emoji)\n\nDear \(note.recipient),\n\(note.message)"
        let save = UIButton(configuration: .filled(), primaryAction: UIAction(title: "Save thanks") { [weak self] _ in
            self?.onSave?()
        })
        save.configuration?.baseBackgroundColor = .systemOrange
        save.accessibilityIdentifier = "reviewSaveButton"
        let stack = UIStackView(arrangedSubviews: [label, save])
        stack.axis = .vertical
        stack.spacing = 24
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
        ])
    }
}

// MARK: - SwiftUI host

struct CoordinatorDemoView: View {
    @Environment(AppContainer.self) private var container
    @State private var showingFlow = false
    @State private var finishedCount = 0

    var body: some View {
        VStack(spacing: 16) {
            Text("Start a 3-step flow. The coordinator owns navigation; the screens only report events.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("Start thank-you flow 🎃") { showingFlow = true }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("startFlow")
            if finishedCount > 0 {
                Text("Flows completed: \(finishedCount)").font(.headline)
            }
            Spacer()
        }
        .padding()
        .sheet(isPresented: $showingFlow) {
            CoordinatorHost(notes: container.notes) {
                container.didSave()
                finishedCount += 1
                showingFlow = false
            }
        }
    }
}

private struct CoordinatorHost: UIViewControllerRepresentable {
    let notes: any NoteStoring
    let onFinish: () -> Void

    func makeCoordinator() -> ThanksFlowCoordinator {
        let coordinator = ThanksFlowCoordinator(notes: notes, onFinish: onFinish)
        coordinator.start()
        return coordinator
    }

    func makeUIViewController(context: Context) -> UINavigationController {
        context.coordinator.navigationController
    }

    func updateUIViewController(_ uiViewController: UINavigationController, context: Context) {}
}
