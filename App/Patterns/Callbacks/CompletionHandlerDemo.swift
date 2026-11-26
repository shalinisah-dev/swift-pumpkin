import SwiftUI
import PumpkinDomain

/// A callback-era API. The contract is "call `completion` exactly once,"
/// and nothing but your discipline enforces it.
final class LegacyThanksSender: Sendable {
    func send(
        _ note: ThankYouNote,
        buggy: Bool,
        completion: @escaping @Sendable (Result<ThankYouNote, Error>) -> Void
    ) {
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.3) {
            if NoteRules.canSave(recipient: note.recipient, message: note.message) {
                completion(.success(note))
                if !buggy { return }     // ← the BUGGY version "forgets" this return
            }
            // Falls through. In the buggy version this fires a SECOND time.
            completion(NoteRules.canSave(recipient: note.recipient, message: note.message)
                       ? .success(note)
                       : .failure(LegacyError.invalid))
        }
    }

    enum LegacyError: LocalizedError {
        case invalid
        var errorDescription: String? { "A thank-you needs a name and a few words." }
    }
}

struct CompletionHandlerDemo: View {
    @State private var buggy = true
    @State private var rows: [ThankYouNote] = []
    @State private var callbackCount = 0
    private let sender = LegacyThanksSender()

    var body: some View {
        Form {
            Section {
                Toggle("Buggy version (forgot a `return`)", isOn: $buggy)
                    .accessibilityIdentifier("buggyToggle")
                Button("Send \"Thank you, Mom 🎃\"") {
                    let note = ThankYouNote(recipient: "Mom", message: "Thank you for everything", pumpkin: .jackOLantern)
                    sender.send(note, buggy: buggy) { result in
                        Task { @MainActor in
                            callbackCount += 1
                            if case .success(let note) = result { rows.append(note) }
                        }
                    }
                }
                .accessibilityIdentifier("sendLegacy")
                Button("Clear", role: .destructive) { rows = []; callbackCount = 0 }
            } footer: {
                Text("Turn the bug on and send once. You get two rows and no crash. That's the silent failure mode of completion handlers.")
            }
            Section("Callbacks fired: \(callbackCount)  ·  rows: \(rows.count)") {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, note in
                    NoteRow(note: note)
                }
            }
        }
    }
}
