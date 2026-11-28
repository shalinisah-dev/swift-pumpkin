import SwiftUI
import Observation
import PumpkinDomain

// Unidirectional data flow, in the style of Elm / Redux / Point-Free's TCA,
// hand-rolled in ~50 lines so you can see every moving part (no dependency).
//
//   View --send(Action)--> Store --reduce(&State, Action)--> new State --> View
//                                         └── Effect (async) --> Action --┘
//
// The reducer is the ONLY place state changes. Side effects are returned as
// values, not performed inside the reducer, so the reducer is a pure function you test
// by asserting state after each action.

enum NoteFeature {
    struct State: Equatable {
        var recipient = ""
        var message = ""
        var pumpkin: Pumpkin = .cinderella
        var isSaving = false
        var status = "Every change goes through send(_:)."
        var log: [String] = []
        var canSave: Bool { NoteRules.canSave(recipient: recipient, message: message) && !isSaving }
    }

    enum Action: Equatable {
        case recipientChanged(String)
        case messageChanged(String)
        case pumpkinPicked(Pumpkin)
        case saveTapped
        case saveFinished(Result<ThankYouNote, SaveFailure>)
    }

    struct SaveFailure: Error, Equatable { let reason: String }

    /// Async work to run after a state change. It reports back with another Action.
    typealias Effect = @MainActor @Sendable () async -> Action?

    /// Pure: (state, action) -> new state + optional effect. Nothing else changes state.
    @MainActor
    static func reduce(_ state: inout State, _ action: Action, notes: any NoteStoring) -> Effect? {
        state.log.insert(String(describing: action).prefix(60).description, at: 0)
        switch action {
        case .recipientChanged(let value): state.recipient = value; return nil
        case .messageChanged(let value): state.message = value; return nil
        case .pumpkinPicked(let value): state.pumpkin = value; return nil
        case .saveTapped:
            guard state.canSave else { return nil }
            state.isSaving = true
            state.status = "Saving…"
            let note = ThankYouNote(recipient: state.recipient, message: state.message, pumpkin: state.pumpkin)
            return {
                do { try await notes.save(note); return .saveFinished(.success(note)) }
                catch { return .saveFinished(.failure(SaveFailure(reason: error.localizedDescription))) }
            }
        case .saveFinished(.success(let note)):
            state.isSaving = false
            state.status = "Saved \(note.pumpkin.emoji) thanks to \(note.recipient)."
            state.recipient = ""; state.message = ""
            return nil
        case .saveFinished(.failure(let failure)):
            state.isSaving = false
            state.status = "Couldn't save: \(failure.reason)"
            return nil
        }
    }
}

@MainActor
@Observable
final class NoteStore {
    private(set) var state = NoteFeature.State()
    private let notes: any NoteStoring
    private let onSaved: () -> Void

    init(notes: any NoteStoring, onSaved: @escaping () -> Void) {
        self.notes = notes
        self.onSaved = onSaved
    }

    func send(_ action: NoteFeature.Action) {
        if case .saveFinished(.success) = action { onSaved() }
        guard let effect = NoteFeature.reduce(&state, action, notes: notes) else { return }
        Task { if let next = await effect() { send(next) } }
    }

    /// A SwiftUI binding that writes by sending an action, never by mutating state directly.
    func binding<V>(_ keyPath: KeyPath<NoteFeature.State, V>, _ toAction: @escaping (V) -> NoteFeature.Action) -> Binding<V> {
        Binding(get: { self.state[keyPath: keyPath] }, set: { self.send(toAction($0)) })
    }
}

struct NoteFeatureView: View {
    @Environment(AppContainer.self) private var container
    @State private var store: NoteStore?

    var body: some View {
        Group {
            if let store { content(store) } else { ProgressView() }
        }
        .task { if store == nil { store = NoteStore(notes: container.notes, onSaved: container.didSave) } }
    }

    private func content(_ store: NoteStore) -> some View {
        Form {
            Section {
                TextField("Who are you thanking?", text: store.binding(\.recipient, NoteFeature.Action.recipientChanged))
                    .accessibilityIdentifier("recipientField")
                TextField("Thank you for…", text: store.binding(\.message, NoteFeature.Action.messageChanged))
                    .accessibilityIdentifier("messageField")
                PumpkinPicker(selection: store.binding(\.pumpkin, NoteFeature.Action.pumpkinPicked))
                Button("Save thanks") { store.send(.saveTapped) }
                    .disabled(!store.state.canSave)
                    .accessibilityIdentifier("saveButton")
                Text(store.state.status).font(.footnote).foregroundStyle(.secondary)
            }
            Section("Action log (newest first)") {
                ForEach(Array(store.state.log.prefix(8).enumerated()), id: \.offset) { _, line in
                    Text(line).font(.caption.monospaced())
                }
            }
        }
    }
}
