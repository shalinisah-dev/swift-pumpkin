import SwiftUI
import UIKit
import PumpkinDomain

/// The 30-second interview answer shown at the top of every pattern screen.
struct AnswerCard: View {
    let info: PatternInfo
    let deeper: (point: String, source: String)
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Text("🎤 \"\(info.interviewLine)\"")
                    .font(.subheadline.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button(expanded ? "Less" : "More") {
                    withAnimation(.snappy) { expanded.toggle() }
                }
                .font(.caption.bold())
                .accessibilityIdentifier("answerCard.toggle")
            }
            if expanded {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        AnswerRow(label: "What", text: info.whatItIs)
                        AnswerRow(label: "When", text: info.whenToUse)
                        AnswerRow(label: "Trade-off", text: info.tradeoff)
                        AnswerRow(label: "Go deeper (follow-up question)", text: deeper.point + "\n— " + deeper.source)
                        AnswerRow(label: "Code", text: info.files.joined(separator: "\n"), monospaced: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 360)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.10))
    }
}

private struct AnswerRow: View {
    let label: String
    let text: String
    var monospaced = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased()).font(.caption2.bold()).foregroundStyle(.orange)
            Text(text)
                .font(monospaced ? .caption.monospaced() : .callout)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Hosts a UIKit view controller inside the SwiftUI catalog.
struct UIKitScreen<VC: UIViewController>: UIViewControllerRepresentable {
    let make: @MainActor () -> VC
    init(_ make: @escaping @MainActor () -> VC) { self.make = make }

    func makeUIViewController(context: Context) -> VC { make() }
    func updateUIViewController(_ uiViewController: VC, context: Context) {}
}

struct PumpkinPicker: View {
    @Binding var selection: Pumpkin

    var body: some View {
        Picker("Pumpkin", selection: $selection) {
            ForEach(Pumpkin.allCases) { pumpkin in
                Text(pumpkin.emoji).tag(pumpkin)
            }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("pumpkinPicker")
    }
}

struct NoteRow: View {
    let note: ThankYouNote

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(note.pumpkin.emoji).font(.title)
            VStack(alignment: .leading, spacing: 2) {
                Text("To \(note.recipient)").font(.headline)
                Text(note.message).font(.callout)
                Text(note.pumpkin.displayName).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

struct SavedNotesView: View {
    @Environment(AppContainer.self) private var container
    @State private var notes: [ThankYouNote] = []

    var body: some View {
        List {
            if notes.isEmpty {
                ContentUnavailableView("No thanks yet", systemImage: "leaf", description: Text("Save a note from any pattern screen."))
            }
            ForEach(notes) { NoteRow(note: $0) }
        }
        .navigationTitle("Saved thanks")
        .toolbar {
            Button("Clear", role: .destructive) {
                Task {
                    try? await container.notes.deleteAll()
                    container.didSave()
                }
            }
            .disabled(notes.isEmpty)
        }
        .task(id: container.revision) {
            notes = (try? await container.notes.all()) ?? []
        }
    }
}

// MARK: - A plain UIKit form, reused by the UIKit patterns.
// It is a dumb View: it exposes controls and knows nothing about saving.

final class NoteFormView: UIView {
    let recipientField = UITextField()
    let messageField = UITextField()
    let pumpkinControl = UISegmentedControl(items: Pumpkin.allCases.map(\.emoji))
    let saveButton = UIButton(configuration: .filled())
    let statusLabel = UILabel()

    var selectedPumpkin: Pumpkin { Pumpkin.allCases[max(0, pumpkinControl.selectedSegmentIndex)] }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .systemBackground

        recipientField.placeholder = "Who are you thanking?"
        recipientField.borderStyle = .roundedRect
        recipientField.accessibilityIdentifier = "recipientField"
        messageField.placeholder = "Thank you for…"
        messageField.borderStyle = .roundedRect
        messageField.accessibilityIdentifier = "messageField"
        pumpkinControl.selectedSegmentIndex = 0
        saveButton.configuration?.title = "Save thanks"
        saveButton.configuration?.baseBackgroundColor = .systemOrange
        saveButton.accessibilityIdentifier = "saveButton"
        statusLabel.numberOfLines = 0
        statusLabel.font = .preferredFont(forTextStyle: .footnote)
        statusLabel.textColor = .secondaryLabel
        statusLabel.accessibilityIdentifier = "statusLabel"

        let stack = UIStackView(arrangedSubviews: [recipientField, messageField, pumpkinControl, saveButton, statusLabel])
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
}
