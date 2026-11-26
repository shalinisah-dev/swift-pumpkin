import SwiftUI
import Combine
import PumpkinDomain

/// One publisher, many subscribers. The publisher knows none of them.
@MainActor
final class NoteEvents {
    let saved = PassthroughSubject<ThankYouNote, Never>()
}

// Three independent subscribers. Each one only knows about NoteEvents.

@MainActor @Observable
final class CountSubscriber {
    private(set) var count = 0
    private var cancellable: AnyCancellable?
    init(events: NoteEvents) {
        cancellable = events.saved.sink { [weak self] _ in self?.count += 1 }
    }
}

@MainActor @Observable
final class LatestPumpkinSubscriber {
    private(set) var latest: Pumpkin?
    private var cancellable: AnyCancellable?
    init(events: NoteEvents) {
        cancellable = events.saved.map(\.pumpkin).sink { [weak self] in self?.latest = $0 }
    }
}

@MainActor @Observable
final class RecipientsSubscriber {
    private(set) var recipients: [String] = []
    private var cancellable: AnyCancellable?
    init(events: NoteEvents) {
        cancellable = events.saved
            .map(\.recipient)
            .removeDuplicates()                    // operators compose
            .sink { [weak self] in self?.recipients.insert($0, at: 0) }
    }
}

struct PubSubDemo: View {
    @Environment(AppContainer.self) private var container
    @State private var events: NoteEvents
    @State private var counter: CountSubscriber
    @State private var latest: LatestPumpkinSubscriber
    @State private var recipients: RecipientsSubscriber

    @State private var recipient = "Neighbor"
    @State private var message = "Thanks for the extra chairs"
    @State private var pumpkin: Pumpkin = .casperWhite

    init() {
        let events = NoteEvents()
        _events = State(initialValue: events)
        _counter = State(initialValue: CountSubscriber(events: events))
        _latest = State(initialValue: LatestPumpkinSubscriber(events: events))
        _recipients = State(initialValue: RecipientsSubscriber(events: events))
    }

    var body: some View {
        Form {
            Section("Publisher") {
                TextField("Recipient", text: $recipient)
                TextField("Message", text: $message)
                PumpkinPicker(selection: $pumpkin)
                Button("Save & publish \"note saved\"") {
                    let note = ThankYouNote(recipient: recipient, message: message, pumpkin: pumpkin)
                    Task {
                        try? await container.notes.save(note)
                        container.didSave()
                        events.saved.send(note)          // one send…
                    }
                }
                .disabled(!NoteRules.canSave(recipient: recipient, message: message))
                .accessibilityIdentifier("publish")
            }
            Section("…three independent subscribers") {
                LabeledContent("Badge (count)", value: "\(counter.count)")
                LabeledContent("Latest pumpkin", value: latest.latest.map { "\($0.emoji) \($0.displayName)" } ?? "–")
                LabeledContent("Recipients", value: recipients.recipients.isEmpty ? "–" : recipients.recipients.joined(separator: ", "))
            }
            Section {
                Text("NotificationCenter is the Foundation version of the same idea. Trade-off: reading the publisher, you can't tell who's listening.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}
