import SwiftUI
import UIKit
import PumpkinDomain

// MARK: - Factory: callers ask for a *kind* of screen, never a concrete type.
// One place knows how to build each screen and what it needs, so call sites
// don't grow `if mvvm { ... } else { ... }` and dependencies stay in one spot.
// Every make() returns a NEW instance, so no state is shared between screens
// (Sundell, "Using the factory pattern to avoid shared state", 2017).

@MainActor
struct NoteScreenFactory {
    enum Kind: String, CaseIterable, Identifiable { case mvc = "MVC", mvvm = "MVVM", mvp = "MVP"; var id: String { rawValue } }

    let notes: any NoteStoring
    let onSaved: () -> Void

    func make(_ kind: Kind) -> UIViewController {
        switch kind {
        case .mvc: MVCNoteViewController(notes: notes, onSaved: onSaved)
        case .mvvm: MVVMNoteViewController(viewModel: NoteViewModel(notes: notes, onSaved: onSaved))
        case .mvp: MVPNoteViewController(presenter: MVPNotePresenter(notes: notes, onSaved: onSaved))
        }
    }
}

// MARK: - Builder: assemble a value step by step, validate once at the end.
// Swift's memberwise inits and default arguments cover most cases. A builder
// earns its place when construction is multi-step or comes from user input.

struct ThankYouNoteBuilder {
    private var recipient = ""
    private var message = ""
    private var pumpkin: Pumpkin = .jackOLantern

    func to(_ name: String) -> Self { var copy = self; copy.recipient = name; return copy }
    func saying(_ text: String) -> Self { var copy = self; copy.message = text; return copy }
    func with(_ pumpkin: Pumpkin) -> Self { var copy = self; copy.pumpkin = pumpkin; return copy }

    /// Returns nil instead of an invalid note. Validation lives in one place.
    func build() -> ThankYouNote? {
        let name = recipient.trimmingCharacters(in: .whitespaces)
        guard NoteRules.canSave(recipient: name, message: message) else { return nil }
        return ThankYouNote(recipient: name, message: message, pumpkin: pumpkin)
    }
}

struct FactoryBuilderDemo: View {
    @Environment(AppContainer.self) private var container
    @State private var kind: NoteScreenFactory.Kind = .mvvm
    @State private var built = ""

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Button("Build with ThankYouNoteBuilder") {
                    let good = ThankYouNoteBuilder().to("  Neighbor ").saying("Thanks for the rake").with(.casperWhite).build()
                    let bad = ThankYouNoteBuilder().to("Neighbor").saying("ok").build()
                    built = "valid → \(good.map { "\($0.pumpkin.emoji) to \($0.recipient)" } ?? "nil")\n\"ok\" message → \(bad == nil ? "nil (rejected)" : "built")"
                }
                .accessibilityIdentifier("runBuilder")
                if !built.isEmpty { Text(built).font(.caption.monospaced()) }
                Picker("Factory makes", selection: $kind) {
                    ForEach(NoteScreenFactory.Kind.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                Text("factory.make(.\(kind.rawValue.lowercased())) returns a UIViewController:")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding()
            let factory = NoteScreenFactory(notes: container.notes, onSaved: container.didSave)
            UIKitScreen { factory.make(kind) }
                .id(kind)   // new kind → new instance from the factory
        }
    }
}
