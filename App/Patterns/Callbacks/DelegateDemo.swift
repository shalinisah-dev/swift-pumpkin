import UIKit
import PumpkinDomain

// MARK: - The contract

/// `AnyObject` so the delegate can be held `weak`.
@MainActor
protocol PumpkinPickerDelegate: AnyObject {
    func pumpkinPicker(_ picker: PumpkinPickerViewController, didPick pumpkin: Pumpkin)
    func pumpkinPickerDidCancel(_ picker: PumpkinPickerViewController)
}

// MARK: - The delegating object (knows only the protocol, never its owner)

final class PumpkinPickerViewController: UITableViewController {
    /// WEAK: the owner holds the picker strongly. A strong reference back
    /// would be a retain cycle, and neither object would ever be freed.
    weak var delegate: PumpkinPickerDelegate?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Pick a pumpkin"
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in
            guard let self else { return }
            delegate?.pumpkinPickerDidCancel(self)
        })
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
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        delegate?.pumpkinPicker(self, didPick: Pumpkin.allCases[indexPath.row])
    }
}

// MARK: - The delegate (owner)

final class DelegateHostViewController: UIViewController, PumpkinPickerDelegate {
    private let chosenLabel = UILabel()
    private let eventsLabel = UILabel()
    private var events: [String] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        chosenLabel.font = .systemFont(ofSize: 64)
        chosenLabel.text = "❔"
        chosenLabel.textAlignment = .center
        eventsLabel.numberOfLines = 0
        eventsLabel.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        eventsLabel.textColor = .secondaryLabel
        eventsLabel.text = "Delegate callbacks will appear here."

        let open = UIButton(configuration: .filled(), primaryAction: UIAction(title: "Choose pumpkin…") { [weak self] _ in
            self?.openPicker()
        })
        open.configuration?.baseBackgroundColor = .systemOrange
        open.accessibilityIdentifier = "openPicker"

        let stack = UIStackView(arrangedSubviews: [chosenLabel, open, eventsLabel])
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
        ])
    }

    private func openPicker() {
        let picker = PumpkinPickerViewController()
        picker.delegate = self
        present(UINavigationController(rootViewController: picker), animated: true)
    }

    func pumpkinPicker(_ picker: PumpkinPickerViewController, didPick pumpkin: Pumpkin) {
        chosenLabel.text = pumpkin.emoji
        log("pumpkinPicker(_:didPick: .\(pumpkin.rawValue))")
        picker.dismiss(animated: true)
    }

    func pumpkinPickerDidCancel(_ picker: PumpkinPickerViewController) {
        log("pumpkinPickerDidCancel(_:)")
        picker.dismiss(animated: true)
    }

    private func log(_ event: String) {
        events.insert(event, at: 0)
        eventsLabel.text = events.prefix(6).joined(separator: "\n")
    }
}
