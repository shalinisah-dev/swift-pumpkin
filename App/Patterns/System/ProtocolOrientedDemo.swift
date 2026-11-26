import SwiftUI
import PumpkinDomain

// MARK: - Behavior as a protocol, defaults in an extension

protocol ThanksFormatter {
    var name: String { get }
    func body(for note: ThankYouNote) -> String
}

extension ThanksFormatter {
    // Default implementation: every conformer gets a signature for free,
    // with no base class and no inheritance chain.
    var signature: String { "with gratitude 🎃" }

    func render(_ note: ThankYouNote) -> String {
        body(for: note) + "\n— " + signature
    }
}

// Value types conform. No subclassing anywhere.

struct CardFormatter: ThanksFormatter {
    let name = "Greeting card"
    func body(for note: ThankYouNote) -> String {
        "\(note.pumpkin.emoji) Dear \(note.recipient),\n\(note.message)"
    }
}

struct TextMessageFormatter: ThanksFormatter {
    let name = "Text message"
    func body(for note: ThankYouNote) -> String {
        "hey \(note.recipient.lowercased())! \(note.message.lowercased()) \(note.pumpkin.emoji)"
    }
    var signature: String { "sent from my pumpkin" }   // overrides the default
}

struct PoemFormatter: ThanksFormatter {
    let name = "Tiny poem"
    func body(for note: ThankYouNote) -> String {
        "\(note.recipient), my friend,\na \(note.pumpkin.displayName.lowercased()) I send:\n\(note.message)."
    }
}

// Generic over the protocol (`some`): static dispatch, no existential box.
func preview(_ formatter: some ThanksFormatter, note: ThankYouNote) -> String {
    formatter.render(note)
}

// MARK: - Demo

struct ProtocolOrientedDemo: View {
    @State private var recipient = "Mom"
    @State private var message = "Thank you for the litti chokha"
    @State private var pumpkin: Pumpkin = .jarrahdale

    // Heterogeneous list needs an existential (`any`), which is the cost side of POP.
    private let formatters: [any ThanksFormatter] = [CardFormatter(), TextMessageFormatter(), PoemFormatter()]

    var body: some View {
        Form {
            Section("Note") {
                TextField("Recipient", text: $recipient)
                TextField("Message", text: $message)
                PumpkinPicker(selection: $pumpkin)
            }
            ForEach(formatters, id: \.name) { formatter in
                Section(formatter.name) {
                    Text(formatter.render(ThankYouNote(recipient: recipient, message: message, pumpkin: pumpkin)))
                        .font(.body.monospaced())
                }
            }
            Section {
                Text("Three value types share `render` and `signature` from one protocol extension. TextMessageFormatter overrides the default signature.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}
