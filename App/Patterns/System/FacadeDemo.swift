import SwiftUI
import PumpkinDomain
import PumpkinRPC

/// The app calls TWO methods on the facade: `availablePumpkins()` and `send(_:)`.
/// Request envelopes, JSON, transports and the fake server are `internal` to
/// PumpkinRPC; try referencing `RPCRequest` from the app and it won't compile.
/// The wire log is an opt-in teaching hook so you can see what the facade hides.
struct FacadeDemo: View {
    @Environment(AppContainer.self) private var container
    @State private var log = WireLog()
    @State private var pumpkins: [Pumpkin] = []
    @State private var receipt: DeliveryReceipt?
    @State private var errorText: String?
    @State private var busy = false
    @State private var client: PumpkinPatchClient?

    var body: some View {
        Form {
            Section {
                Button("1 · Ask the patch for pumpkins") {
                    run { pumpkins = try await patch().availablePumpkins() }
                }
                if !pumpkins.isEmpty {
                    Text(pumpkins.map(\.emoji).joined(separator: "  ")).font(.largeTitle)
                }
                Button("2 · Send a thank-you") {
                    run {
                        let note = ThankYouNote(recipient: "Grandma", message: "Thanks for the pumpkin pie", pumpkin: pumpkins.first ?? .cinderella)
                        receipt = try await patch().send(note)
                        try await container.notes.save(note)   // storage facade
                        container.didSave()
                    }
                }
                Button("3 · Send an invalid one (server rejects)") {
                    run { _ = try await patch().send(ThankYouNote(recipient: "", message: "", pumpkin: .jackOLantern)) }
                }
                if busy { ProgressView() }
            } header: {
                Text("What the app sees: PumpkinPatchClient")
            }

            if let receipt {
                Section("Receipt") {
                    Text("Delivered to \(receipt.deliveredTo) · \(receipt.confirmation)")
                }
            }
            if let errorText {
                Section("Error") { Text(errorText).foregroundStyle(.red) }
            }

            Section {
                if log.lines.isEmpty {
                    Text("Tap a button to see the JSON the facade sends and receives.")
                        .foregroundStyle(.secondary)
                }
                ForEach(Array(log.lines.enumerated()), id: \.offset) { _, line in
                    Text(line).font(.caption2.monospaced())
                }
            } header: {
                Text("What the facade hides (internal to PumpkinRPC)")
            }
        }
    }

    private func patch() -> PumpkinPatchClient {
        if let client { return client }
        let log = self.log
        let made = PumpkinPatchClient.local(wireLog: { line in Task { @MainActor in log.lines.append(line) } })
        client = made
        return made
    }

    private func run(_ work: @escaping @MainActor () async throws -> Void) {
        busy = true
        errorText = nil
        Task {
            do { try await work() } catch { errorText = error.localizedDescription }
            busy = false
        }
    }
}

@MainActor
@Observable
final class WireLog {
    var lines: [String] = []
}
