import SwiftUI
import PumpkinDomain
import PumpkinStorage

/// A view model that receives its storage through init. It has no idea
/// whether it's talking to disk or memory, and that's the whole trick.
@MainActor
@Observable
final class ComposerModel {
    var recipient = ""
    var message = ""
    var pumpkin: Pumpkin = .jackOLantern
    private(set) var saved: [ThankYouNote] = []

    private let notes: any NoteStoring          // ← injected dependency

    init(notes: any NoteStoring) {              // ← constructor injection
        self.notes = notes
    }

    var canSave: Bool { NoteRules.canSave(recipient: recipient, message: message) }

    func save() async {
        let note = ThankYouNote(recipient: recipient, message: message, pumpkin: pumpkin)
        try? await notes.save(note)
        recipient = ""
        message = ""
        await reload()
    }

    func reload() async {
        saved = (try? await notes.all()) ?? []
    }
}

struct DependencyInjectionDemo: View {
    enum StoreChoice: String, CaseIterable, Identifiable {
        case disk = "Disk (app's real store)"
        case memory = "In-memory (test double)"
        var id: Self { self }
    }

    @Environment(AppContainer.self) private var container
    @State private var choice: StoreChoice = .memory
    @State private var memoryStore = ThanksVault.inMemory()

    var body: some View {
        Form {
            Section {
                Picker("Inject", selection: $choice) {
                    ForEach(StoreChoice.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text("Which NoteStoring do we pass to ComposerModel(notes:)?")
            } footer: {
                Text("Same ComposerModel class, same code. Only the argument changes. In-memory notes vanish when you leave; disk notes show in \"All saved notes\".")
            }

            // `.id(choice)` rebuilds the composer with the newly injected store.
            ComposerSection(notes: choice == .disk ? container.notes : memoryStore, onSaved: {
                if choice == .disk { container.didSave() }
            })
            .id(choice)
        }
    }
}

private struct ComposerSection: View {
    @State private var model: ComposerModel
    let onSaved: () -> Void

    init(notes: any NoteStoring, onSaved: @escaping () -> Void) {
        _model = State(initialValue: ComposerModel(notes: notes))
        self.onSaved = onSaved
    }

    var body: some View {
        Section("Compose") {
            TextField("Who are you thanking?", text: $model.recipient)
            TextField("Thank you for…", text: $model.message)
            PumpkinPicker(selection: $model.pumpkin)
            Button("Save thanks") {
                Task { await model.save(); onSaved() }
            }
            .disabled(!model.canSave)
        }
        Section("In this store (\(model.saved.count))") {
            ForEach(model.saved) { NoteRow(note: $0) }
        }
        .task { await model.reload() }
    }
}
