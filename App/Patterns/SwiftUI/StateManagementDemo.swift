import SwiftUI
import PumpkinDomain

/// Shared app data → an @Observable model. SwiftUI tracks exactly which
/// properties each view reads and re-renders only those views (SE-0395).
@MainActor
@Observable
final class NotesModel {
    private(set) var notes: [ThankYouNote] = []
    private let store: any NoteStoring        // DI again: the store is injected

    init(store: any NoteStoring) { self.store = store }

    func load() async { notes = (try? await store.all()) ?? [] }

    func add(_ note: ThankYouNote) async {
        try? await store.save(note)
        await load()
    }
}

struct StateManagementDemo: View {
    @Environment(AppContainer.self) private var container    // @Environment: handed down the tree
    @State private var model: NotesModel?                     // the view owns the model's lifetime

    var body: some View {
        Group {
            if let model {
                StateManagementContent(model: model)
            } else {
                ProgressView()
            }
        }
        .task {
            if model == nil { model = NotesModel(store: container.notes) }
            await model?.load()
        }
        .onChange(of: container.revision) { Task { await model?.load() } }
    }
}

private struct StateManagementContent: View {
    let model: NotesModel
    @Environment(AppContainer.self) private var container

    // @State: owned by THIS view. A draft nobody else needs to see.
    @State private var recipient = ""
    @State private var message = ""
    @State private var pumpkin: Pumpkin = .jarrahdale

    var body: some View {
        Form {
            Section {
                TextField("Who are you thanking?", text: $recipient)
                TextField("Thank you for…", text: $message)
                // @Binding: the child edits the parent's state without owning it.
                PumpkinChoice(selection: $pumpkin)
                Button("Save thanks") {
                    let note = ThankYouNote(recipient: recipient, message: message, pumpkin: pumpkin)
                    Task {
                        await model.add(note)
                        container.didSave()
                        recipient = ""
                        message = ""
                    }
                }
                .disabled(!NoteRules.canSave(recipient: recipient, message: message))
            } header: {
                Text("@State draft · @Binding picker")
            }

            Section("@Observable NotesModel (\(model.notes.count))") {
                ForEach(model.notes) { NoteRow(note: $0) }
            }

            Section("Who owns what") {
                LabeledContent("@State", value: "the draft (this view)")
                LabeledContent("@Binding", value: "pumpkin (borrowed)")
                LabeledContent("@Environment", value: "AppContainer")
                LabeledContent("@Observable", value: "NotesModel (shared)")
            }
        }
    }
}

/// A child that BORROWS state through a @Binding.
private struct PumpkinChoice: View {
    @Binding var selection: Pumpkin

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            PumpkinPicker(selection: $selection)
            Text("\(selection.emoji) \(selection.displayName), chosen in a child view through @Binding")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}
